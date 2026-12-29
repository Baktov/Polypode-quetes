-- Polypode Quetes: Locales/enUS — textes anglais (clé = texte français du code).
-- Voir Polypode/Locale.lua et MODULES.md (« Langues »).

local _, ns = ...
local P = Polypode
if not P.AddTranslations then
	return
end

P.AddTranslations(ns.L, "enUS", {
	-- Journal.lua
	["Quête n° %s"] = "Quest no. %s",
	-- Partage.lua
	["Partage arrêté : plus aucun personnage lié dans le groupe."] = "Sharing stopped: no linked character left in the group.",
	["Partage terminé : %d acceptées, %d refusées."] = "Sharing done: %d accepted, %d refused.",
	["Rien à partager."] = "Nothing to share.",
	["Partage arrêté."] = "Sharing stopped.",
	["Aucun autre personnage groupé avec Polypode Quêtes."] = "No other grouped character with Polypode Quests.",
	["Un partage est déjà en cours."] = "Sharing is already in progress.",
	["En pause : combat."] = "Paused: combat.",
	["%s n'a pas pu abandonner « %s »."] = "%s could not abandon \"%s\".",
	["Abandonner « %s » ?|n|nPersonnages : %s"] = "Abandon \"%s\"?|n|nCharacters: %s",
	-- Fenetre.lua
	["Tri : personnages"] = "Sort: characters",
	["Tri : nom"] = "Sort: name",
	["Tri : niveau"] = "Sort: level",
	["terminée, à rendre"] = "complete, ready to turn in",
	["en cours"] = "in progress",
	["manquante"] = "missing",
	["partage refusé"] = "sharing refused",
	["déjà rendue"] = "already turned in",
	["niveau trop bas"] = "level too low",
	["niveau trop haut"] = "level too high",
	["journal plein"] = "quest log full",
	["déjà faite"] = "already done",
	["quête préalable manquante"] = "missing prerequisite quest",
	["autre classe"] = "other class",
	["autre race"] = "other race",
	["autre faction"] = "other faction",
	["réputation trop basse"] = "reputation too low",
	["conditions non remplies"] = "requirements not met",
	["quête de classe"] = "class quest",
	["quête de métier"] = "profession quest",
	["non partageable"] = "cannot be shared",
	["Clic : partager ou abandonner"] = "Click: share or abandon",
	["Partager"] = "Share",
	["Abandonner : %s"] = "Abandon: %s",
	["Abandonner : tous"] = "Abandon: all",
	["Déplie ou replie la liste des quêtes."] = "Expands or collapses the quest list.",
	["Chaque personnage partage à son tour les quêtes qui manquent aux autres ; elles sont acceptées automatiquement."] = "Each character in turn shares the quests the others are missing; they are accepted automatically.",
	["Affiche toutes les quêtes, ou seulement celles que tous les personnages n'ont pas."] = "Shows all quests, or only those that not every character has.",
	["Change l'ordre : nombre de personnages l'ayant, nom, niveau."] = "Changes the order: number of characters who have it, name, level.",
	["Quêtes : %d communes sur %d"] = "Quests: %d of %d in common",
	["Quêtes : %d"] = "Quests: %d",
	["Arrêter"] = "Stop",
	["Replier"] = "Collapse",
	["Liste"] = "List",
	["Afficher : non communes"] = "Show: not in common",
	["Afficher : toutes"] = "Show: all",
	["Quêtes"] = "Quests",
	["Fond"] = "Background",
	["Fond de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."] = "Background of the quest window, in the color of the Polypode theme. Setting specific to this character.",
	["Bordure"] = "Border",
	["Bordure de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."] = "Border of the quest window, in the color of the Polypode theme. Setting specific to this character.",
	["Journal d'essai activé."] = "Test log enabled.",
	["Journal d'essai arrêté."] = "Test log stopped.",
	["Polypode Quêtes"] = "Polypode Quests",
	["Compare et partage les quêtes des personnages groupés."] = "Compares and shares the quests of the grouped characters.",
	["quêtes des personnages groupés : comparer et partager"] = "quests of the grouped characters: compare and share",
})
