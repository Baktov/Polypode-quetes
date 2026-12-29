-- Polypode Quetes: Locales/ptBR — textes portugais du Brésil (clé = texte français du code).
-- Voir Polypode/Locale.lua et MODULES.md (« Langues »).

local _, ns = ...
local P = Polypode
if not P.AddTranslations then
	return
end

P.AddTranslations(ns.L, "ptBR", {
	-- Journal.lua
	["Quête n° %s"] = "Missão nº %s",
	-- Partage.lua
	["Partage arrêté : plus aucun personnage lié dans le groupe."] = "Compartilhamento interrompido: nenhum personagem vinculado no grupo.",
	["Partage terminé : %d acceptées, %d refusées."] = "Compartilhamento concluído: %d aceitas, %d recusadas.",
	["Rien à partager."] = "Nada para compartilhar.",
	["Partage arrêté."] = "Compartilhamento interrompido.",
	["Aucun autre personnage groupé avec Polypode Quêtes."] = "Nenhum outro personagem do grupo com Polypode Missões.",
	["Un partage est déjà en cours."] = "Já há um compartilhamento em andamento.",
	["En pause : combat."] = "Em pausa: combate.",
	["%s n'a pas pu abandonner « %s »."] = "%s não conseguiu abandonar \"%s\".",
	["Abandonner « %s » ?|n|nPersonnages : %s"] = "Abandonar \"%s\"?|n|nPersonagens: %s",
	-- Fenetre.lua
	["Tri : personnages"] = "Ordem: personagens",
	["Tri : nom"] = "Ordem: nome",
	["Tri : niveau"] = "Ordem: nível",
	["terminée, à rendre"] = "concluída, para entregar",
	["en cours"] = "em andamento",
	["manquante"] = "faltando",
	["partage refusé"] = "compartilhamento recusado",
	["déjà rendue"] = "já entregue",
	["niveau trop bas"] = "nível baixo demais",
	["niveau trop haut"] = "nível alto demais",
	["journal plein"] = "registro cheio",
	["déjà faite"] = "já feita",
	["quête préalable manquante"] = "falta uma missão anterior",
	["autre classe"] = "outra classe",
	["autre race"] = "outra raça",
	["autre faction"] = "outra facção",
	["réputation trop basse"] = "reputação baixa demais",
	["conditions non remplies"] = "requisitos não atendidos",
	["quête de classe"] = "missão de classe",
	["quête de métier"] = "missão de profissão",
	["non partageable"] = "não pode ser compartilhada",
	["Clic : partager ou abandonner"] = "Clique: compartilhar ou abandonar",
	["Partager"] = "Compartilhar",
	["Abandonner : %s"] = "Abandonar: %s",
	["Abandonner : tous"] = "Abandonar: todos",
	["Déplie ou replie la liste des quêtes."] = "Expande ou recolhe a lista de missões.",
	["Chaque personnage partage à son tour les quêtes qui manquent aux autres ; elles sont acceptées automatiquement."] = "Cada personagem compartilha, um de cada vez, as missões que faltam aos outros; elas são aceitas automaticamente.",
	["Affiche toutes les quêtes, ou seulement celles que tous les personnages n'ont pas."] = "Mostra todas as missões ou só as que nem todos os personagens têm.",
	["Change l'ordre : nombre de personnages l'ayant, nom, niveau."] = "Muda a ordem: número de personagens que a têm, nome, nível.",
	["Quêtes : %d communes sur %d"] = "Missões: %d de %d em comum",
	["Quêtes : %d"] = "Missões: %d",
	["Arrêter"] = "Parar",
	["Replier"] = "Recolher",
	["Liste"] = "Lista",
	["Afficher : non communes"] = "Mostrar: não comuns",
	["Afficher : toutes"] = "Mostrar: todas",
	["Quêtes"] = "Missões",
	["Fond"] = "Fundo",
	["Fond de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."] = "Fundo da janela de missões, na cor do tema do Polypode. Configuração deste personagem.",
	["Bordure"] = "Borda",
	["Bordure de la fenêtre des quêtes, à la couleur du thème de Polypode. Réglage propre à ce personnage."] = "Borda da janela de missões, na cor do tema do Polypode. Configuração deste personagem.",
	["Journal d'essai activé."] = "Registro de teste ativado.",
	["Journal d'essai arrêté."] = "Registro de teste encerrado.",
	["Polypode Quêtes"] = "Polypode Missões",
	["Compare et partage les quêtes des personnages groupés."] = "Compara e compartilha as missões dos personagens do grupo.",
	["quêtes des personnages groupés : comparer et partager"] = "missões dos personagens do grupo: comparar e compartilhar",
})
