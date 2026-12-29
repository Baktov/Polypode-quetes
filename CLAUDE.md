# CLAUDE.md — Polypode Quetes (Addon WoW)

Conventions communes et procédure de documentation de tous les modules Polypode (chargées
automatiquement, quel que soit le dossier ouvert) :

@../Polypode/MODULES.md

Addon compagnon de **Polypode** (dossier voisin `../Polypode`, dépôt séparé) : comparer les quêtes des
**personnages groupés** et partager celles qui manquent. Rester **léger** : ne pas refaire le suivi de
quêtes de Blizzard. La 1.x (quêtes du leader) a été reprise par le panneau « Quêtes » de Suivi, qui
reste et couvre aussi les personnages déconnectés ; la 2.0 est une réécriture complète.

**État** : 2.0.0 écrite le 2026-12-29, partage essayé sur Forever le même jour ; abandon à distance et acceptation automatique aussi ; **rien de publié**.

## Architecture

| Fichier | Rôle |
|---|---|
| `Polypode_Quetes.toc` | `## Dependencies: Polypode` ; `PolypodeQuetesDB` par personnage (réglages `DEFAULTS` de Fenetre.lua, position `x` / `y`) ; `PolypodeQuetesTest` de compte (journal d'essai) ; ordre `Locale → Locales → Journal → Partage → Fenetre` |
| `Locale.lua`, `Locales/*.lua` | Textes (`ns.L`), voir MODULES.md « Langues » |
| `Journal.lua` | Message `QUETES:token:nom-royaume:opération:arguments` (`ns.handlers[opération]`, `ns.Send`, `ns.Command` = ordre à un personnage, exécuté sur place pour soi). `D` journal (`id-niveau-marques-avancement`), `T` quêtes des autres déjà rendues, `C` refus à oublier. Marques `ns.MARK` : partageable, terminée, classe, métier (`HeaderMark` : en-tête du journal = nom de la classe ou d'un métier ; aucun champ du jeu ne le dit). `ns.GetParticipants` (groupés, connectés, journal reçu), `ns.GetState`, `ns.GetQuestList`. En mémoire seulement |
| `Partage.lua` | Le client cliqué conduit (`run`, une quête à la fois) : `E` annonce au receveur (accepte seul pendant 20 s), `G` ordre au donneur (`QuestLogPushQuest`), réponses `O` acceptée / `F` refusée. Refus lus dans les messages `ERR_QUEST_PUSH_<code>_S` du client du donneur (`AnswerPatterns`, langue du jeu, forme « \|2 %s » du français) ; retenus sauf `TRANSIENT`. Pause si un personnage est en combat. Abandon `A` (même suite d'appels que Blizzard), vérifié 3 s après, échec `X`. `E`, `G`, `A` acceptés seulement d'un personnage du groupe |
| `Fenetre.lua` | `PolypodeQuetesFrame` (`P.ToggleQuetes`, `P.ui.quetesFrame`) : boutons texte, liste `P.CreateScrollList`, fond et bordure en option peints par `Paint` (pas `P.SkinFrame`, qui impose fond et barre de titre). Commandes posées à `PLAYER_LOGIN` : Suivi inscrit les mêmes au chargement, la dernière l'emporte |

## Essais en jeu

`/poly quetes test` active ou arrête le journal d'essai (`PolypodeQuetesTest.lines`, 400 lignes) :
relevé du journal de quêtes avec ses en-têtes, partages, réponses du jeu, abandons, actions bloquées.
L'activer sur chaque client, puis `/reload` pour l'écrire sur le disque.

Vu sur Forever (2026-12-29, Prune et Tuon) : partage enchaîné dans les deux sens ; refus tous reconnus en
français (`LOW_LEVEL`, `PREREQUISITE`, `RACE`, `INVALID`) ; en-tête de classe reconnu (1498 sous
« Guerrier »), mais **pas les métiers** : 97904 (pêche) est sous « Campement », 768 (dépeçage) sous
« Thunder Bluff ». Une quête sans objectif peut être « terminée » avec un avancement de 0 (428, 1061).

Abandon demandé par un autre client : non bloqué par le jeu. Quête repartagée acceptée sans clic.

À vérifier : la fenêtre du personnage qui abandonne à distance ne se rafraîchirait pas (signalé chez
Tuon ; données justes, non reproduit en simulation ; lignes « fenêtre : » du journal d'essai).

## Dépendances vers Polypode (API publique utilisée)

`P.AddTitleButton`, `P.RegisterSlashCommand`, `P.RegisterMessageHandler`, `P.RegisterPeerCallback`,
`P.WhisperOnline`, `P.IsSender`, `P.MAX_MESSAGE_LENGTH`, `P.GetTeamToken`, `P.GetCharKey`,
`P.GetCharacter`, `P.GetTargetName`, `P.FullName`, `P.GetDisplayName`, `P.FindGroupUnit`, `P.IsSoloMode`,
`P.CreateScrollList`, `P.SetListData`, `P.ShowTooltip`, `P.optionsCategory`, `P.Debug`, `P.ui`. Si
présentes : `P.Font`, `P.GetThemeColor`, `P.OnThemeChanged`, `P.ContextMenu`, `P.RegisterCharacterData`,
`P.NewLocale`, `P.AddTranslations`, `P.OnLanguageApplied`. Toute évolution de ces fonctions dans Polypode
doit rester compatible, ou ce fichier doit suivre.

## Reste à faire

- **Nettoyer** : aperçu à cocher, une seule confirmation pour l'équipe. Précochées seulement les quêtes
  non partageables, non communes, sans avancement ; jamais celles de classe, de métier, terminées,
  douteuses, ni celles qu'un autre a déjà rendues. Choix « toujours conserver » par quête.
- **Synchro** : partager, recalculer, puis ouvrir le même aperçu (jamais d'abandon sans confirmation).
- À la publication : `MODULES` de `../Polypode/tools/publier_paquet.py`, `SOURCES` de
  `../Polypode_Profil/Reglages.lua`, README de Polypode, page CurseForge.

## Après chaque modification

Appliquer la procédure de `../Polypode/MODULES.md` (« Après chaque modification d'un module »),
sans attendre qu'on le demande, puis commit et push sur `origin` (https://github.com/Baktov/polypode-quetes).
