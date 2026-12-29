-- Polypode Quetes: Locales/esES — textes espagnols (clé = texte français du code).
-- Voir Polypode/Locale.lua et MODULES.md (« Langues »).

local _, ns = ...
local P = Polypode
if not P.AddTranslations then
	return
end

P.AddTranslations(ns.L, "esES", {
	-- Journal.lua
	["Quête n° %s"] = "Misión n.º %s",
	-- Partage.lua
	["Partage arrêté : plus aucun personnage lié dans le groupe."] = "Se dejó de compartir: ya no hay personajes vinculados en el grupo.",
	["Partage terminé : %d acceptées, %d refusées."] = "Fin: %d aceptadas, %d rechazadas.",
	["Rien à partager."] = "Nada que compartir.",
	["Partage arrêté."] = "Se dejó de compartir.",
	["Aucun autre personnage groupé avec Polypode Quêtes."] = "Ningún otro personaje del grupo con Polypode Misiones.",
	["Un partage est déjà en cours."] = "Ya se está compartiendo.",
	["En pause : combat."] = "En pausa: combate.",
	["%s n'a pas pu abandonner « %s »."] = "%s no pudo abandonar « %s ».",
	["Abandonner « %s » ?|n|nPersonnages : %s"] = "¿Abandonar « %s »?|n|nPersonajes: %s",
	-- Fenetre.lua
	["Tri : personnages"] = "Orden: personajes",
	["Tri : nom"] = "Orden: nombre",
	["Tri : niveau"] = "Orden: nivel",
	["terminée, à rendre"] = "completada, por entregar",
	["en cours"] = "en curso",
	["manquante"] = "falta",
	["partage refusé"] = "no se pudo compartir",
	["déjà rendue"] = "ya entregada",
	["niveau trop bas"] = "nivel demasiado bajo",
	["niveau trop haut"] = "nivel demasiado alto",
	["journal plein"] = "registro lleno",
	["déjà faite"] = "ya hecha",
	["quête préalable manquante"] = "falta una misión previa",
	["autre classe"] = "otra clase",
	["autre race"] = "otra raza",
	["autre faction"] = "otra facción",
	["réputation trop basse"] = "reputación demasiado baja",
	["conditions non remplies"] = "no cumple los requisitos",
	["quête de classe"] = "misión de clase",
	["quête de métier"] = "misión de profesión",
	["non partageable"] = "no se puede compartir",
	["Clic : partager ou abandonner"] = "Clic: compartir o abandonar",
	["Partager"] = "Compartir",
	["Abandonner : %s"] = "Abandonar: %s",
	["Abandonner : tous"] = "Abandonar: todos",
	["Déplie ou replie la liste des quêtes."] = "Despliega o repliega la lista de misiones.",
	["Chaque personnage partage à son tour les quêtes qui manquent aux autres ; elles sont acceptées automatiquement."] = "Cada personaje comparte por turno las misiones que les faltan a los demás; se aceptan automáticamente.",
	["Affiche toutes les quêtes, ou seulement celles que tous les personnages n'ont pas."] = "Muestra todas las misiones o solo las que no tienen todos los personajes.",
	["Change l'ordre : nombre de personnages l'ayant, nom, niveau."] = "Cambia el orden: número de personajes que la tienen, nombre, nivel.",
	["Quêtes : %d communes sur %d"] = "Misiones: %d de %d en común",
	["Quêtes : %d"] = "Misiones: %d",
	["Arrêter"] = "Detener",
	["Replier"] = "Replegar",
	["Liste"] = "Lista",
	["Afficher : non communes"] = "Mostrar: no comunes",
	["Afficher : toutes"] = "Mostrar: todas",
	["Quêtes"] = "Misiones",
	["Fond"] = "Fondo",
	["Fond de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."] = "Fondo de la ventana de misiones, con el color del tema de Polypode. Ajuste propio de este personaje.",
	["Bordure"] = "Borde",
	["Bordure de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."] = "Borde de la ventana de misiones, con el color del tema de Polypode. Ajuste propio de este personaje.",
	["Journal d'essai activé."] = "Registro de prueba activado.",
	["Journal d'essai arrêté."] = "Registro de prueba detenido.",
	["Polypode Quêtes"] = "Polypode Misiones",
	["Compare et partage les quêtes des personnages groupés."] = "Compara y comparte las misiones de los personajes del grupo.",
	["quêtes des personnages groupés : comparer et partager"] = "misiones de los personajes del grupo: comparar y compartir",
})
