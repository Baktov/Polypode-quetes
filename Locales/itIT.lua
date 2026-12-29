-- Polypode Quetes: Locales/itIT — textes italiens (clé = texte français du code).
-- Voir Polypode/Locale.lua et MODULES.md (« Langues »).

local _, ns = ...
local P = Polypode
if not P.AddTranslations then
	return
end

P.AddTranslations(ns.L, "itIT", {
	-- Journal.lua
	["Quête n° %s"] = "Missione n. %s",
	-- Partage.lua
	["Partage arrêté : plus aucun personnage lié dans le groupe."] = "Condivisione interrotta: nessun personaggio collegato nel gruppo.",
	["Partage terminé : %d acceptées, %d refusées."] = "Condivisione terminata: %d accettate, %d rifiutate.",
	["Rien à partager."] = "Niente da condividere.",
	["Partage arrêté."] = "Condivisione interrotta.",
	["Aucun autre personnage groupé avec Polypode Quêtes."] = "Nessun altro personaggio del gruppo con Polypode Missioni.",
	["Un partage est déjà en cours."] = "Una condivisione è già in corso.",
	["En pause : combat."] = "In pausa: combattimento.",
	["%s n'a pas pu abandonner « %s »."] = "%s non è riuscito ad abbandonare « %s ».",
	["Abandonner « %s » ?|n|nPersonnages : %s"] = "Abbandonare « %s »?|n|nPersonaggi: %s",
	-- Fenetre.lua
	["Tri : personnages"] = "Ordine: personaggi",
	["Tri : nom"] = "Ordine: nome",
	["Tri : niveau"] = "Ordine: livello",
	["terminée, à rendre"] = "completata, da consegnare",
	["en cours"] = "in corso",
	["manquante"] = "mancante",
	["partage refusé"] = "condivisione rifiutata",
	["déjà rendue"] = "già consegnata",
	["niveau trop bas"] = "livello troppo basso",
	["niveau trop haut"] = "livello troppo alto",
	["journal plein"] = "registro pieno",
	["déjà faite"] = "già fatta",
	["quête préalable manquante"] = "manca una missione precedente",
	["autre classe"] = "altra classe",
	["autre race"] = "altra razza",
	["autre faction"] = "altra fazione",
	["réputation trop basse"] = "reputazione troppo bassa",
	["conditions non remplies"] = "requisiti non soddisfatti",
	["quête de classe"] = "missione di classe",
	["quête de métier"] = "missione di professione",
	["non partageable"] = "non condivisibile",
	["Clic : partager ou abandonner"] = "Clic: condividere o abbandonare",
	["Partager"] = "Condividi",
	["Abandonner : %s"] = "Abbandona: %s",
	["Abandonner : tous"] = "Abbandona: tutti",
	["Déplie ou replie la liste des quêtes."] = "Espande o comprime l'elenco delle missioni.",
	["Chaque personnage partage à son tour les quêtes qui manquent aux autres ; elles sont acceptées automatiquement."] = "Ogni personaggio condivide a turno le missioni che mancano agli altri; vengono accettate automaticamente.",
	["Affiche toutes les quêtes, ou seulement celles que tous les personnages n'ont pas."] = "Mostra tutte le missioni o solo quelle che non tutti i personaggi hanno.",
	["Change l'ordre : nombre de personnages l'ayant, nom, niveau."] = "Cambia l'ordine: numero di personaggi che l'hanno, nome, livello.",
	["Quêtes : %d communes sur %d"] = "Missioni: %d su %d in comune",
	["Quêtes : %d"] = "Missioni: %d",
	["Arrêter"] = "Ferma",
	["Replier"] = "Comprimi",
	["Liste"] = "Elenco",
	["Afficher : non communes"] = "Mostra: non comuni",
	["Afficher : toutes"] = "Mostra: tutte",
	["Quêtes"] = "Missioni",
	["Fond"] = "Sfondo",
	["Fond de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."] = "Sfondo della finestra delle missioni, nel colore del tema di Polypode. Impostazione di questo personaggio.",
	["Bordure"] = "Bordo",
	["Bordure de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."] = "Bordo della finestra delle missioni, nel colore del tema di Polypode. Impostazione di questo personaggio.",
	["Journal d'essai activé."] = "Registro di prova attivato.",
	["Journal d'essai arrêté."] = "Registro di prova fermato.",
	["Polypode Quêtes"] = "Polypode Missioni",
	["Compare et partage les quêtes des personnages groupés."] = "Confronta e condivide le missioni dei personaggi del gruppo.",
	["quêtes des personnages groupés : comparer et partager"] = "missioni dei personaggi del gruppo: confrontare e condividere",
})
