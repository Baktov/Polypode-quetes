-- Polypode Quetes: Journal — quêtes de chaque personnage groupé, échangées entre clients

local _, ns = ...
local P = Polypode -- dépendance obligatoire (## Dependencies: Polypode), chargée avant nous

-- Un seul type de message, QUETES:token:nom-royaume:opération:arguments ; nom-royaume = expéditeur,
-- vérifié par P.IsSender. Opérations de ce fichier (les autres : Partage.lua) :
--   D:drapeau:id-niveau-marques-avancement,... — journal ; drapeau : 1 = seul message, sinon
--   N = premier, + = suite, F = dernier (la liste ne compte qu'une fois entière) ;
--   T:drapeau:id,... — quêtes des autres personnages que l'expéditeur a déjà rendues ;
--   Q: — demande : renvoie-moi ton journal (il n'est pas arrivé) ;
--   C: — niveau gagné ou quête rendue : ses anciens refus de partage ne valent plus rien.
-- Marques (somme) : voir ns.MARK. Rien n'est sauvegardé : seuls comptent les personnages présents.

local MESSAGE_TYPE = "QUETES"
local SEND_DELAY = 2 -- secondes : regroupe les changements rapprochés du journal
local QUICK_DELAY = 0.3 -- quête acceptée ou abandonnée : visible presque tout de suite

ns.MARK = { SHAREABLE = 1, READY = 2, CLASS = 4, PROFESSION = 8, CAMPAIGN = 16, IMPORTANT = 32, LEGENDARY = 64,
	ARTIFACT = 128 }
local MARK = ns.MARK

local logs = {} -- [clé] = { quests = { [questID] = { level, marks, progress } }, done = { [questID] = true } }
local refused = {} -- [clé] = { [questID] = code du refus (Partage.lua) }
local handlers = {} -- [opération] = fonction(clé de l'expéditeur, arguments)
local lastSent = {} -- [opération] = dernier contenu envoyé à tous
local sendPending -- numéro du dernier envoi programmé, nil si aucun
local sendTime, sendCount = 0, 0
ns.handlers = handlers

-- Marque présente ? (pas de bit.band : somme de puissances de deux)
function ns.HasMark(marks, mark)
	return math.floor((marks or 0) / mark) % 2 == 1
end

-- JOURNAL D'ESSAI (/poly quetes test) : événements gardés dans PolypodeQuetesTest, lus hors jeu --

local TEST_MAX = 400

function ns.Trace(text)
	P.Debug("Quêtes : " .. text)
	local test = PolypodeQuetesTest
	if test and test.enabled then
		test.lines = test.lines or {}
		if #test.lines >= TEST_MAX then
			table.remove(test.lines, 1)
		end
		test.lines[#test.lines + 1] = date("%H:%M:%S") .. " " .. P.GetCharKey() .. " " .. text
	end
end

-- ENVOI ---------------------------------------------------------------------------------------

-- Envoie une opération à key, sinon à tous les clients connectés.
function ns.Send(operation, arguments, key)
	local token = P.GetTeamToken and P.GetTeamToken()
	if not token or not P.WhisperOnline then
		return
	end
	local target
	if key then
		local entry = P.GetCharacter(key)
		if not entry then
			return
		end
		target = P.GetTargetName(entry)
	end
	P.WhisperOnline(string.format("%s:%s:%s:%s:%s", MESSAGE_TYPE, token, P.GetCharKey(), operation,
		arguments or ""), target)
end

-- Ordre donné à un personnage : exécuté tout de suite si c'est le personnage joué.
function ns.Command(key, operation, arguments)
	if key == P.GetCharKey() then
		handlers[operation](key, arguments or "")
	else
		ns.Send(operation, arguments, key)
	end
end

-- Envoie une liste en autant de messages qu'il faut ; à target (nom de joueur), sinon à tous si
-- elle a changé.
local function SendList(operation, items, target)
	local token = P.GetTeamToken and P.GetTeamToken()
	if not token or not P.WhisperOnline then
		return
	end
	if not target then
		local text = table.concat(items, ",")
		if lastSent[operation] == text then
			return
		end
		lastSent[operation] = text
	end
	local prefix = string.format("%s:%s:%s:%s:", MESSAGE_TYPE, token, P.GetCharKey(), operation)
	local budget = (P.MAX_MESSAGE_LENGTH or 255) - #prefix - 2
	local chunk, first = "", true
	for _, item in ipairs(items) do
		if chunk ~= "" and #chunk + 1 + #item > budget then
			P.WhisperOnline(prefix .. (first and "N" or "+") .. ":" .. chunk, target)
			chunk, first = "", false
		end
		chunk = chunk == "" and item or (chunk .. "," .. item)
	end
	P.WhisperOnline(prefix .. (first and "1" or "F") .. ":" .. chunk, target) -- au moins un message, même vide
end

ns.SendList = SendList

-- LECTURE DU PERSONNAGE JOUÉ ------------------------------------------------------------------

-- Le jeu ne dit pas qu'une quête est réservée à une classe ou à un métier : on se fie à l'en-tête
-- du journal sous lequel il la range, quand il porte le nom de la classe ou d'un métier appris.
local function HeaderMark(header)
	if not header then
		return 0
	end
	local className, classFile = UnitClass("player")
	if header == className or header == (LOCALIZED_CLASS_NAMES_MALE or {})[classFile]
		or header == (LOCALIZED_CLASS_NAMES_FEMALE or {})[classFile] then
		return MARK.CLASS
	end
	if GetProfessions and GetProfessionInfo then
		local professions = { GetProfessions() }
		for i = 1, 5 do -- liste à trous : ipairs s'arrêterait au premier métier absent
			if professions[i] and GetProfessionInfo(professions[i]) == header then
				return MARK.PROFESSION
			end
		end
	end
	return 0
end

-- Quêtes à ne pas proposer d'abandonner d'office : campagne, légendaire, importante, arme prodigieuse.
local TAG_MARKS = { [83] = MARK.LEGENDARY, [107] = MARK.ARTIFACT, [282] = MARK.IMPORTANT } -- GetQuestTagInfo
local function SpecialMark(questID, classification)
	local classes = Enum.QuestClassification or {}
	if not classification and C_QuestInfoSystem and C_QuestInfoSystem.GetQuestClassification then
		classification = C_QuestInfoSystem.GetQuestClassification(questID)
	end
	if classification ~= nil then
		if classification == classes.Campaign then
			return MARK.CAMPAIGN
		elseif classification == classes.Legendary then
			return MARK.LEGENDARY
		elseif classification == classes.Important then
			return MARK.IMPORTANT
		end
	end
	if C_CampaignInfo and C_CampaignInfo.IsCampaignQuest and C_CampaignInfo.IsCampaignQuest(questID) then
		return MARK.CAMPAIGN
	end
	local tag = C_QuestLog.GetQuestTagInfo and C_QuestLog.GetQuestTagInfo(questID)
	return tag and TAG_MARKS[tag.tagID] or 0
end

-- Avancement des objectifs, de 0 à 100.
local function Progress(questID)
	local got, wanted = 0, 0
	for _, objective in ipairs(C_QuestLog.GetQuestObjectives(questID) or {}) do
		local required = objective.numRequired or 0
		if required > 0 then
			wanted = wanted + 1
			got = got + math.min(1, (objective.numFulfilled or 0) / required)
		end
	end
	return wanted > 0 and math.floor(100 * got / wanted) or 0
end

local function ReadOwnQuests()
	local quests, header = {}, nil
	for i = 1, C_QuestLog.GetNumQuestLogEntries() do
		local info = C_QuestLog.GetInfo(i)
		if info and info.isHeader then
			header = info.title
		elseif info and not info.isHidden and not info.isTask and (info.questID or 0) > 0
			and not (C_QuestLog.IsWorldQuest and C_QuestLog.IsWorldQuest(info.questID)) then
			local questID = info.questID
			local marks = HeaderMark(header) + SpecialMark(questID, info.questClassification)
			if C_QuestLog.IsPushableQuest(questID) then
				marks = marks + MARK.SHAREABLE
			end
			if C_QuestLog.IsComplete(questID) then
				marks = marks + MARK.READY
			end
			quests[questID] = { level = info.level or 0, marks = marks, progress = Progress(questID), header = header }
		end
	end
	return quests
end

ns.GetOwnQuests = ReadOwnQuests

-- Quêtes en cours chez les autres que le personnage joué a déjà rendues.
local function ReadOwnDone(quests)
	local done, own = {}, P.GetCharKey()
	for key, log in pairs(logs) do
		if key ~= own then
			for questID in pairs(log.quests) do
				if not quests[questID] and C_QuestLog.IsQuestFlaggedCompleted(questID) then
					done[questID] = true
				end
			end
		end
	end
	return done
end

-- Relit le personnage joué et l'envoie : à target (rencontre), sinon à tous si quelque chose a changé.
local function Publish(target)
	local quests = ReadOwnQuests()
	local done = ReadOwnDone(quests)
	logs[P.GetCharKey()] = { quests = quests, done = done }
	local questItems, doneItems = {}, {}
	for questID, quest in pairs(quests) do
		questItems[#questItems + 1] = string.format("%d-%d-%d-%d", questID, quest.level, quest.marks, quest.progress)
	end
	for questID in pairs(done) do
		doneItems[#doneItems + 1] = tostring(questID)
	end
	table.sort(questItems)
	table.sort(doneItems)
	SendList("D", questItems, target)
	SendList("T", doneItems, target)
	ns.Refresh()
end

-- Programme l'envoi ; un délai plus court remplace celui qui attend déjà.
function ns.SchedulePublish(delay)
	delay = delay or SEND_DELAY
	if sendPending and sendTime <= GetTime() + delay then
		return
	end
	sendCount = sendCount + 1
	local id = sendCount
	sendPending, sendTime = id, GetTime() + delay
	C_Timer.After(delay, function()
		if sendPending == id then
			sendPending = nil
			Publish()
		end
	end)
end

-- PERSONNAGES COMPARÉS ------------------------------------------------------------------------

-- Personnage joué et personnages du groupe, connectés, dont le module a envoyé son journal : clés
-- triées, personnage joué en tête.
function ns.GetParticipants()
	local own, keys = P.GetCharKey(), {}
	if IsInGroup() then
		for key in pairs(logs) do
			local unit = key ~= own and P.FindGroupUnit(key)
			if unit and UnitIsConnected(unit) then
				keys[#keys + 1] = key
			end
		end
	end
	table.sort(keys)
	table.insert(keys, 1, own)
	return keys
end

-- ATTENTE DES JOURNAUX ------------------------------------------------------------------------

local ASK_DELAY = 0.5 -- secondes avant de demander un journal qui manque
local ASK_INTERVAL = 3 -- secondes entre deux demandes
local WAIT_MAX = 30 -- secondes avant de ne plus l'attendre (module absent ou désactivé)
local waitingSince = {} -- [clé] = GetTime() du début de l'attente

-- Demande son journal à key, encore et encore : après un /reload, l'autre client peut être sourd
-- quelques secondes. Sans demande, il n'arrivait qu'après toute la synchro de Polypode (15 s).
local function AskLog(key, since)
	if waitingSince[key] ~= since or logs[key] or GetTime() - since >= WAIT_MAX then
		return
	end
	ns.Trace("journal demandé à " .. key)
	ns.Send("Q", nil, key)
	C_Timer.After(ASK_INTERVAL, function()
		AskLog(key, since)
	end)
end

-- Personnages dont le journal doit encore arriver, et ceux qui n'ont pas répondu : groupés,
-- connectés, d'un compte reconnu (token : ils ont Polypode).
function ns.GetWaiting()
	local own, now, waiting, silent, seen = P.GetCharKey(), GetTime(), {}, {}, {}
	if not logs[own] then
		waiting[1] = own
	end
	if IsInGroup() then
		for key, entry in pairs(P.GetRoster()) do
			local unit = key ~= own and not logs[key] and entry.token and P.IsTokenTrusted(entry.token)
				and P.FindGroupUnit(key)
			if unit and UnitIsConnected(unit) then
				seen[key] = true
				if not waitingSince[key] then
					local since = now
					waitingSince[key] = since
					C_Timer.After(ASK_DELAY, function()
						AskLog(key, since)
					end)
					C_Timer.After(WAIT_MAX, ns.Refresh)
				end
				local list = now - waitingSince[key] < WAIT_MAX and waiting or silent
				list[#list + 1] = key
			end
		end
	end
	for key in pairs(waitingSince) do
		if not seen[key] then
			waitingSince[key] = nil -- journal reçu, ou personnage parti
		end
	end
	table.sort(waiting)
	table.sort(silent)
	return waiting, silent
end

function ns.GetQuest(key, questID)
	return logs[key] and logs[key].quests[questID]
end

function ns.IsDone(key, questID)
	return logs[key] and logs[key].done[questID] or false
end

function ns.GetRefusal(key, questID)
	return refused[key] and refused[key][questID]
end

function ns.SetRefusal(key, questID, code)
	refused[key] = refused[key] or {}
	refused[key][questID] = code
end

-- Quête suivie par un personnage : "ready", "active", "done", "refused" ou "missing".
function ns.GetState(key, questID)
	local quest = ns.GetQuest(key, questID)
	if quest then
		return ns.HasMark(quest.marks, MARK.READY) and "ready" or "active"
	elseif ns.IsDone(key, questID) then
		return "done"
	end
	return ns.GetRefusal(key, questID) and "refused" or "missing"
end

local requested = {} -- [questID] = true : titre demandé au serveur, une fois par session

function ns.QuestTitle(questID)
	local title = C_QuestLog.GetTitleForQuestID(questID)
	if title and title ~= "" then
		return title
	end
	if not requested[questID] and C_QuestLog.RequestLoadQuestByID then
		requested[questID] = true
		C_QuestLog.RequestLoadQuestByID(questID)
	end
	return ns.L["Quête n° %s"]:format(questID)
end

-- Toutes les quêtes en cours chez au moins un personnage comparé :
-- { questID, title, level, marks, count = nombre de personnages l'ayant }.
function ns.GetQuestList(participants)
	local byID, list = {}, {}
	for _, key in ipairs(participants) do
		for questID, quest in pairs(logs[key] and logs[key].quests or {}) do
			local item = byID[questID]
			if not item then
				item = { questID = questID, title = ns.QuestTitle(questID), level = quest.level, marks = quest.marks, count = 0 }
				byID[questID] = item
				list[#list + 1] = item
			end
			item.count = item.count + 1
		end
	end
	return list
end

-- RÉCEPTION -----------------------------------------------------------------------------------

local incoming = {} -- [opération .. clé] = fragments d'une liste pas encore entière

-- Rassemble les fragments d'une liste ; nil tant qu'elle n'est pas entière. Sans cela, un long
-- journal serait lu à moitié : des quêtes communes paraîtraient manquantes.
local function Assemble(operation, key, arguments)
	local flag, data = strsplit(":", arguments, 2)
	local id = operation .. key
	if flag == "1" then
		incoming[id] = nil
		return data or ""
	elseif flag == "N" then
		incoming[id] = { data }
	elseif incoming[id] then
		table.insert(incoming[id], data)
		if flag == "F" then
			local text = table.concat(incoming[id], ",")
			incoming[id] = nil
			return text
		end
	end
end

ns.Assemble = Assemble

function handlers.D(key, arguments)
	local data = Assemble("D", key, arguments)
	if not data then
		return
	end
	local log = logs[key] or { done = {} }
	log.quests = {}
	logs[key] = log
	for item in data:gmatch("[^,]+") do
		local questID, level, marks, progress = item:match("^(%d+)%-(%-?%d+)%-(%d+)%-(%d+)$")
		if questID then
			log.quests[tonumber(questID)] = { level = tonumber(level), marks = tonumber(marks), progress = tonumber(progress) }
		end
	end
	ns.SchedulePublish() -- ses quêtes ont pu changer : dire lesquelles on a déjà rendues
	ns.Refresh()
end

function handlers.T(key, arguments)
	local data = Assemble("T", key, arguments)
	if not data then
		return
	end
	local log = logs[key]
	if not log then
		return -- journal pas encore reçu : il est attendu, puis redemandé avec cette liste
	end
	log.done = {}
	for questID in data:gmatch("%d+") do
		log.done[tonumber(questID)] = true
	end
	ns.Refresh()
end

function handlers.Q(key)
	local entry = P.GetCharacter(key)
	if entry then
		Publish(P.GetTargetName(entry))
	end
end

function handlers.C(key)
	refused[key] = nil
	ns.Refresh()
end

-- Message reçu (compte déjà vérifié par Polypode) : l'expéditeur doit être le personnage annoncé.
P.RegisterMessageHandler(MESSAGE_TYPE, function(rest, sender)
	local key, operation, arguments = strsplit(":", rest or "", 3)
	if key and handlers[operation or ""] and key ~= P.GetCharKey() and P.IsSender(sender, key) then
		handlers[operation](key, arguments or "")
	end
end, true) -- urgent : passe avant la synchro de Polypode (2.41)

P.RegisterPeerCallback(function(sender)
	Publish(sender) -- un client s'annonce : il reçoit notre journal
	ns.SendKeep(sender)
end)

-- Personnage supprimé dans Polypode : oublié ici aussi.
if P.RegisterCharacterData then
	P.RegisterCharacterData({
		name = "Polypode Quêtes",
		describe = function() end, -- rien de sauvegardé
		remove = function(key)
			if key ~= P.GetCharKey() then
				logs[key], refused[key] = nil, nil
				ns.Refresh()
			end
		end,
	})
end

-- RELEVÉ POUR LES ESSAIS : tout ce que le jeu dit des quêtes du personnage joué ---------------

function ns.TraceOwnLog()
	for questID, quest in pairs(ReadOwnQuests()) do
		local tag = C_QuestLog.GetQuestTagInfo and C_QuestLog.GetQuestTagInfo(questID)
		ns.Trace(string.format("journal %d | %s | en-tête %s | niveau %d | marques %d | avancement %d | type %s %s | abandon %s",
			questID, ns.QuestTitle(questID), tostring(quest.header), quest.level, quest.marks, quest.progress,
			tostring(tag and tag.tagID), tostring(tag and tag.tagName),
			tostring(C_QuestLog.CanAbandonQuest(questID))))
	end
end

-- ÉVÉNEMENTS ----------------------------------------------------------------------------------

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED",
	"QUEST_TURNED_IN", "QUEST_DATA_LOAD_RESULT", "PLAYER_LEVEL_UP", "GROUP_ROSTER_UPDATE" }) do
	events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event)
	if event == "QUEST_DATA_LOAD_RESULT" or event == "GROUP_ROSTER_UPDATE" then
		ns.Refresh()
		return
	end
	if event == "PLAYER_LEVEL_UP" or event == "QUEST_TURNED_IN" then
		refused[P.GetCharKey()] = nil
		ns.Send("C")
	end
	ns.SchedulePublish((event == "QUEST_REMOVED" or event == "QUEST_ACCEPTED") and QUICK_DELAY or nil)
end)
