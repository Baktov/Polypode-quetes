-- Polypode Quetes: Partage — partage des quêtes manquantes, une à la fois, et abandon à distance

local _, ns = ...
local P = Polypode
local L = ns.L
local MARK = ns.MARK
local handlers = ns.handlers

-- Le client où l'on clique « Partager » conduit : il calcule la liste, puis pour chaque quête
--   E:questID — aux personnages qui ne l'ont pas : l'accepter si elle est proposée (EXPECT_TIME) ;
--   G:questID — à celui qui l'a : la partager (QuestLogPushQuest) ;
-- et attend les réponses, envoyées à tous :
--   O:questID — l'expéditeur l'a acceptée ;
--   V:drapeau:id,... — suivi de Blizzard : ne cocher que ces quêtes (les communes) ;
--   F:questID:code:nom — le partage à ce joueur est refusé (nom vide : personne en particulier).
-- Le code est la fin du nom du message du jeu, ERR_QUEST_PUSH_<code>_S (LOW_LEVEL, LOG_FULL...), ou
-- COMBAT / NOTSHAREABLE. Une quête à la fois : un joueur à qui une quête est déjà
-- proposée est « occupé » pour le jeu.
-- Abandon : A:questID — l'expéditeur demande au destinataire d'abandonner ; X:questID — échec.

local EXPECT_TIME = 20 -- secondes pendant lesquelles une quête annoncée est acceptée seule
local PUSH_DELAY = 0.7 -- secondes entre l'annonce et le partage, le temps que l'annonce arrive
local ANSWER_TIME = 12 -- secondes d'attente des réponses pour une quête
local COMBAT_RETRY = 2 -- secondes entre deux essais pendant un combat
local TRACK_CHECK = 1.5 -- secondes avant de contrôler les quêtes suivies
local ABANDON_CHECK = 3 -- secondes avant de vérifier qu'une quête est bien abandonnée

-- Refus qui peuvent changer d'une seconde à l'autre : non retenus.
local TRANSIENT = { BUSY = true, TOO_FAR = true, DEAD = true, DECLINED = true, ONQUEST = true, LOG_FULL = true,
	NOT_IN_PARTY = true, TIMER_EXPIRED = true }

local function IsSecret(value)
	return issecretvalue and issecretvalue(value) or false
end

local function Notify(text)
	UIErrorsFrame:AddMessage(text, 1, 0.82, 0)
end

-- CÔTÉ RECEVEUR : acceptation -----------------------------------------------------------------

local expected = {} -- [questID] = heure limite
local offeredID -- quête proposée à l'écran (QUEST_DETAIL), jusqu'à QUEST_FINISHED

local function TryAccept()
	local questID = offeredID
	if not questID or not expected[questID] or expected[questID] < GetTime() then
		return
	end
	C_Timer.After(0, function()
		-- Un addon de dialogue (DialogueUI) peut avoir fermé le panneau : le serveur accepte encore
		-- (GetQuestID vaut alors 0). Une autre quête affichée entre-temps, elle, n'est pas touchée.
		local shownID = GetQuestID()
		if shownID ~= questID and shownID ~= 0 then
			return
		end
		if QuestGetAutoAccept and QuestGetAutoAccept() and AcknowledgeAutoAcceptQuest then
			AcknowledgeAutoAcceptQuest()
		else
			AcceptQuest()
		end
		ns.Trace("acceptation de " .. questID)
	end)
end

-- N'obéir qu'à un personnage du groupe (ou à soi-même).
local function IsAllowed(key)
	return key == P.GetCharKey() or P.FindGroupUnit(key) ~= nil
end

function handlers.E(key, arguments)
	local questID = tonumber(arguments)
	if questID and IsAllowed(key) then
		expected[questID] = GetTime() + EXPECT_TIME
		TryAccept() -- proposition arrivée avant l'annonce
	end
end

-- CÔTÉ DONNEUR : partage ----------------------------------------------------------------------

local pushedID, pushedUntil -- dernière quête partagée par ce client, pour lire les réponses du jeu
local answerPatterns

-- Messages ERR_QUEST_PUSH_*_S de la langue du jeu, du plus précis au plus vague.
local function AnswerPatterns()
	if answerPatterns then
		return answerPatterns
	end
	answerPatterns = {}
	for name, text in pairs(_G) do
		local code = type(name) == "string" and type(text) == "string" and name:match("^ERR_QUEST_PUSH_(.+)_S$")
		if code and code ~= "SUCCESS" and code ~= "ACCEPTED" and not code:find("TO_RECIPIENT") then
			-- « |2 %s » : forme grammaticale du français (« de Tuon », « d'Anna »), prise avec le nom.
			local pattern = text:gsub("|%d ?", ""):gsub("%%%d?%$?s", "\1"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", "(.+)")
			answerPatterns[#answerPatterns + 1] = { code = code, pattern = "^" .. pattern .. "$", size = #pattern,
				named = pattern:find("(.+)", 1, true) ~= nil }
		end
	end
	table.sort(answerPatterns, function(a, b)
		if a.size ~= b.size then
			return a.size > b.size
		end
		return a.code < b.code
	end)
	return answerPatterns
end

-- Réponse à tous les clients, soi compris.
local function Answer(operation, arguments)
	ns.Send(operation, arguments)
	handlers[operation](P.GetCharKey(), arguments)
end

function handlers.G(key, arguments)
	local questID = tonumber(arguments)
	if not questID or not IsAllowed(key) then
		return
	end
	local index = C_QuestLog.GetLogIndexForQuestID(questID)
	if InCombatLockdown() then
		Answer("F", questID .. ":COMBAT:")
	elseif not index or not C_QuestLog.IsPushableQuest(questID) then
		Answer("F", questID .. ":NOTSHAREABLE:")
	else
		AnswerPatterns()
		pushedID, pushedUntil = questID, GetTime() + ANSWER_TIME
		QuestLogPushQuest(index)
		ns.Trace("partage de " .. questID)
	end
end

local function OnGameMessage(text)
	if IsSecret(text) or type(text) ~= "string" or not pushedID or GetTime() > pushedUntil then
		return
	end
	for _, answer in ipairs(AnswerPatterns()) do
		local name = text:match(answer.pattern)
		if name then
			name = answer.named and name:gsub(":", "") or "" -- sans nom : personne ne peut la recevoir
			ns.Trace("réponse du jeu pour " .. pushedID .. " : " .. answer.code .. " | " .. text)
			Answer("F", pushedID .. ":" .. answer.code .. ":" .. name)
			return
		end
	end
end

-- CONDUITE ------------------------------------------------------------------------------------

local run -- { jobs, total, done, accepted, refusedCount, codes, full, current, onDone }
-- ns.lastShare : bilan du dernier partage, { accepted, refused, codes = { [code] = nombre }, stopped }.

local function CountRefusal(code, count)
	run.refusedCount = run.refusedCount + (count or 1)
	run.codes[code] = (run.codes[code] or 0) + (count or 1)
end

-- Personnages à qui il manque la quête et qui peuvent la recevoir. force : malgré un refus retenu.
local function Targets(questID, ownerKey, participants, force)
	local quest, targets = ns.GetQuest(ownerKey, questID), {}
	local owner = P.GetCharacter(ownerKey)
	for _, key in ipairs(participants) do
		local entry = P.GetCharacter(key)
		local sameClass = not ns.HasMark(quest.marks, MARK.CLASS) or (entry and owner and entry.class == owner.class)
		local state = ns.GetState(key, questID)
		if key ~= ownerKey and sameClass and (state == "missing" or (force and state == "refused")) then
			targets[#targets + 1] = key
		end
	end
	return targets
end

-- Premier personnage qui a la quête et peut la partager, et ceux à qui elle manque.
local function FindJob(questID, participants, force)
	for _, key in ipairs(participants) do
		local quest = ns.GetQuest(key, questID)
		if quest and ns.HasMark(quest.marks, MARK.SHAREABLE) then
			local targets = Targets(questID, key, participants, force)
			return #targets > 0 and { questID = questID, owner = key, targets = targets } or nil
		end
	end
end

function ns.CanShare(questID)
	return FindJob(questID, ns.GetParticipants(), true) ~= nil
end

-- Reste-t-il quelqu'un à qui la partager (refus retenus laissés de côté) ?
function ns.NeedsShare(questID, participants)
	return FindJob(questID, participants) ~= nil
end

local NextJob

-- completed : partage mené au bout (sinon arrêté) ; la suite prévue (Synchro) n'a lieu qu'alors.
local function Finish(message, completed)
	local onDone = completed and run.onDone
	ns.lastShare = { accepted = run.accepted, refused = run.refusedCount, codes = run.codes, stopped = not completed }
	run = nil
	Notify(message)
	ns.Trace(message)
	ns.Refresh()
	if onDone then
		onDone()
	end
	ns.Announce()
end

local function AnyoneInCombat(participants)
	for _, key in ipairs(participants) do
		local unit = P.FindGroupUnit(key)
		local fighting = false
		if unit then
			fighting = UnitAffectingCombat(unit)
		end
		if not IsSecret(fighting) and fighting then
			return true
		end
	end
	return InCombatLockdown()
end
ns.AnyoneInCombat = AnyoneInCombat

local function EndJob(job)
	if not run or run.current ~= job then
		return
	end
	run.current = nil
	if job.retry then
		if job.retry ~= "COMBAT" then
			job.tries = (job.tries or 0) + 1
		end
		if (job.tries or 0) <= 1 then
			-- Combat : la même tout de suite après ; personnage occupé : une seconde fois, à la fin.
			table.insert(run.jobs, job.retry == "COMBAT" and 1 or #run.jobs + 1, job)
			run.done = run.done - 1
		else
			CountRefusal(job.retry)
		end
		job.retry = nil
	end
	C_Timer.After(0.3, NextJob)
end

function NextJob()
	if not run or run.current then
		return
	end
	local participants = ns.GetParticipants()
	if #participants < 2 then
		return Finish(L["Partage arrêté : plus aucun personnage lié dans le groupe."])
	end
	if #run.jobs > 0 and AnyoneInCombat(participants) then
		run.waiting = true
		ns.Announce()
		ns.Refresh()
		C_Timer.After(COMBAT_RETRY, NextJob)
		return
	end
	run.waiting = nil
	local job = table.remove(run.jobs, 1)
	if not job then
		return Finish(L["Partage terminé : %d acceptées, %d refusées."]:format(run.accepted, run.refusedCount), true)
	end
	run.done = run.done + 1
	-- Situation relue : quête reçue entre-temps, journal plein, personnage parti.
	local fresh = FindJob(job.questID, participants, job.force)
	local targets = {}
	for _, key in ipairs(fresh and fresh.targets or {}) do
		if not run.full[key] then
			targets[#targets + 1] = key
		end
	end
	if #targets == 0 then
		return NextJob()
	end
	job.owner, job.targets, job.waitingFor = fresh.owner, targets, {}
	run.current = job
	local waitingFor = job.waitingFor -- propre à cet essai : une quête reprise a un nouveau délai
	for _, key in ipairs(targets) do
		job.waitingFor[key] = true
		ns.Command(key, "E", tostring(job.questID))
	end
	C_Timer.After(PUSH_DELAY, function()
		if run and run.current == job and job.waitingFor == waitingFor then
			ns.Command(job.owner, "G", tostring(job.questID))
		end
	end)
	C_Timer.After(PUSH_DELAY + ANSWER_TIME, function()
		if run and run.current == job and job.waitingFor == waitingFor then
			for key in pairs(waitingFor) do
				ns.Trace("pas de réponse de " .. key .. " pour " .. job.questID)
				CountRefusal("NONE")
			end
			EndJob(job)
		end
	end)
	ns.Announce()
	ns.Refresh()
end

-- onDone (facultatif) : appelé à la fin d'un partage complet, ou s'il n'y a rien à partager.
local function Start(jobs, onDone)
	ns.lastShare, ns.lastClean = nil, nil
	if #jobs == 0 then
		if onDone then
			ns.lastShare = { accepted = 0, refused = 0, codes = {} }
			onDone()
			ns.Announce()
		else
			Notify(L["Rien à partager."])
		end
		return
	end
	run = { onDone = onDone, jobs = jobs, total = #jobs, done = 0, accepted = 0, refusedCount = 0, codes = {}, full = {} }
	NextJob()
end

function ns.StopSharing()
	if run then
		Finish(L["Partage arrêté."])
	end
end

-- Partage tout ce qui manque (refus retenus laissés de côté), ou arrête ce qui est en cours.
function ns.ToggleShareAll(onDone)
	if ns.IsBusy() then
		ns.RequestStop()
		return
	end
	if #ns.GetWaiting() > 0 then
		Notify(L["Réception des journaux de quêtes..."])
		return
	end
	local participants = ns.GetParticipants()
	if #participants < 2 then
		Notify(L["Aucun autre personnage groupé avec Polypode Quêtes."])
		return
	end
	local jobs = {}
	for _, item in ipairs(ns.GetQuestList(participants)) do
		jobs[#jobs + 1] = FindJob(item.questID, participants)
	end
	table.sort(jobs, function(a, b)
		return a.questID < b.questID
	end)
	Start(jobs, onDone)
end

-- Partage une seule quête, même déjà refusée.
function ns.ShareQuest(questID)
	if ns.IsBusy() then
		Notify(L["Un partage ou un nettoyage est déjà en cours."])
		return
	end
	local job = FindJob(questID, ns.GetParticipants(), true)
	if job then
		job.force = true
	end
	Start({ job })
end

-- Partage en cours : quêtes traitées et total, ou nil.
function ns.GetShareProgress()
	if run then
		return run.done, run.total
	end
end

-- Partage en cours : texte d'état, ou nil.
function ns.GetShareStatus()
	if not run then
		return nil
	elseif run.waiting then
		return L["En pause : combat."]
	elseif run.current then
		return string.format("%d/%d  %s", run.done, run.total, ns.QuestTitle(run.current.questID))
	end
	return string.format("%d/%d", run.done, run.total)
end

-- Réponse d'un personnage (key) à la quête en cours : attente suivante, ou quête suivante.
local function OnAnswer(questID, key)
	local job = run and run.current
	if job and job.questID == questID and job.waitingFor[key] then
		job.waitingFor[key] = nil
		if not next(job.waitingFor) then
			EndJob(job)
		end
		return true
	end
end

function handlers.O(key, arguments)
	local questID = tonumber(arguments)
	if not questID then
		return
	end
	ns.SetRefusal(key, questID, nil)
	if run and run.current and run.current.questID == questID and run.current.waitingFor[key] then
		run.accepted = run.accepted + 1
	end
	OnAnswer(questID, key)
	ns.Refresh()
end

-- Personnage comparé désigné par le nom d'un message du jeu (« Nom », « Nom-Royaume », « Prénom Nom »).
local function KeyForName(name)
	for _, key in ipairs(ns.GetParticipants()) do
		local entry = P.GetCharacter(key)
		if entry and entry.name and (name == entry.name or P.FullName(name) == P.FullName(P.GetTargetName(entry))
			or name:match("^([^%s%-]+)") == entry.name) then
			return key
		end
	end
	for _, key in ipairs(ns.GetParticipants()) do -- « de Tuon », « d'Anna »
		local entry = P.GetCharacter(key)
		if entry and entry.name and name:find(entry.name, 1, true) then
			return key
		end
	end
end

function handlers.F(ownerKey, arguments)
	local id, code, name = strsplit(":", arguments, 3)
	local questID = tonumber(id)
	if not questID or not code then
		return
	end
	local job = run and run.current and run.current.questID == questID and run.current or nil
	if name == nil or name == "" then
		-- Le donneur n'a pas pu partager.
		if job and job.owner == ownerKey then
			if code == "COMBAT" then
				job.retry = "COMBAT"
			else
				CountRefusal(code, #job.targets)
			end
			EndJob(job)
		end
		return
	end
	local key = KeyForName(name)
	if not key then
		return -- joueur du groupe sans Polypode
	end
	if not TRANSIENT[code] then
		ns.SetRefusal(key, questID, code)
	end
	if job and job.waitingFor[key] then
		if code == "BUSY" then
			job.retry = "BUSY"
		else
			CountRefusal(code)
		end
		if code == "LOG_FULL" then
			run.full[key] = true -- journal plein : inutile de lui proposer la suite
		end
		OnAnswer(questID, key)
	end
	ns.Refresh()
end

-- ABANDON -------------------------------------------------------------------------------------

function handlers.A(key, arguments)
	local questID = tonumber(arguments)
	if not questID or not IsAllowed(key) or not C_QuestLog.GetLogIndexForQuestID(questID) then
		ns.Trace("abandon ignoré : " .. tostring(arguments) .. " demandé par " .. key)
		return
	end
	ns.Trace("abandon de " .. questID .. " demandé par " .. key)
	if C_QuestLog.CanAbandonQuest(questID) then
		-- Même suite d'appels que le journal de quêtes de Blizzard.
		local selected = C_QuestLog.GetSelectedQuest()
		C_QuestLog.SetSelectedQuest(questID)
		C_QuestLog.SetAbandonQuest()
		C_QuestLog.AbandonQuest()
		C_QuestLog.SetSelectedQuest(selected)
	end
	C_Timer.After(ABANDON_CHECK, function()
		local failed = C_QuestLog.GetLogIndexForQuestID(questID) ~= nil
		ns.Trace("abandon de " .. questID .. (failed and " : ÉCHEC" or " : fait"))
		if failed then
			ns.Command(key, "X", tostring(questID))
		end
	end)
end

function handlers.X(key, arguments)
	local questID = tonumber(arguments)
	if questID then
		Notify(L["%s n'a pas pu abandonner « %s »."]:format(P.GetDisplayName(key), ns.QuestTitle(questID)))
	end
end

local ABANDON_POPUP = "POLYPODE_QUETES_ABANDON"

StaticPopupDialogs[ABANDON_POPUP] = {
	text = L["Abandonner « %s » ?|n|nPersonnages : %s"],
	button1 = YES,
	button2 = NO,
	OnAccept = function(_, data)
		for _, key in ipairs(data.keys) do
			ns.Trace("ordre d'abandon de " .. data.questID .. " à " .. key)
			ns.Command(key, "A", tostring(data.questID))
		end
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

-- Demande confirmation, puis fait abandonner la quête aux personnages keys.
function ns.AskAbandon(questID, keys)
	local names = {}
	for _, key in ipairs(keys) do
		names[#names + 1] = P.GetDisplayName(key)
	end
	ns.Trace("confirmation d'abandon demandée pour " .. questID)
	StaticPopup_Show(ABANDON_POPUP, ns.QuestTitle(questID), table.concat(names, ", "), { questID = questID, keys = keys })
end

-- SUIVI DE BLIZZARD (cases du journal de quêtes) ----------------------------------------------

-- Ne laisse cochées que les quêtes ids ({ [questID] = true }) du personnage joué. Ne touche qu'à son
-- journal (pas aux expéditions) ; après le combat, où le suivi de Blizzard a des boutons protégés.
-- isCheck : second passage, au cas où un autre addon de suivi aurait recoché une quête entre-temps.
local lastTracked -- dernière demande : une plus ancienne, encore en attente, est oubliée
local function TrackOnly(ids, isCheck)
	if lastTracked ~= ids then
		if isCheck then
			return
		end
		lastTracked = ids
	end
	if InCombatLockdown() then
		C_Timer.After(COMBAT_RETRY, function()
			if lastTracked == ids then
				TrackOnly(ids, isCheck)
			end
		end)
		return
	end
	local quests, tracked, removed = ns.GetOwnQuests(), 0, 0
	for questID in pairs(quests) do -- décocher d'abord : le nombre de quêtes suivies est limité
		if not ids[questID] and C_QuestLog.GetQuestWatchType(questID) ~= nil then
			C_QuestLog.RemoveQuestWatch(questID)
			removed = removed + 1
		end
	end
	for questID in pairs(quests) do
		if ids[questID] then
			if C_QuestLog.GetQuestWatchType(questID) == nil then
				C_QuestLog.AddQuestWatch(questID)
			end
			tracked = tracked + (C_QuestLog.GetQuestWatchType(questID) ~= nil and 1 or 0)
		end
	end
	local left = {} -- décochage sans effet
	for questID in pairs(quests) do
		if not ids[questID] and C_QuestLog.GetQuestWatchType(questID) ~= nil then
			left[#left + 1] = questID
		end
	end
	ns.Trace((isCheck and "suivi, contrôle : " or "suivi : ") .. tracked .. " communes cochées, " .. removed
		.. " autres décochées, encore cochées : " .. (#left > 0 and table.concat(left, " ") or "aucune"))
	if isCheck then
		return
	end
	C_Timer.After(TRACK_CHECK, function()
		TrackOnly(ids, true)
	end)
	Notify(L["Suivi de Blizzard : %d quêtes communes."]:format(tracked))
end

function handlers.V(key, arguments)
	local data = ns.Assemble("V", key, arguments)
	if not data or not IsAllowed(key) then
		return
	end
	local ids = {}
	for questID in data:gmatch("%d+") do
		ids[tonumber(questID)] = true
	end
	if next(ids) then
		TrackOnly(ids)
	end
end

-- Chez tous les personnages comparés : ne suivre que les quêtes communes.
function ns.TrackCommon()
	local participants = ns.GetParticipants()
	local ids, items = {}, {}
	for _, item in ipairs(#participants > 1 and ns.GetQuestList(participants) or {}) do
		if item.count == #participants then
			ids[item.questID] = true
			items[#items + 1] = tostring(item.questID)
		end
	end
	if #items == 0 then
		Notify(L["Aucune quête commune à suivre."]) -- sinon, tout serait décoché
		return
	end
	table.sort(items)
	for _, key in ipairs(participants) do
		local entry = key ~= P.GetCharKey() and P.GetCharacter(key)
		if entry then
			ns.SendList("V", items, P.GetTargetName(entry))
		end
	end
	TrackOnly(ids)
end

-- ÉVÉNEMENTS ----------------------------------------------------------------------------------

local events = CreateFrame("Frame")
for _, event in ipairs({ "QUEST_DETAIL", "QUEST_FINISHED", "QUEST_ACCEPTED", "CHAT_MSG_SYSTEM", "UI_INFO_MESSAGE",
	"UI_ERROR_MESSAGE", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
	events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, arg1, arg2)
	if event == "QUEST_DETAIL" then
		offeredID = GetQuestID()
		TryAccept()
	elseif event == "QUEST_FINISHED" then
		offeredID = nil
	elseif event == "QUEST_ACCEPTED" then
		if expected[arg1] and expected[arg1] >= GetTime() then
			expected[arg1] = nil
			Answer("O", tostring(arg1))
		end
	elseif event == "CHAT_MSG_SYSTEM" then
		OnGameMessage(arg1)
	elseif event == "UI_INFO_MESSAGE" or event == "UI_ERROR_MESSAGE" then
		OnGameMessage(arg2)
	elseif arg1 == "Polypode_Quetes" then
		ns.Trace(event .. " " .. tostring(arg2)) -- action refusée par le jeu : à voir dans les essais
	end
end)
