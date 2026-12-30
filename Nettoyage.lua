-- Polypode Quetes: Nettoyage — quêtes à abandonner (aperçu à cocher), quêtes à conserver, synchro

local _, ns = ...
local P = Polypode
local L = ns.L
local MARK = ns.MARK
local handlers = ns.handlers

-- Rien n'est abandonné sans l'aperçu (Fenetre.lua) et sa confirmation. Le client où l'on clique
-- conduit : un ordre A (Partage.lua) à la fois, la situation relue avant chacun.
--   W:état:fait:total — ce client travaille (P partage, A prépare l'aperçu, N nettoie) ou a fini (0) :
--   les autres affichent l'attente et ne lancent rien ; S: — demande d'arrêt à ce client.
--   K:drapeau:id-conservée(1/0)-date,... — quêtes à toujours conserver, communes aux comptes : la
--   date la plus récente l'emporte (PolypodeQuetesKeep, sauvegardée pour le compte).

local ORDER_DELAY = 0.5 -- secondes entre deux abandons
local RESULT_DELAY = 4 -- secondes avant de compter les abandons faits
local COMBAT_RETRY = 2 -- secondes entre deux essais pendant un combat
local SYNC_DELAY = 2 -- secondes entre la fin du partage et l'aperçu : journaux à jour
local ANNOUNCE_INTERVAL = 2 -- secondes entre deux annonces d'avancement
local REMOTE_TIMEOUT = 20 -- secondes sans nouvelle d'un client qui travaille avant de l'oublier
local POPUP_TITLES = 8 -- titres cités dans la confirmation

local function Notify(text)
	UIErrorsFrame:AddMessage(text, 1, 0.82, 0)
end

-- QUÊTES À TOUJOURS CONSERVER -----------------------------------------------------------------

local function Keep()
	PolypodeQuetesKeep = PolypodeQuetesKeep or {}
	return PolypodeQuetesKeep
end

function ns.IsKept(questID)
	local entry = Keep()[questID]
	return entry ~= nil and entry.kept
end

-- À target (rencontre), sinon à tous les clients connectés.
function ns.SendKeep(target)
	local items = {}
	for questID, entry in pairs(Keep()) do
		items[#items + 1] = string.format("%d-%d-%d", questID, entry.kept and 1 or 0, entry.at)
	end
	if #items > 0 then
		table.sort(items)
		ns.SendList("K", items, target)
	end
end

function ns.SetKept(questID, kept)
	local known = Keep()[questID]
	-- Toujours plus récent que l'état connu, même changé deux fois dans la même seconde.
	Keep()[questID] = { kept = kept, at = math.max(GetServerTime(), known and known.at + 1 or 0) }
	ns.SendKeep()
	ns.Refresh()
end

function handlers.K(_, arguments)
	local _, data = strsplit(":", arguments, 2)
	for questID, kept, at in (data or ""):gmatch("(%d+)%-([01])%-(%d+)") do
		questID, at = tonumber(questID), tonumber(at)
		local known = Keep()[questID]
		if not known or at > known.at then
			Keep()[questID] = { kept = kept == "1", at = at }
		end
	end
	ns.Refresh()
end

-- QUÊTES À NETTOYER ---------------------------------------------------------------------------

-- Quêtes que le jeu met à part : jamais cochées d'office, même pas commencées.
local SPECIAL = {
	{ mark = MARK.CAMPAIGN, reason = "campaign" },
	{ mark = MARK.LEGENDARY, reason = "legendary" },
	{ mark = MARK.ARTIFACT, reason = "artifact" },
	{ mark = MARK.IMPORTANT, reason = "important" },
}

-- Pourquoi une quête non commune n'est pas cochée d'office, ou nil si elle peut l'être.
local function KeepReason(questID, owners, participants)
	if ns.IsKept(questID) then
		return "kept"
	end
	local ready, started, shareable, special
	for _, key in ipairs(owners) do
		local quest = ns.GetQuest(key, questID)
		if ns.HasMark(quest.marks, MARK.CLASS) then
			return "class"
		elseif ns.HasMark(quest.marks, MARK.PROFESSION) then
			return "profession"
		end
		ready = ready or ns.HasMark(quest.marks, MARK.READY)
		started = started or quest.progress > 0
		shareable = shareable or ns.HasMark(quest.marks, MARK.SHAREABLE)
		for _, entry in ipairs(SPECIAL) do
			special = special or (ns.HasMark(quest.marks, entry.mark) and entry.reason or nil)
		end
	end
	if ready then
		return "ready"
	elseif special then
		return special
	end
	for _, key in ipairs(participants) do
		if ns.GetState(key, questID) == "done" then
			return "done"
		end
	end
	return started and "started" or shareable and "refused" or nil
end

-- Quêtes que tous n'ont pas et qu'un partage ne rendra pas communes (celles qui restent à partager
-- n'y sont pas) : éléments de ns.GetQuestList, plus owners (personnages l'ayant) et reason.
function ns.GetCleanList(participants)
	local list = {}
	for _, item in ipairs(ns.GetQuestList(participants)) do
		if item.count < #participants and not ns.NeedsShare(item.questID, participants) then
			item.owners = {}
			for _, key in ipairs(participants) do
				if ns.GetQuest(key, item.questID) then
					item.owners[#item.owners + 1] = key
				end
			end
			item.participants = participants
			item.reason = KeepReason(item.questID, item.owners, participants)
			list[#list + 1] = item
		end
	end
	return list
end

-- ABANDONS ------------------------------------------------------------------------------------

local preparing -- Synchro : partage fini, suite pas encore faite (jeton de cette attente, { quick })
local run -- { orders = { { questID, key } }, total, sent }

-- TRAVAIL EN COURS, ICI OU CHEZ UN AUTRE CLIENT -------------------------------------------------

local remote -- { key, kind, done, total, at } : client du groupe qui travaille
local announcedKind, announcedAt = "0", 0

local function OwnWork()
	local done, total = ns.GetShareProgress()
	if done then
		return "P", done, total
	elseif preparing then
		return "A", 0, 0
	elseif run then
		return "N", math.min(run.sent, run.total), run.total
	end
	return "0", 0, 0
end

-- Dit aux personnages du groupe où en est ce client ; appelé à chaque étape, espacé ici.
function ns.Announce()
	local kind, done, total = OwnWork()
	if kind == announcedKind and (kind == "0" or GetTime() - announcedAt < ANNOUNCE_INTERVAL) then
		return
	end
	announcedKind, announcedAt = kind, GetTime()
	for _, key in ipairs(ns.GetParticipants()) do
		if key ~= P.GetCharKey() then
			ns.Send("W", string.format("%s:%d:%d", kind, done, total), key)
		end
	end
end

function handlers.W(key, arguments)
	local kind, done, total = strsplit(":", arguments, 3)
	if kind == "0" then
		if remote and remote.key == key then
			remote = nil
		end
	elseif P.FindGroupUnit(key) then
		remote = { key = key, kind = kind, done = tonumber(done) or 0, total = tonumber(total) or 0, at = GetTime() }
		C_Timer.After(REMOTE_TIMEOUT, ns.Refresh) -- déconnecté sans prévenir : l'attente se lève seule
	end
	ns.Refresh()
end

function handlers.S(key)
	if P.FindGroupUnit(key) then
		ns.Trace("arrêt demandé par " .. key)
		ns.Stop()
	end
end

-- Travail d'un autre client du groupe, ou nil.
function ns.GetRemoteWork()
	if remote and (GetTime() - remote.at >= REMOTE_TIMEOUT or not P.FindGroupUnit(remote.key)) then
		remote = nil
	end
	return remote
end

-- ns.lastClean : bilan du dernier nettoyage, { abandoned, left }.
local function Finish(message)
	run = nil
	Notify(message)
	ns.Trace(message)
	ns.Announce()
	ns.Refresh()
end

local function Report(orders)
	local left = 0
	for _, order in ipairs(orders) do
		if ns.GetQuest(order.key, order.questID) then
			left = left + 1
		end
	end
	ns.lastClean = { abandoned = #orders - left, left = left }
	Finish(L["Nettoyage terminé : %d abandonnées, %d restantes."]:format(#orders - left, left))
end

local function NextOrder(current)
	if run ~= current then
		return -- arrêté
	end
	local participants = ns.GetParticipants()
	if current.sent < current.total and ns.AnyoneInCombat(participants) then
		current.waiting = true
		ns.Announce()
		ns.Refresh()
		C_Timer.After(COMBAT_RETRY, function()
			NextOrder(current)
		end)
		return
	end
	current.waiting = nil
	current.sent = current.sent + 1
	local order = current.orders[current.sent]
	if not order then
		C_Timer.After(RESULT_DELAY, function()
			if run == current then
				Report(current.orders)
			end
		end)
		return
	end
	-- Conservée ou devenue commune depuis la confirmation : on n'y touche plus.
	local common = true
	for _, key in ipairs(participants) do
		common = common and ns.GetQuest(key, order.questID) ~= nil
	end
	local wanted = ns.GetQuest(order.key, order.questID) and not ns.IsKept(order.questID)
	if wanted and not common then
		ns.Trace("nettoyage : abandon de " .. order.questID .. " à " .. order.key)
		ns.Command(order.key, "A", tostring(order.questID))
	end
	ns.Announce()
	ns.Refresh()
	C_Timer.After(ORDER_DELAY, function()
		NextOrder(current)
	end)
end

local CLEAN_POPUP = "POLYPODE_QUETES_CLEAN"

StaticPopupDialogs[CLEAN_POPUP] = {
	text = L["Abandonner ces quêtes (%s) ?|n|n%s"],
	button1 = YES,
	button2 = NO,
	OnAccept = function(_, orders)
		if ns.IsBusy() then
			Notify(L["Un partage ou un nettoyage est déjà en cours."])
			return
		end
		ns.SetCleanMode(false)
		ns.lastClean = nil
		run = { orders = orders, total = #orders, sent = 0 }
		NextOrder(run)
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

-- Demande confirmation, puis fait abandonner les quêtes items (de ns.GetCleanList) à ceux qui les ont.
function ns.AskClean(items)
	if #items == 0 then
		Notify(L["Aucune quête cochée."])
		return
	end
	local orders, titles = {}, {}
	for index, item in ipairs(items) do
		local names = {}
		for _, key in ipairs(item.owners) do
			orders[#orders + 1] = { questID = item.questID, key = key }
			names[#names + 1] = P.GetDisplayName(key)
		end
		if index <= POPUP_TITLES then
			titles[index] = item.title .. " (" .. table.concat(names, ", ") .. ")"
		end
	end
	if #items > POPUP_TITLES then
		titles[#titles + 1] = "..."
	end
	StaticPopup_Show(CLEAN_POPUP, #items, table.concat(titles, "|n"), orders)
end

-- État du nettoyage en cours, ou nil.
function ns.GetCleanStatus()
	if preparing then
		return preparing.quick and L["Suivi des quêtes communes..."] or L["Préparation de l'aperçu..."]
	elseif not run then
		return nil
	elseif run.waiting then
		return L["En pause : combat."]
	end
	return L["Nettoyage : %d/%d"]:format(math.min(run.sent, run.total), run.total)
end

-- Un partage ou un nettoyage est en cours, ici ou chez un autre personnage du groupe.
function ns.IsBusy()
	return OwnWork() ~= "0" or ns.GetRemoteWork() ~= nil
end

-- Arrête ce qui est en cours, où que ce soit.
function ns.RequestStop()
	if OwnWork() ~= "0" then
		ns.Stop()
	elseif ns.GetRemoteWork() then
		ns.Send("S", nil, remote.key)
	end
end

-- Arrête le partage ou le nettoyage conduit par ce client.
function ns.Stop()
	ns.StopSharing()
	if preparing then
		preparing = nil
		Notify(L["Synchro arrêtée."])
		ns.Announce()
		ns.Refresh()
	end
	if run then
		Finish(L["Nettoyage arrêté."])
	end
end

-- BOUTONS -------------------------------------------------------------------------------------

-- Conditions communes à Nettoyer et Synchro.
local function CanStart()
	if ns.IsBusy() then
		Notify(L["Un partage ou un nettoyage est déjà en cours."])
		return false
	elseif #ns.GetWaiting() > 0 then
		Notify(L["Réception des journaux de quêtes..."])
		return false
	elseif #ns.GetParticipants() < 2 then
		Notify(L["Aucun autre personnage groupé avec Polypode Quêtes."])
		return false
	end
	return true
end

local function OpenPreview(emptyText)
	if #ns.GetCleanList(ns.GetParticipants()) == 0 then
		Notify(emptyText)
	else
		ns.SetCleanMode(true)
	end
end

function ns.Clean()
	if CanStart() then
		ns.lastShare, ns.lastClean = nil, nil
		OpenPreview(L["Rien à nettoyer."])
	end
end

-- Partage tout ce qui manque, puis ouvre l'aperçu du nettoyage ; quick : sans aperçu, ne laisse
-- suivies que les quêtes communes.
function ns.Synchronize(quick)
	if not CanStart() then
		return
	end
	ns.SetCleanMode(false)
	ns.ToggleShareAll(function()
		local token = { quick = quick }
		preparing = token
		ns.Refresh()
		C_Timer.After(SYNC_DELAY, function()
			if preparing ~= token then
				return -- arrêtée entre-temps
			end
			preparing = nil
			ns.Announce()
			ns.Refresh()
			if not ns.IsBusy() and #ns.GetParticipants() > 1 and not P.IsSoloMode() then
				if quick then
					ns.TrackCommon()
				else
					OpenPreview(L["Quêtes synchronisées, rien à nettoyer."])
				end
			end
		end)
	end)
end

-- Synchro rapide, fenêtre ouverte ou non : attend d'abord les journaux, demandés au besoin.
local quickWaiting
function ns.QuickSync()
	if quickWaiting then
		return
	elseif ns.IsBusy() or #ns.GetWaiting() == 0 then
		ns.Synchronize(true)
		return
	end
	quickWaiting = true
	Notify(L["Réception des journaux de quêtes..."])
	local function Retry()
		if P.IsSoloMode() then
			quickWaiting = nil
		elseif #ns.GetWaiting() > 0 then -- borné : un personnage muet n'est plus attendu (Journal.lua)
			C_Timer.After(1, Retry)
		else
			quickWaiting = nil
			ns.Synchronize(true)
		end
	end
	C_Timer.After(1, Retry)
end
