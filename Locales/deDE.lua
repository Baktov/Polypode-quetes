-- Polypode Quetes: Locales/deDE — textes allemands (clé = texte français du code).
-- Voir Polypode/Locale.lua et MODULES.md (« Langues »).

local _, ns = ...
local P = Polypode
if not P.AddTranslations then
	return
end

P.AddTranslations(ns.L, "deDE", {
	-- Journal.lua
	["Quête n° %s"] = "Quest Nr. %s",
	-- Partage.lua
	["Partage arrêté : plus aucun personnage lié dans le groupe."] = "Teilen beendet: kein verknüpfter Charakter mehr in der Gruppe.",
	["Partage terminé : %d acceptées, %d refusées."] = "Teilen abgeschlossen: %d angenommen, %d abgelehnt.",
	["Rien à partager."] = "Nichts zu teilen.",
	["Partage arrêté."] = "Teilen angehalten.",
	["Aucun autre personnage groupé avec Polypode Quêtes."] = "Kein anderer Charakter der Gruppe mit Polypode Quests.",
	["Un partage est déjà en cours."] = "Es wird bereits geteilt.",
	["En pause : combat."] = "Pausiert: Kampf.",
	["%s n'a pas pu abandonner « %s »."] = "%s konnte »%s« nicht abbrechen.",
	["Abandonner « %s » ?|n|nPersonnages : %s"] = "»%s« abbrechen?|n|nCharaktere: %s",
	-- Fenetre.lua
	["Tri : personnages"] = "Sortierung: Charaktere",
	["Tri : nom"] = "Sortierung: Name",
	["Tri : niveau"] = "Sortierung: Stufe",
	["terminée, à rendre"] = "abgeschlossen, abgabebereit",
	["en cours"] = "in Arbeit",
	["manquante"] = "fehlt",
	["partage refusé"] = "Teilen abgelehnt",
	["déjà rendue"] = "bereits abgegeben",
	["niveau trop bas"] = "Stufe zu niedrig",
	["niveau trop haut"] = "Stufe zu hoch",
	["journal plein"] = "Questlog voll",
	["déjà faite"] = "bereits erledigt",
	["quête préalable manquante"] = "Vorquest fehlt",
	["autre classe"] = "andere Klasse",
	["autre race"] = "anderes Volk",
	["autre faction"] = "andere Fraktion",
	["réputation trop basse"] = "Ruf zu niedrig",
	["conditions non remplies"] = "Voraussetzungen nicht erfüllt",
	["quête de classe"] = "Klassenquest",
	["quête de métier"] = "Berufsquest",
	["non partageable"] = "nicht teilbar",
	["Clic : partager ou abandonner"] = "Klick: teilen oder abbrechen",
	["Partager"] = "Teilen",
	["Abandonner : %s"] = "Abbrechen: %s",
	["Abandonner : tous"] = "Abbrechen: alle",
	["Déplie ou replie la liste des quêtes."] = "Klappt die Questliste auf oder zu.",
	["Chaque personnage partage à son tour les quêtes qui manquent aux autres ; elles sont acceptées automatiquement."] = "Jeder Charakter teilt der Reihe nach die Quests, die den anderen fehlen; sie werden automatisch angenommen.",
	["Affiche toutes les quêtes, ou seulement celles que tous les personnages n'ont pas."] = "Zeigt alle Quests oder nur die, die nicht alle Charaktere haben.",
	["Change l'ordre : nombre de personnages l'ayant, nom, niveau."] = "Ändert die Reihenfolge: Anzahl der Charaktere, Name, Stufe.",
	["Quêtes : %d communes sur %d"] = "Quests: %d von %d gemeinsam",
	["Quêtes : %d"] = "Quests: %d",
	["Arrêter"] = "Anhalten",
	["Replier"] = "Zuklappen",
	["Liste"] = "Liste",
	["Afficher : non communes"] = "Anzeigen: nicht gemeinsame",
	["Afficher : toutes"] = "Anzeigen: alle",
	["Quêtes"] = "Quests",
	["Fond"] = "Hintergrund",
	["Fond de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."] = "Hintergrund des Questfensters in der Farbe des Polypode-Designs. Einstellung nur für diesen Charakter.",
	["Bordure"] = "Rahmen",
	["Bordure de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."] = "Rahmen des Questfensters in der Farbe des Polypode-Designs. Einstellung nur für diesen Charakter.",
	["Journal d'essai activé."] = "Testprotokoll aktiviert.",
	["Journal d'essai arrêté."] = "Testprotokoll beendet.",
	["Polypode Quêtes"] = "Polypode Quests",
	["Compare et partage les quêtes des personnages groupés."] = "Vergleicht und teilt die Quests der gruppierten Charaktere.",
	["quêtes des personnages groupés : comparer et partager"] = "Quests der gruppierten Charaktere: vergleichen und teilen",
})
