-- Polypode Quetes: Fenetre — petite fenêtre de suivi : boutons texte et liste des quêtes

local _, ns = ...
local P = Polypode
local L = ns.L
local MARK = ns.MARK
local Font = P.Font or function(name)
	return name
end

-- Réglages par personnage (PolypodeQuetesDB), complétés à ADDON_LOADED.
local DEFAULTS = {
	shown = false, -- fenêtre ouverte
	listShown = true, -- liste dépliée
	shareFolded = false, -- groupes de la liste repliés
	blockedFolded = false,
	commonFolded = true,
	sort = "count", -- count, name ou level
	background = true, -- fond
	border = true, -- bordure
	-- Taille choisie à la poignée ; false (et non nil, pour être envoyé par Polypode Profil) : automatique.
	width = false,
	height = false,
}

local WIDTH = 440 -- largeur par défaut
local MIN_WIDTH = 380
local MIN_ROWS = 3 -- lignes visibles au moins
local CLOSE = 20 -- croix de fermeture
local GRIP = 12 -- poignée de redimensionnement
local PADDING = 8
local LINE = 20
local ACTIONS = 30 -- hauteur de la rangée des boutons
local RIGHT_SHARE = 0.52 -- part de la largeur que le texte à droite d'une ligne peut prendre
local MAX_ROWS = 16
local WAIT_ROWS = 4 -- hauteur minimale pendant une attente
local SORTS = { "count", "name", "level" }
local SORT_LABELS = { count = L["Tri : personnages"], name = L["Tri : nom"], level = L["Tri : niveau"] }

local STATES = {
	ready = { color = "ff40ff40", label = L["terminée, à rendre"] },
	active = { color = "ffffd200", label = L["en cours"] },
	missing = { color = "ffff4040", label = L["manquante"] },
	refused = { color = "ffff9020", label = L["partage refusé"] },
	done = { color = "ff909090", label = L["déjà rendue"] },
}

-- Refus du jeu les plus utiles ; les autres s'affichent « partage refusé ».
local REFUSALS = {
	LOW_LEVEL = L["niveau trop bas"],
	HIGH_LEVEL = L["niveau trop haut"],
	LOG_FULL = L["journal plein"],
	ALREADY_DONE = L["déjà faite"],
	PREREQUISITE = L["quête préalable manquante"],
	CLASS = L["autre classe"],
	RACE = L["autre race"],
	WRONG_FACTION = L["autre faction"],
	LOW_FACTION = L["réputation trop basse"],
	INVALID = L["conditions non remplies"],
	BUSY = L["occupé"],
	NONE = L["sans réponse"],
}

-- Groupes de la liste, dans l'ordre ; setting : réglage qui retient s'il est replié.
local SECTIONS = {
	{ key = "share", setting = "shareFolded", label = L["À partager"],
		tooltip = L["Synchro les propose aux personnages à qui elles manquent."] },
	{ key = "blocked", setting = "blockedFolded", label = L["Impossible à partager"],
		tooltip = L["La raison est écrite sur chaque ligne. Nettoyer propose de les abandonner."] },
	{ key = "common", setting = "commonFolded", label = L["Communes"],
		tooltip = L["Tous les personnages ont ces quêtes. Nom en jaune : en cours ; en vert : terminée."] },
}

local frame

local function QuetesSettings()
	return PolypodeQuetesDB or DEFAULTS
end

-- LISTE ---------------------------------------------------------------------------------------

local SORT_FUNCTIONS = {
	count = function(a, b)
		return a.count < b.count
	end,
	level = function(a, b)
		return a.level < b.level
	end,
}

-- Lignes de la liste : par groupe, un en-tête ({ section, total, folded }) puis ses quêtes ; seul
-- personnage : ses quêtes, sans groupe. Renvoie aussi le nombre de communes et le total.
local function BuildItems(participants)
	local settings, rows = QuetesSettings(), {}
	local groups = { share = {}, blocked = {}, common = {} }
	local list = ns.GetQuestList(participants)
	local first = SORT_FUNCTIONS[settings.sort]
	table.sort(list, function(a, b)
		if first then
			if first(a, b) then
				return true
			elseif first(b, a) then
				return false
			end
		end
		if a.title ~= b.title then
			return a.title < b.title
		end
		return a.questID < b.questID
	end)
	for _, item in ipairs(list) do
		item.participants = participants
		item.group = item.count == #participants and "common" or ns.NeedsShare(item.questID, participants) and "share"
			or "blocked"
		table.insert(groups[item.group], item)
	end
	if #participants < 2 then
		return list, 0, #list
	end
	for _, section in ipairs(SECTIONS) do
		local items = groups[section.key]
		if #items > 0 then
			rows[#rows + 1] = { section = section, total = #items, folded = settings[section.setting] }
			if not settings[section.setting] then
				for _, item in ipairs(items) do
					rows[#rows + 1] = item
				end
			end
		end
	end
	return rows, #groups.common, #list
end

local function MarkText(marks)
	if ns.HasMark(marks, MARK.CLASS) then
		return L["quête de classe"]
	elseif ns.HasMark(marks, MARK.PROFESSION) then
		return L["quête de métier"]
	elseif not ns.HasMark(marks, MARK.SHAREABLE) then
		return L["non partageable"]
	end
end

-- Aperçu du nettoyage : pourquoi une quête n'est pas cochée d'office.
local REASONS = {
	kept = L["toujours conservée"],
	class = L["quête de classe"],
	profession = L["quête de métier"],
	campaign = L["quête de campagne"],
	legendary = L["quête légendaire"],
	artifact = L["quête d'arme prodigieuse"],
	important = L["quête importante"],
	ready = L["terminée, à rendre"],
	done = L["déjà rendue par un autre"],
	started = L["déjà commencée"],
	refused = L["partage refusé"],
}

-- Aperçu ouvert : [questID] = cochée. Fixé à l'ouverture ; une quête apparue ensuite n'est pas cochée.
local ticks

local function FormatItem(item)
	if item.section then
		return string.format("|cffffd200%s  %s (%d)|r", item.folded and "+" or "-", item.section.label, item.total)
	elseif item.owners then
		return string.format("%s |cff909090%d|r  %s%s", ticks and ticks[item.questID] and "|cff40ff40[x]|r" or "[  ]", item.level,
			item.title, item.reason and (" |cffa0a0a0(" .. REASONS[item.reason] .. ")|r") or "")
	end
	return string.format("|cff909090%d|r  |cffffffff%s|r", item.level, item.title)
end

-- Prénom seul : les lignes sont courtes.
local function FirstName(key)
	local entry = P.GetCharacter(key)
	return entry and entry.name or P.GetDisplayName(key)
end

-- Pourquoi il manque à un personnage une quête que le partage ne peut pas lui donner.
local function MissingReason(item, key)
	local state = ns.GetState(key, item.questID)
	if state == "refused" then
		return REFUSALS[ns.GetRefusal(key, item.questID)] or STATES.refused.label
	elseif state == "done" then
		return STATES.done.label
	end
	return MarkText(item.marks) or L["non partageable"]
end

-- À droite de la ligne, selon le groupe : à qui elle manque, pourquoi, ou qui l'a.
local function RightText(item)
	local parts = {}
	if item.section then
		return ""
	elseif item.owners then
		for i, key in ipairs(item.owners) do
			parts[i] = FirstName(key)
		end
		return table.concat(parts, ", ")
	elseif item.group == "share" then
		for _, key in ipairs(item.participants) do
			if ns.GetState(key, item.questID) == "missing" then
				parts[#parts + 1] = FirstName(key)
			end
		end
		return "|c" .. STATES.missing.color .. L["manque à %s"]:format(table.concat(parts, ", ")) .. "|r"
	elseif item.group == "blocked" then
		local names, reasons = {}, {} -- personnages regroupés par raison
		for _, key in ipairs(item.participants) do
			if not ns.GetQuest(key, item.questID) then
				local reason = MissingReason(item, key)
				if not names[reason] then
					names[reason] = {}
					reasons[#reasons + 1] = reason
				end
				table.insert(names[reason], FirstName(key))
			end
		end
		for i, reason in ipairs(reasons) do
			parts[i] = table.concat(names[reason], ", ") .. " : " .. reason
		end
		return "|c" .. STATES.refused.color .. table.concat(parts, " ; ") .. "|r"
	elseif #item.participants > 1 then
		for i, key in ipairs(item.participants) do
			parts[i] = "|c" .. STATES[ns.GetState(key, item.questID)].color .. FirstName(key) .. "|r"
		end
	end
	return table.concat(parts, " ")
end

local function Decorate(row, item)
	if not row.states then
		row.states = row:CreateFontString(nil, "OVERLAY", Font("GameFontHighlightSmall"))
		row.states:SetPoint("RIGHT", -4, 0)
		row.states:SetJustifyH("RIGHT")
		row.states:SetWordWrap(false)
		row.text:SetPoint("RIGHT", row.states, "LEFT", -6, 0)
	end
	row.states:SetWidth(0) -- largeur du texte, plafonnée
	row.states:SetText(RightText(item))
	local rightMax = frame:GetWidth() * RIGHT_SHARE
	if row.states:GetStringWidth() > rightMax then
		row.states:SetWidth(rightMax)
	end
end

local function ItemTooltip(item)
	if item.section then
		return { item.section.label, item.section.tooltip }
	end
	local lines = { item.title }
	local mark = item.reason and REASONS[item.reason] or MarkText(item.marks)
	if mark then
		lines[#lines + 1] = "|cffa0a0a0" .. mark .. "|r"
	end
	for _, key in ipairs(item.participants) do
		local state = ns.GetState(key, item.questID)
		local quest, label = ns.GetQuest(key, item.questID), STATES[state].label
		if state == "active" and quest.progress > 0 then
			label = label .. " (" .. quest.progress .. " %)"
		elseif state == "refused" then
			label = REFUSALS[ns.GetRefusal(key, item.questID)] or label
		end
		lines[#lines + 1] = { P.GetDisplayName(key), "|c" .. STATES[state].color .. label .. "|r" }
	end
	if not item.owners and ns.IsKept(item.questID) then
		lines[#lines + 1] = "|cffa0a0a0" .. L["toujours conservée"] .. "|r"
	end
	if not item.owners then
		lines[#lines + 1] = L["Clic : partager ou abandonner"]
	elseif item.reason == "kept" then
		lines[#lines + 1] = L["Clic droit : ne plus conserver"]
	else
		local ticked = ticks and ticks[item.questID]
		lines[#lines + 1] = ticked and "|cffff4040" .. L["Cochée : sera abandonnée"] .. "|r"
			or "|cff40ff40" .. L["Décochée : ne sera pas abandonnée"] .. "|r"
		lines[#lines + 1] = ticked and L["Clic : décocher, pour ne pas l'abandonner"] or L["Clic : cocher, pour forcer l'abandon"]
		lines[#lines + 1] = L["Clic droit : toujours conserver"]
	end
	return lines
end

local function OpenMenu(item)
	local function Generator(_, root)
		root:CreateTitle(item.title)
		root:CreateButton(L["Partager"], function()
			ns.ShareQuest(item.questID)
		end):SetEnabled(ns.CanShare(item.questID))
		local owners = {}
		for _, key in ipairs(item.participants) do
			if ns.GetQuest(key, item.questID) then
				owners[#owners + 1] = key
				root:CreateButton(L["Abandonner : %s"]:format(P.GetDisplayName(key)), function()
					ns.AskAbandon(item.questID, { key })
				end)
			end
		end
		if #owners > 1 then
			root:CreateButton(L["Abandonner : tous"], function()
				ns.AskAbandon(item.questID, owners)
			end)
		end
		local kept = ns.IsKept(item.questID)
		root:CreateButton(kept and L["Ne plus conserver"] or L["Toujours conserver"], function()
			ns.SetKept(item.questID, not kept)
		end)
	end
	if P.ContextMenu then
		P.ContextMenu(frame, Generator)
	else
		MenuUtil.CreateContextMenu(frame, Generator)
	end
end

-- Clic sur une ligne : menu, ou dans l'aperçu cocher (gauche) et conserver (droit).
local function OnRowClick(item, mouseButton)
	if item.section then
		QuetesSettings()[item.section.setting] = not item.folded
		ns.Refresh()
	elseif not item.owners then
		OpenMenu(item)
	elseif mouseButton == "RightButton" then
		ns.SetKept(item.questID, not ns.IsKept(item.questID))
	elseif item.reason ~= "kept" and ticks then
		ticks[item.questID] = not ticks[item.questID]
		ns.Refresh()
	end
end

-- FENÊTRE -------------------------------------------------------------------------------------

local function ThemeColor(token, r, g, b, a)
	if P.GetThemeColor then
		return P.GetThemeColor(token, "Polypode_Quetes")
	end
	return r, g, b, a
end

-- Libellé d'un bouton : grisé s'il est inactif, à la couleur d'accent sous la souris.
local function PaintButton(button)
	if not button:IsEnabled() then
		button.label:SetTextColor(ThemeColor("muted", 0.5, 0.5, 0.5))
	elseif button:IsMouseOver() then
		button.label:SetTextColor(ThemeColor("accent", 1, 0.82, 0))
	else
		button.label:SetTextColor(ThemeColor("text", 1, 1, 1))
	end
end

-- Fond et bordure aux couleurs du thème Polypode, chacun en option.
local function Paint()
	if not frame then
		return
	end
	local settings = QuetesSettings()
	local r, g, b, a = ThemeColor("bg", 0, 0, 0, 0.8)
	frame:SetBackdropColor(r, g, b, settings.background and (a or 1) or 0)
	r, g, b, a = ThemeColor("border", 0.3, 0.3, 0.3, 1)
	frame:SetBackdropBorderColor(r, g, b, settings.border and (a or 1) or 0)
	frame.title:SetTextColor(ThemeColor("title", 1, 0.82, 0))
	frame.status:SetTextColor(ThemeColor("muted", 0.6, 0.6, 0.6))
	for _, button in ipairs(frame.buttons) do
		PaintButton(button)
	end
end

-- Règles du module, dans l'infobulle du « ? » : { titre, lignes... }.
local HELP = {
	{ L["Synchro"],
		L["Partage ce qui manque, puis ouvre l'aperçu du nettoyage."],
		L["Le bilan reste affiché en bas de la fenêtre."],
		L["Si le partage est arrêté, l'aperçu ne s'ouvre pas."] },
	{ L["Synchro rapide"],
		L["Maj + clic droit sur le bouton Quêtes de Polypode."],
		L["Partage ce qui manque, puis ne suit que les communes ; pas d'aperçu."] },
	{ L["Affichage"],
		L["Quêtes des personnages groupés, connectés, avec ce module."],
		L["À partager : à qui la quête manque."],
		L["Impossible à partager : la raison pour chaque personnage."],
		L["Communes : nom en jaune, en cours ; en vert, terminée."],
		L["Clic sur un titre : replier ou déplier."] },
	{ L["Partager"],
		L["Chaque personnage partage ce qui manque aux autres."],
		L["Les quêtes sont acceptées automatiquement."],
		L["Quête de classe : seulement aux personnages de la classe."],
		L["Un refus n'est pas réessayé avant un niveau gagné, une quête rendue ou un /reload."] },
	{ L["Nettoyer"],
		L["Liste les quêtes que tous n'ont pas et qu'un partage ne rendra pas communes."],
		L["Cochées d'office : non partageables et pas commencées."],
		L["Décochées : classe, métier, commencée, terminée, déjà rendue par un autre, partage refusé."],
		L["Décochées aussi : campagne, importante, légendaire, arme prodigieuse."],
		L["Quêtes de métier : parfois non reconnues, vérifiez l'aperçu."],
		L["Après confirmation, chaque personnage abandonne les quêtes cochées qu'il a."] },
	{ L["Quête par quête"],
		L["Clic : partager, faire abandonner à un personnage ou à tous, toujours conserver."],
		L["Une quête conservée n'est jamais abandonnée par Nettoyer ; ce choix vaut pour tous vos comptes."] },
	{ L["Suivre les communes"],
		L["Suivi de quêtes de Blizzard : ne coche que les communes."],
		L["Agit chez tous les personnages du groupe."],
		L["Un autre addon de suivi peut afficher en plus les quêtes de la zone."] },
	{ L["Pendant une synchro"],
		L["L'attente s'affiche chez tous ; Arrêter marche depuis n'importe lequel."],
		L["Partage et nettoyage attendent la fin du combat."] },
}

-- Bouton fait d'un simple texte, à la couleur d'accent du thème au survol. tooltip : liste de lignes.
-- Lignes ajoutées sans retour automatique du jeu : P.ShowTooltip les coupe déjà, à une longueur
-- fixe ; les deux ensemble laissaient des mots seuls sur leur ligne.
local function CreateTextButton(onClick, tooltip)
	local button = CreateFrame("Button", nil, frame)
	button.label = button:CreateFontString(nil, "OVERLAY", Font("GameFontHighlightSmall"))
	button.label:SetPoint("CENTER")
	button:SetHeight(LINE)
	button:SetScript("OnClick", onClick)
	button:SetScript("OnEnter", function(self)
		self.label:SetTextColor(ThemeColor("accent", 1, 0.82, 0))
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(self.label:GetText())
		for _, line in ipairs(tooltip) do
			GameTooltip:AddLine(line, 1, 1, 1)
		end
		P.ShowTooltip()
	end)
	button:SetScript("OnLeave", function(self)
		PaintButton(self)
		GameTooltip_Hide()
	end)
	frame.buttons[#frame.buttons + 1] = button
	return button
end

local function SetLabel(button, text)
	button.label:SetText(text)
	button:SetWidth(button.label:GetStringWidth() + 4)
end

-- Bouton d'action, à l'apparence des boutons de Polypode. lines() : lignes de son infobulle.
local function CreateActionButton(onClick, lines)
	local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	button:SetHeight(24)
	button:SetScript("OnClick", onClick)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(self:GetText())
		for _, line in ipairs(lines()) do
			GameTooltip:AddLine(line, 1, 1, 1)
		end
		P.ShowTooltip()
	end)
	button:SetScript("OnLeave", GameTooltip_Hide)
	if P.SkinButton then
		P.SkinButton(button)
	end
	return button
end

-- Menu « Autres... » : une seule des deux moitiés de Synchro, et le tri.
local function OpenActionsMenu(owner)
	local function Generator(_, root)
		root:CreateButton(L["Partager seulement"], function()
			ns.ToggleShareAll()
		end)
		root:CreateButton(L["Nettoyer seulement"], function()
			ns.Clean()
		end)
		root:CreateDivider()
		for _, sort in ipairs(SORTS) do
			root:CreateRadio(SORT_LABELS[sort], function()
				return QuetesSettings().sort == sort
			end, function()
				QuetesSettings().sort = sort
				ns.Refresh()
			end)
		end
	end
	if P.ContextMenu then
		P.ContextMenu(owner, Generator)
	else
		MenuUtil.CreateContextMenu(owner, Generator)
	end
end

-- Garde le coin haut-gauche : la fenêtre se déplie vers le bas.
local function SavePosition()
	local left, top = frame:GetLeft(), frame:GetTop()
	if left and top then
		PolypodeQuetesDB.x, PolypodeQuetesDB.y = left, top
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	end
end

-- Poignée en bas à droite : largeur et hauteur (liste repliée : largeur seule), gardées par personnage.
-- Sans hauteur choisie, la fenêtre suit le nombre de quêtes ; un double-clic y revient.
local function CreateGrip()
	local grip = CreateFrame("Button", nil, frame)
	grip:SetSize(GRIP, GRIP)
	grip:SetPoint("BOTTOMRIGHT", -1, 1)
	grip:SetFrameLevel(frame:GetFrameLevel() + 30) -- au-dessus de l'attente
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	local startWidth, startHeight
	local function Stop()
		if not frame.sizing then
			return
		end
		frame.sizing = nil
		frame:StopMovingOrSizing()
		SavePosition()
		local width, height = frame:GetSize()
		-- Simple clic : rien n'a changé, la hauteur automatique reste.
		if math.abs(width - startWidth) > 1 then
			PolypodeQuetesDB.width = width
		end
		if math.abs(height - startHeight) > 1 and frame.list:IsShown() then
			PolypodeQuetesDB.height = height
		end
		ns.Refresh()
	end
	grip:SetScript("OnMouseDown", function(_, mouseButton)
		if mouseButton ~= "LeftButton" then
			return
		end
		SavePosition() -- coin haut-gauche fixe
		startWidth, startHeight = frame:GetSize()
		local left, top = frame:GetLeft() or 0, frame:GetTop() or UIParent:GetHeight()
		frame:SetResizeBounds(MIN_WIDTH, math.min(frame.minHeight, startHeight),
			math.max(UIParent:GetWidth() - left, MIN_WIDTH), math.max(top, startHeight))
		frame.sizing = true
		frame:StartSizing(frame.list:IsShown() and "BOTTOMRIGHT" or "RIGHT", true)
	end)
	grip:SetScript("OnMouseUp", Stop)
	grip:SetScript("OnHide", Stop)
	grip:SetScript("OnDoubleClick", function()
		Stop()
		PolypodeQuetesDB.width, PolypodeQuetesDB.height = false, false
		frame:SetWidth(WIDTH)
		ns.Refresh()
	end)
	grip:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L["Glisser : redimensionner"])
		GameTooltip:AddLine(L["Double-clic : taille automatique"], 1, 1, 1)
		P.ShowTooltip()
	end)
	grip:SetScript("OnLeave", GameTooltip_Hide)
	frame.grip = grip
end

local function Build()
	local settings = QuetesSettings()
	frame = CreateFrame("Frame", "PolypodeQuetesFrame", UIParent, "BackdropTemplate")
	frame:Hide()
	frame.buttons = {}
	frame:SetSize(math.max(MIN_WIDTH, math.min(settings.width or WIDTH, UIParent:GetWidth())), LINE + ACTIONS + PADDING)
	if settings.x then
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", settings.x, settings.y)
	else
		frame:SetPoint("CENTER", 0, 200)
	end
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:SetResizable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		SavePosition()
	end)
	frame:SetBackdrop({ bgFile = "Interface/Buttons/WHITE8X8", edgeFile = "Interface/Buttons/WHITE8X8", edgeSize = 1 })

	frame.title = frame:CreateFontString(nil, "OVERLAY", Font("GameFontNormal"))
	frame.title:SetPoint("TOPLEFT", PADDING, -PADDING / 2)
	frame.title:SetHeight(LINE)
	frame.title:SetJustifyH("LEFT")
	frame.title:SetWordWrap(false)

	frame.closeButton = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	frame.closeButton:SetSize(CLOSE, CLOSE)
	frame.closeButton:SetPoint("TOPRIGHT", -PADDING / 2, -PADDING / 2)
	frame.closeButton:SetScript("OnClick", function()
		P.ToggleQuetes()
	end)
	if P.SkinCloseButton then
		P.SkinCloseButton(frame.closeButton)
	end

	frame.listButton = CreateTextButton(function()
		settings.listShown = not settings.listShown
		ns.Refresh()
	end, { L["Déplie ou replie la liste des quêtes."] })
	frame.listButton:SetPoint("RIGHT", frame.closeButton, "LEFT", -4, 0)
	frame.helpButton = CreateTextButton(nil, {})
	SetLabel(frame.helpButton, "?")
	frame.helpButton:SetWidth(LINE)
	frame.helpButton:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L["Polypode Quêtes : les règles"])
		for _, section in ipairs(HELP) do
			GameTooltip:AddLine(" ")
			for i, line in ipairs(section) do
				if i == 1 then
					GameTooltip:AddLine(line, 1, 0.82, 0)
				else
					GameTooltip:AddLine(line, 1, 1, 1)
				end
			end
		end
		P.ShowTooltip()
	end)
	frame.trackButton = CreateTextButton(function()
		ns.TrackCommon()
	end, { L["Suivi de quêtes de Blizzard : ne coche que les communes."], L["Agit chez tous les personnages du groupe."] })
	SetLabel(frame.trackButton, L["Suivre les communes"])
	frame.trackButton:SetPoint("RIGHT", frame.helpButton, "LEFT", -4, 0)
	-- Deuxième rangée : Synchro (Arrêter pendant un travail) et le menu ; dans l'aperçu, Abandonner et Terminer.
	frame.moreButton = CreateActionButton(function(self)
		if ticks then
			ns.SetCleanMode(false)
		else
			OpenActionsMenu(self)
		end
	end, function()
		return ticks and { L["Ferme l'aperçu sans rien abandonner."] } or { L["Partager seulement, nettoyer seulement, ordre de la liste."] }
	end)
	frame.moreButton:SetWidth(96)
	frame.moreButton:SetPoint("TOPRIGHT", -PADDING, -PADDING / 2 - LINE)
	frame.syncButton = CreateActionButton(function()
		if ticks then
			ns.AskClean(ns.GetTickedItems())
		elseif ns.IsBusy() then
			ns.RequestStop()
		else
			ns.Synchronize()
		end
	end, function()
		if ticks or ns.IsBusy() then
			return {}
		end
		return { L["Partage ce qui manque, puis ouvre l'aperçu du nettoyage."], L["Rien n'est abandonné sans confirmation."] }
	end)
	frame.syncButton:SetPoint("TOPLEFT", PADDING, -PADDING / 2 - LINE)
	frame.syncButton:SetPoint("RIGHT", frame.moreButton, "LEFT", -6, 0)

	-- En bas : attente (liste repliée), personnage sans réponse, bilan ; sur autant de lignes qu'il faut.
	frame.status = frame:CreateFontString(nil, "OVERLAY", Font("GameFontHighlightSmall"))
	frame.status:SetPoint("BOTTOMLEFT", PADDING, PADDING / 2 + 2)
	frame.status:SetJustifyH("LEFT")

	frame.list = CreateFrame("Frame", nil, frame)
	frame.list:SetPoint("TOPLEFT", 0, -PADDING / 2 - LINE - ACTIONS)
	frame.list:SetPoint("BOTTOMRIGHT")
	P.CreateScrollList(frame.list, FormatItem, 0, {
		inset = PADDING - 4,
		rowHeight = LINE,
		tooltip = ItemTooltip,
		decorate = Decorate,
		onClick = OnRowClick,
	})

	-- Attente (journaux, partage, nettoyage) : par-dessus la liste, estompée et non cliquable.
	local waiter = CreateFrame("Frame", nil, frame)
	waiter:SetAllPoints(frame.list)
	waiter:SetFrameLevel(frame.list:GetFrameLevel() + 20)
	waiter:EnableMouse(true)
	waiter:Hide()
	waiter.spinner = CreateFrame("Frame", nil, waiter, "LoadingSpinnerTemplate")
	waiter.spinner:SetSize(32, 32)
	waiter.spinner:SetPoint("BOTTOM", waiter, "CENTER", 0, 0)
	waiter.text = waiter:CreateFontString(nil, "OVERLAY", Font("GameFontHighlight"))
	waiter.text:SetPoint("TOP", waiter, "CENTER", 0, -2)
	waiter.detail = waiter:CreateFontString(nil, "OVERLAY", Font("GameFontHighlightSmall"))
	waiter.detail:SetPoint("TOP", waiter.text, "BOTTOM", 0, -3)
	waiter.detail:SetWordWrap(false)
	frame.waiter = waiter
	CreateGrip()
	frame:SetScript("OnSizeChanged", function()
		if frame.sizing then
			ns.Refresh() -- textes recoupés à la nouvelle largeur
		end
	end)
	P.ui.quetesFrame = frame
	if P.OnThemeChanged then
		P.OnThemeChanged(Paint)
	end
end

-- Quêtes de l'aperçu, triées comme la liste ; les cochées d'office d'abord.
local function BuildCleanItems(participants)
	local items = ns.GetCleanList(participants)
	table.sort(items, function(a, b)
		if (a.reason == nil) ~= (b.reason == nil) then
			return a.reason == nil
		elseif a.title ~= b.title then
			return a.title < b.title
		end
		return a.questID < b.questID
	end)
	return items
end

-- Quêtes cochées de l'aperçu, jamais une quête conservée.
function ns.GetTickedItems()
	local items = {}
	for _, item in ipairs(ticks and BuildCleanItems(ns.GetParticipants()) or {}) do
		if ticks[item.questID] and item.reason ~= "kept" then
			items[#items + 1] = item
		end
	end
	return items
end

local refreshPending
local tracedTitle -- dernier titre noté dans le journal d'essai
local tracedWait -- dernière attente notée

local function JoinNames(keys)
	local names = {}
	for i, key in ipairs(keys) do
		names[i] = P.GetDisplayName(key)
	end
	return table.concat(names, ", ")
end

-- Ce qu'on attend, et le détail ; nil si rien n'est en cours.
local function WaitText(waiting)
	local share, clean, remote = ns.GetShareStatus(), ns.GetCleanStatus(), ns.GetRemoteWork()
	if share then
		return L["Partage des quêtes..."], share
	elseif clean then
		return clean, ""
	elseif remote then
		return (remote.kind == "N" and L["%s nettoie les quêtes..."] or L["%s partage les quêtes..."])
			:format(FirstName(remote.key)), remote.total > 0 and (remote.done .. "/" .. remote.total) or ""
	elseif #waiting > 0 then
		return L["Réception des journaux de quêtes..."], JoinNames(waiting)
	end
end

-- Bilan du dernier partage et du dernier nettoyage, ou nil.
local function ResultText()
	local share, clean, lines = ns.lastShare, ns.lastClean, {}
	if share and share.accepted + share.refused == 0 then
		lines[1] = share.stopped and L["Partage arrêté."] or L["Partage : rien de nouveau à partager."]
	elseif share then
		local codes, details = {}, {}
		for code in pairs(share.codes) do
			codes[#codes + 1] = code
		end
		table.sort(codes, function(a, b)
			if share.codes[a] ~= share.codes[b] then
				return share.codes[a] > share.codes[b]
			end
			return a < b
		end)
		for i, code in ipairs(codes) do
			details[i] = share.codes[code] .. " " .. (REFUSALS[code] or STATES.refused.label)
		end
		lines[1] = L["Partage : %d acceptées, %d refusées"]:format(share.accepted, share.refused)
			.. (#details > 0 and (" (" .. table.concat(details, ", ") .. ")") or "")
			.. (share.stopped and ("\n" .. L["Partage arrêté."]) or "")
	end
	if clean then
		lines[#lines + 1] = L["Nettoyage : %d abandonnées, %d restantes"]:format(clean.abandoned, clean.left)
	end
	return #lines > 0 and table.concat(lines, "\n") or nil
end

local function RefreshNow()
	refreshPending = nil
	if not frame or not frame:IsShown() then
		return
	end
	local settings, participants = QuetesSettings(), ns.GetParticipants()
	local waiting, silent = ns.GetWaiting()
	local busy, loading = ns.IsBusy(), #waiting > 0
	local waitText, waitDetail = WaitText(waiting)
	local status -- ligne du bas : l'attente si la liste est repliée, sinon qui manque
	if waitText then
		status = (ticks == nil and not settings.listShown) and (waitText .. " " .. waitDetail) or nil
	elseif #silent > 0 then
		status = L["Sans réponse (Polypode Quêtes absent ?) : %s"]:format(JoinNames(silent))
	elseif #participants < 2 then
		status = L["Aucun autre personnage groupé avec Polypode Quêtes."]
	end
	local result = not waitText and ResultText()
	if result then
		status = status and (status .. "\n" .. result) or result
	end
	if tracedWait ~= waitText then
		tracedWait = waitText
		ns.Trace("attente : " .. (waitText and (waitText .. " " .. waitDetail) or "finie"))
	end
	local items, common, total
	if ticks then
		items = BuildCleanItems(participants)
		for _, item in ipairs(items) do
			if item.reason == "kept" then
				ticks[item.questID] = nil
			end
		end
		local ticked = #ns.GetTickedItems()
		frame.title:SetText(L["Nettoyage : %d à abandonner sur %d"]:format(ticked, #items))
		frame.syncButton:SetText(L["Abandonner"] .. " (" .. ticked .. ")")
		frame.moreButton:SetText(L["Terminer"])
		frame.syncButton:SetEnabled(ticked > 0 and not busy and not loading)
		frame.moreButton:SetEnabled(true)
	else
		items, common, total = BuildItems(participants)
		frame.title:SetText(loading and L["Quêtes"] or #participants > 1 and L["Quêtes : %d communes sur %d"]:format(common, total)
			or L["Quêtes : %d"]:format(total))
		-- Pendant une attente, seul ce qui peut l'arrêter reste actif.
		frame.syncButton:SetText(busy and L["Arrêter"] or L["Synchro"])
		frame.moreButton:SetText(L["Autres..."])
		frame.syncButton:SetEnabled(busy or not loading)
		frame.moreButton:SetEnabled(not busy and not loading)
	end
	if tracedTitle ~= frame.title:GetText() then
		tracedTitle = frame.title:GetText()
		ns.Trace("fenêtre : " .. tostring(tracedTitle))
	end
	SetLabel(frame.listButton, settings.listShown and L["Replier"] or L["Liste"])

	-- L'aperçu montre toujours sa liste.
	local listShown = ticks ~= nil or settings.listShown
	frame.listButton:SetShown(not ticks)
	frame.trackButton:SetShown(not ticks and #participants > 1)
	frame.trackButton:SetEnabled(not busy and not loading)
	frame.helpButton:ClearAllPoints()
	if ticks then
		frame.helpButton:SetPoint("RIGHT", frame.closeButton, "LEFT", -4, 0)
	else
		frame.helpButton:SetPoint("RIGHT", frame.listButton, "LEFT", -4, 0)
	end
	frame.title:SetPoint("RIGHT", frame.trackButton:IsShown() and frame.trackButton or frame.helpButton, "LEFT", -6, 0)
	frame.list:SetShown(listShown)
	frame.list:SetAlpha(waitText and 0.2 or 1)
	frame.waiter:SetShown(listShown and waitText ~= nil)
	frame.waiter.text:SetText(waitText or "")
	frame.waiter.detail:SetText(waitDetail or "")
	frame.status:SetShown(status ~= nil)
	frame.status:SetWidth(frame:GetWidth() - 2 * PADDING - GRIP)
	frame.waiter.detail:SetWidth(frame:GetWidth() - 4 * PADDING)
	frame.status:SetText(status or "")

	local top = PADDING / 2 + LINE + ACTIONS
	local height, bottom = top, status and math.ceil(frame.status:GetStringHeight()) + 6 or 0
	frame.minHeight = top + MIN_ROWS * LINE + 8 + bottom + PADDING / 2
	if listShown then
		height = height + math.max(waitText and WAIT_ROWS or 1, math.min(#items, MAX_ROWS)) * LINE + 8
		frame.list:ClearAllPoints()
		frame.list:SetPoint("TOPLEFT", 0, -top)
		frame.list:SetPoint("BOTTOMRIGHT", 0, bottom)
		P.SetListData(frame.list, items)
	end
	if not frame.sizing then
		height = height + bottom + PADDING / 2
		if listShown and settings.height then -- hauteur choisie à la poignée
			height = math.max(math.min(settings.height, UIParent:GetHeight()), frame.minHeight)
		end
		frame:SetHeight(height)
	end
	Paint()
end

-- Rafraîchit la fenêtre ouverte, une fois par image au plus.
function ns.Refresh()
	if not refreshPending and frame and frame:IsShown() then
		refreshPending = true
		C_Timer.After(0, RefreshNow)
	end
end

-- Affiche ou masque la fenêtre, sans changer le réglage (shown) : masquée en mode solo.
local function ShowWindow(shown)
	if not frame then
		if not shown then
			return
		end
		Build()
	end
	frame:SetShown(shown)
	if shown then
		ns.SchedulePublish()
		RefreshNow()
	else
		ticks = nil -- un aperçu refermé est abandonné
		ns.lastShare, ns.lastClean = nil, nil -- bilan lu
	end
end

function P.ToggleQuetes()
	if P.IsSoloMode() then
		UIErrorsFrame:AddMessage(L["Polypode Quêtes : indisponible en mode solo."], 1, 0.1, 0.1)
		return
	end
	PolypodeQuetesDB.shown = not (frame and frame:IsShown())
	ShowWindow(PolypodeQuetesDB.shown)
end

-- Ouvre (quêtes sans raison d'être gardées cochées) ou ferme l'aperçu du nettoyage.
function ns.SetCleanMode(enabled)
	ticks = nil
	if enabled then
		ticks = {}
		for _, item in ipairs(ns.GetCleanList(ns.GetParticipants())) do
			ticks[item.questID] = item.reason == nil
		end
		if not (frame and frame:IsShown()) then
			PolypodeQuetesDB.shown = true
			ShowWindow(true)
		end
	end
	ns.Refresh()
end

-- Mode solo activé : tout s'arrête et la fenêtre se ferme ; désactivé : elle revient si elle était
-- ouverte. Le bouton suit de lui-même (hideInSolo).
local wasSolo

local function OnPolypodeRefresh()
	local solo = P.IsSoloMode() and true or false
	if wasSolo == nil or solo == wasSolo then
		return
	end
	wasSolo = solo
	ns.Trace("mode solo : " .. (solo and "oui" or "non"))
	if solo then
		ns.Stop()
	end
	ShowWindow(PolypodeQuetesDB.shown and not solo)
end

-- OPTIONS : sous-catégorie « Quêtes » du panneau de Polypode ----------------------------------

local settingsCategory
local function BuildSettingsPanel()
	if not (Settings and Settings.RegisterProxySetting and Settings.RegisterVerticalLayoutSubcategory
		and P.optionsCategory) then
		return
	end
	local category = Settings.RegisterVerticalLayoutSubcategory(P.optionsCategory, L["Quêtes"])
	local function AddCheck(key, variable, name, tooltip)
		local setting = Settings.RegisterProxySetting(category, variable, Settings.VarType.Boolean, name, DEFAULTS[key],
			function()
				return QuetesSettings()[key]
			end,
			function(value)
				QuetesSettings()[key] = value
				Paint()
			end)
		Settings.CreateCheckbox(category, setting, tooltip)
	end
	AddCheck("background", "POLYPODE_QUETES_BACKGROUND", L["Fond"],
		L["Fond de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."])
	AddCheck("border", "POLYPODE_QUETES_BORDER", L["Bordure"],
		L["Bordure de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."])
	Settings.RegisterAddOnCategory(category)
	settingsCategory = category
end

-- INTÉGRATION À POLYPODE ------------------------------------------------------------------------

-- /poly quetes ; /poly quetes test : journal d'essai (PolypodeQuetesTest), pour l'auteur.
local function OnCommand(args)
	if type(args) == "table" and args[1] == "test" then
		PolypodeQuetesTest = PolypodeQuetesTest or {}
		PolypodeQuetesTest.enabled = not PolypodeQuetesTest.enabled
		if PolypodeQuetesTest.enabled then
			PolypodeQuetesTest.lines = {}
			ns.TraceOwnLog()
		end
		UIErrorsFrame:AddMessage(PolypodeQuetesTest.enabled and L["Journal d'essai activé."] or L["Journal d'essai arrêté."],
			1, 0.82, 0)
		return
	end
	P.ToggleQuetes()
end

ns.OnLanguageApplied(function()
	P.AddTitleButton({
		text = L["Quêtes"],
		width = 70,
		rightClick = true,
		onClick = function(_, mouseButton)
			if mouseButton ~= "RightButton" then
				P.ToggleQuetes()
			elseif IsShiftKeyDown() then
				ns.QuickSync()
			elseif settingsCategory and not InCombatLockdown() then
				Settings.OpenToCategory(settingsCategory:GetID())
			end
		end,
		tooltip = { L["Polypode Quêtes"], L["Compare et partage les quêtes des personnages groupés."],
			L["Clic droit : options"],
			L["Maj + clic droit : synchro rapide (partage, puis suivi des seules communes)"] },
		hideInSolo = true,
	})
end)

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, addonName)
	if event == "ADDON_LOADED" and addonName == "Polypode_Quetes" then
		PolypodeQuetesDB = PolypodeQuetesDB or {}
		PolypodeQuetesDB.onlyUncommon = nil -- filtre remplacé par les groupes (2.4.0)
		for key, value in pairs(DEFAULTS) do
			if PolypodeQuetesDB[key] == nil then
				PolypodeQuetesDB[key] = value
			end
		end
	elseif event == "PLAYER_LOGIN" then
		-- À la connexion, pas au chargement : Polypode Suivi, chargé après nous, enregistre les mêmes
		-- commandes pour son panneau « Quêtes » ; la dernière inscription l'emporte.
		P.RegisterSlashCommand("quetes", OnCommand, L["quêtes des personnages groupés : comparer et partager"])
		P.RegisterSlashCommand("quêtes", OnCommand)
		P.RegisterSlashCommand("quests", OnCommand)
		hooksecurefunc(P, "RefreshUI", OnPolypodeRefresh) -- appelé à chaque changement de mode
		C_Timer.After(0, function()
			BuildSettingsPanel() -- P.optionsCategory est créée au PLAYER_LOGIN de Polypode
			wasSolo = P.IsSoloMode() and true or false
			ShowWindow(PolypodeQuetesDB.shown and not wasSolo)
		end)
	end
end)
