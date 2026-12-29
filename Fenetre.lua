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
	onlyUncommon = false, -- seulement les quêtes que tous n'ont pas
	sort = "count", -- count, name ou level
	background = true, -- fond
	border = true, -- bordure
}

local WIDTH = 380
local PADDING = 8
local LINE = 20
local MAX_ROWS = 16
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

local function BuildItems(participants)
	local settings, items, common = QuetesSettings(), {}, 0
	local list = ns.GetQuestList(participants)
	for _, item in ipairs(list) do
		if item.count == #participants then
			common = common + 1
		end
		if item.count < #participants or not settings.onlyUncommon then
			item.participants = participants
			items[#items + 1] = item
		end
	end
	local first = SORT_FUNCTIONS[settings.sort]
	table.sort(items, function(a, b)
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
	return items, common, #list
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

local function FormatItem(item)
	local color = MarkText(item.marks) and "|cffa0a0a0" or "|cffffffff"
	return string.format("|cff909090%d|r  %s%s|r", item.level, color, item.title)
end

-- À droite de la ligne : les trois premières lettres de chaque personnage, à la couleur de son état.
local function Decorate(row, item)
	if not row.states then
		row.states = row:CreateFontString(nil, "OVERLAY", Font("GameFontHighlightSmall"))
		row.states:SetPoint("RIGHT", -4, 0)
		row.text:SetPoint("RIGHT", row.states, "LEFT", -6, 0)
	end
	local parts = {}
	for _, key in ipairs(item.participants) do
		local name = P.GetDisplayName(key)
		local short = name:match("^[%z\1-\127\194-\244][\128-\191]*[%z\1-\127\194-\244]?[\128-\191]*[%z\1-\127\194-\244]?[\128-\191]*")
		parts[#parts + 1] = "|c" .. STATES[ns.GetState(key, item.questID)].color .. (short or name) .. "|r"
	end
	row.states:SetText(table.concat(parts, " "))
end

local function ItemTooltip(item)
	local lines = { item.title }
	local mark = MarkText(item.marks)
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
	lines[#lines + 1] = L["Clic : partager ou abandonner"]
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
	end
	if P.ContextMenu then
		P.ContextMenu(frame, Generator)
	else
		MenuUtil.CreateContextMenu(frame, Generator)
	end
end

-- FENÊTRE -------------------------------------------------------------------------------------

local function ThemeColor(token, r, g, b, a)
	if P.GetThemeColor then
		return P.GetThemeColor(token, "Polypode_Quetes")
	end
	return r, g, b, a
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
		button.label:SetTextColor(ThemeColor(button:IsMouseOver() and "accent" or "text", 1, 1, 1))
	end
end

-- Bouton fait d'un simple texte, à la couleur d'accent du thème au survol.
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
		GameTooltip:AddLine(tooltip, 1, 1, 1, true)
		P.ShowTooltip()
	end)
	button:SetScript("OnLeave", function(self)
		self.label:SetTextColor(ThemeColor("text", 1, 1, 1))
		GameTooltip_Hide()
	end)
	frame.buttons[#frame.buttons + 1] = button
	return button
end

local function SetLabel(button, text)
	button.label:SetText(text)
	button:SetWidth(button.label:GetStringWidth() + 4)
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

local function Build()
	local settings = QuetesSettings()
	frame = CreateFrame("Frame", "PolypodeQuetesFrame", UIParent, "BackdropTemplate")
	frame:Hide()
	frame.buttons = {}
	frame:SetSize(WIDTH, 2 * LINE + PADDING)
	if settings.x then
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", settings.x, settings.y)
	else
		frame:SetPoint("CENTER", 0, 200)
	end
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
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

	frame.listButton = CreateTextButton(function()
		settings.listShown = not settings.listShown
		ns.Refresh()
	end, L["Déplie ou replie la liste des quêtes."])
	frame.listButton:SetPoint("TOPRIGHT", -PADDING, -PADDING / 2)
	frame.shareButton = CreateTextButton(function()
		ns.ToggleShareAll()
	end, L["Chaque personnage partage à son tour les quêtes qui manquent aux autres ; elles sont acceptées automatiquement."])
	frame.shareButton:SetPoint("RIGHT", frame.listButton, "LEFT", -12, 0)

	frame.filterButton = CreateTextButton(function()
		settings.onlyUncommon = not settings.onlyUncommon
		ns.Refresh()
	end, L["Affiche toutes les quêtes, ou seulement celles que tous les personnages n'ont pas."])
	frame.filterButton:SetPoint("TOPLEFT", PADDING, -PADDING / 2 - LINE)
	frame.sortButton = CreateTextButton(function()
		for i, sort in ipairs(SORTS) do
			if sort == settings.sort then
				settings.sort = SORTS[i % #SORTS + 1]
				break
			end
		end
		ns.Refresh()
	end, L["Change l'ordre : nombre de personnages l'ayant, nom, niveau."])
	frame.sortButton:SetPoint("TOPRIGHT", -PADDING, -PADDING / 2 - LINE)

	frame.status = frame:CreateFontString(nil, "OVERLAY", Font("GameFontHighlightSmall"))
	frame.status:SetHeight(LINE)
	frame.status:SetPoint("BOTTOMLEFT", PADDING, PADDING / 2)
	frame.status:SetPoint("BOTTOMRIGHT", -PADDING, PADDING / 2)
	frame.status:SetJustifyH("LEFT")
	frame.status:SetWordWrap(false)

	frame.list = CreateFrame("Frame", nil, frame)
	frame.list:SetPoint("TOPLEFT", 0, -PADDING / 2 - 2 * LINE)
	frame.list:SetPoint("BOTTOMRIGHT")
	P.CreateScrollList(frame.list, FormatItem, 0, {
		inset = PADDING - 4,
		rowHeight = LINE,
		tooltip = ItemTooltip,
		decorate = Decorate,
		onClick = OpenMenu,
	})
	P.ui.quetesFrame = frame
	if P.OnThemeChanged then
		P.OnThemeChanged(Paint)
	end
end

local refreshPending
local tracedTitle -- dernier titre noté dans le journal d'essai

local function RefreshNow()
	refreshPending = nil
	if not frame or not frame:IsShown() then
		return
	end
	local settings, participants = QuetesSettings(), ns.GetParticipants()
	local items, common, total = BuildItems(participants)
	local status = ns.GetShareStatus()
	if not status and #participants < 2 then
		status = L["Aucun autre personnage groupé avec Polypode Quêtes."]
	end
	frame.title:SetText(#participants > 1 and L["Quêtes : %d communes sur %d"]:format(common, total)
		or L["Quêtes : %d"]:format(total))
	if tracedTitle ~= frame.title:GetText() then
		tracedTitle = frame.title:GetText()
		ns.Trace("fenêtre : " .. tostring(tracedTitle))
	end
	SetLabel(frame.shareButton, ns.GetShareStatus() and L["Arrêter"] or L["Partager"])
	SetLabel(frame.listButton, settings.listShown and L["Replier"] or L["Liste"])
	SetLabel(frame.filterButton, settings.onlyUncommon and L["Afficher : non communes"] or L["Afficher : toutes"])
	SetLabel(frame.sortButton, SORT_LABELS[settings.sort] or SORT_LABELS.count)

	frame.list:SetShown(settings.listShown)
	frame.filterButton:SetShown(settings.listShown)
	frame.sortButton:SetShown(settings.listShown)
	frame.status:SetShown(status ~= nil)
	frame.status:SetText(status or "")

	local height = PADDING + LINE
	local bottom = status and LINE or 0
	if settings.listShown then
		height = height + LINE + math.max(1, math.min(#items, MAX_ROWS)) * LINE + 8
		frame.list:SetPoint("BOTTOMRIGHT", 0, bottom)
		P.SetListData(frame.list, items)
	end
	frame:SetHeight(height + bottom)
	Paint()
end

-- Rafraîchit la fenêtre ouverte, une fois par image au plus.
function ns.Refresh()
	if not refreshPending and frame and frame:IsShown() then
		refreshPending = true
		C_Timer.After(0, RefreshNow)
	end
end

local function ShowWindow(shown)
	if not frame then
		if not shown then
			return
		end
		Build()
	end
	PolypodeQuetesDB.shown = shown
	frame:SetShown(shown)
	if shown then
		ns.SchedulePublish()
		RefreshNow()
	end
end

function P.ToggleQuetes()
	ShowWindow(not (frame and frame:IsShown()))
end

-- OPTIONS : sous-catégorie « Quêtes » du panneau de Polypode ----------------------------------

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
		onClick = function()
			P.ToggleQuetes()
		end,
		tooltip = { L["Polypode Quêtes"], L["Compare et partage les quêtes des personnages groupés."] },
		hideInSolo = true,
	})
end)

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, addonName)
	if event == "ADDON_LOADED" and addonName == "Polypode_Quetes" then
		PolypodeQuetesDB = PolypodeQuetesDB or {}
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
		C_Timer.After(0, function()
			BuildSettingsPanel() -- P.optionsCategory est créée au PLAYER_LOGIN de Polypode
			if PolypodeQuetesDB.shown and not P.IsSoloMode() then
				ShowWindow(true)
			end
		end)
	end
end)
