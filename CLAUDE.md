# CLAUDE.md — Polypode Quetes (Addon WoW)

Conventions communes et procédure de documentation de tous les modules Polypode (chargées
automatiquement, quel que soit le dossier ouvert) :

@../Polypode/MODULES.md

Addon compagnon de **Polypode** (dossier voisin `../Polypode`, dépôt séparé) : comparer les quêtes des
**personnages groupés** et partager celles qui manquent. Rester **léger** : ne pas refaire le suivi de
quêtes de Blizzard. La 1.x (quêtes du leader) a été reprise par le panneau « Quêtes » de Suivi, qui
reste et couvre aussi les personnages déconnectés ; la 2.0 est une réécriture complète.

**État** : 2.0.0 écrite le 2026-12-29, partage essayé sur Forever le même jour ; abandon à distance et acceptation automatique aussi. Nettoyer, Synchro et
« toujours conserver » essayés le 2026-12-30. 2.2.0 : mode solo
essayé en jeu. 2.3.0 : attente vue en
jeu, trop courte. 2.4.0 (groupes, bilan, attente chez tous) essayée le
2026-12-30. 2.5.0 (Suivre les communes) : coche bien les communes en jeu. 2.6.0 (synchro rapide, Terminer) essayée le 2026-12-30.
2.7.0 (croix, redimensionnement) essayée le même jour. Essai Retail bon le même jour.
2.8.0 (campagne, importante, légendaire, arme prodigieuse non cochées d'office : `SpecialMark`, marques 16 à 128 ;
une arme prodigieuse avait été abandonnée à l'essai) simulée. **Rien de publié**.

## Architecture

| Fichier | Rôle |
|---|---|
| `Polypode_Quetes.toc` | `## Dependencies: Polypode` ; `PolypodeQuetesDB` par personnage (réglages `DEFAULTS` de Fenetre.lua, position `x` / `y`) ; `PolypodeQuetesKeep` (quêtes à toujours conserver) et `PolypodeQuetesTest` (journal d'essai) de compte ; ordre `Locale → Locales → Journal → Partage → Nettoyage → Fenetre` |
| `Locale.lua`, `Locales/*.lua` | Textes (`ns.L`), voir MODULES.md « Langues » |
| `Journal.lua` | Message `QUETES:token:nom-royaume:opération:arguments` (`ns.handlers[opération]`, `ns.Send`, `ns.Command` = ordre à un personnage, exécuté sur place pour soi). `D` journal (`id-niveau-marques-avancement`), `T` quêtes des autres déjà rendues, `C` refus à oublier. Marques `ns.MARK` : partageable, terminée, classe, métier (`HeaderMark` : en-tête du journal = nom de la classe ou d'un métier ; aucun champ du jeu ne le dit). `ns.GetParticipants` (groupés, connectés, journal reçu), `ns.GetState`, `ns.GetQuestList`. `ns.GetWaiting` : journaux attendus (groupés, connectés, token reconnu ; demandés par `Q` après 0,5 s puis toutes les 3 s) et personnages sans réponse (30 s) ; Partager, Synchro et Nettoyer refusent tant qu'on attend. En mémoire seulement |
| `Partage.lua` | Le client cliqué conduit (`run`, une quête à la fois) : `E` annonce au receveur (accepte seul pendant 20 s), `G` ordre au donneur (`QuestLogPushQuest`), réponses `O` acceptée / `F` refusée. Refus lus dans les messages `ERR_QUEST_PUSH_<code>_S` du client du donneur (`AnswerPatterns`, langue du jeu, forme « \|2 %s » du français) ; retenus sauf `TRANSIENT`. Pause si un personnage est en combat. Abandon `A` (même suite d'appels que Blizzard), vérifié 3 s après, échec `X`. `ns.TrackCommon` (message `V`, liste des communes) : cases du suivi de Blizzard (`AddQuestWatch` / `RemoveQuestWatch`), hors combat, quêtes du journal seulement. `E`, `G`, `A`, `V` acceptés seulement d'un personnage du groupe |
| `Nettoyage.lua` | Quêtes conservées (`ns.IsKept`, `ns.SetKept`, message `K` : la date la plus récente l'emporte entre comptes). `ns.GetCleanList` : quêtes non communes qu'un partage ne rendra pas communes, avec `owners` et `reason` (nil = cochée d'office : non partageable, sans avancement). `ns.AskClean` : confirmation, puis un ordre `A` à la fois (0,5 s), situation relue avant chacun, pause en combat, bilan 4 s après. `ns.Synchronize` : `ns.ToggleShareAll(suite)` puis aperçu, jamais si le partage est arrêté. `ns.Announce` (message `W`) dit aux autres clients où en est celui-ci ; `ns.GetRemoteWork` : travail d'un autre, oublié après 20 s sans nouvelle. `ns.IsBusy` : ici ou ailleurs ; `ns.RequestStop` arrête où que ce soit (message `S`), `ns.Stop` ce client seulement. Bilans : `ns.lastShare` (Partage.lua), `ns.lastClean` |
| `Fenetre.lua` | `PolypodeQuetesFrame` (`P.ToggleQuetes`, `P.ui.quetesFrame`) : bouton Synchro et menu « Autres... », liste `P.CreateScrollList` en groupes (`SECTIONS`, `BuildItems` ; en-têtes = lignes avec `section`), raison sur la ligne (`RightText`), bilan en bas (`ResultText`), fond et bordure en option peints par `Paint` (pas `P.SkinFrame`, qui impose fond et barre de titre). Commandes posées à `PLAYER_LOGIN` : Suivi inscrit les mêmes au chargement, la dernière l'emporte. Aperçu du nettoyage dans la même fenêtre (`ns.SetCleanMode`, `ticks` fixé à l'ouverture : une quête apparue ensuite n'est pas cochée). Mode solo : bouton `hideInSolo`, `OnPolypodeRefresh` (crochet sur `P.RefreshUI`) arrête tout et ferme la fenêtre, puis la rouvre |

## Essais en jeu

`/poly quetes test` active ou arrête le journal d'essai (`PolypodeQuetesTest.lines`, 400 lignes) :
relevé du journal de quêtes avec ses en-têtes, partages, réponses du jeu, abandons, actions bloquées.
L'activer sur chaque client, puis `/reload` pour l'écrire sur le disque.

Vu sur Forever (2026-12-29, Prune et Tuon) : partage enchaîné dans les deux sens ; refus tous reconnus en
français (`LOW_LEVEL`, `PREREQUISITE`, `RACE`, `INVALID`) ; en-tête de classe reconnu (1498 sous
« Guerrier »), mais **pas les métiers** : 97904 (pêche) est sous « Campement », 768 (dépeçage) sous
« Thunder Bluff ». Une quête sans objectif peut être « terminée » avec un avancement de 0 (428, 1061).

Abandon demandé par un autre client : non bloqué par le jeu. Quête repartagée acceptée sans clic.

Vu le 2026-12-30 : Synchro puis aperçu, deux abandons enchaînés (un par client), « toujours conserver »
identique sur les deux comptes. Un journal de plus de 255 octets arrive en plusieurs messages : il était lu
à moitié un instant (« 9 communes sur 26 »), d'où `Assemble` (2.2.0).

Mode solo fenêtre ouverte : bon (2026-12-30).

Après un `/reload`, le journal arrivait en 15 à 21 s : il attendait derrière toute la synchro de Polypode.
D'où la file urgente (`P.RegisterMessageHandler(..., true)`, Polypode 2.41) et la demande `Q` immédiate.

Vu en 2.4.0 : attente de 1 s après `/reload`, levée à la même seconde sur les deux clients.

Suivi : EllesmereUIQuestTracker (activé chez Prune et Tuon, `autoTrackZone` dans leur profil) a sa propre liste : les
quêtes suivies **plus toutes celles de la zone**, même non suivies (`BuildList`, `_Custom.lua`). Une quête
décochée par `RemoveQuestWatch` peut donc y rester affichée. Côté jeu, le décochage marche et tient (Prune 11,
Tuon 5, « encore cochées : aucune » 9 min après) ; l'affichage par EllesmereUI est lu dans son code.
Ne pas écrire dans ses données (`ctUntracked`). Le contrôle de `TrackOnly` note « encore cochées : ».

Synchro rapide vue le 2026-12-30 : partage, 2 s, puis suivi, sur les deux clients.

Fenêtre : `PolypodeQuetesDB.width` / `height` : `false` tant que rien n'est choisi à la poignée ; hauteur alors selon le contenu.

Vu le 2026-12-30 : réglages reçus chez Tuon par Polypode Profil 3.24 ; Arrêter depuis l'autre client.

À vérifier : attente (`frame.waiter`, notée « attente : » au journal d'essai) à la connexion, au groupement et
pendant Synchro ; personnage groupé sans le module.

## Dépendances vers Polypode (API publique utilisée)

`P.AddTitleButton`, `P.RegisterSlashCommand`, `P.RegisterMessageHandler`, `P.RegisterPeerCallback`,
`P.WhisperOnline`, `P.IsSender`, `P.MAX_MESSAGE_LENGTH`, `P.GetTeamToken`, `P.GetCharKey`,
`P.GetCharacter`, `P.GetRoster`, `P.IsTokenTrusted`, `P.GetTargetName`, `P.FullName`, `P.GetDisplayName`, `P.FindGroupUnit`, `P.IsSoloMode`, `P.RefreshUI` (crochet),
`P.CreateScrollList`, `P.SetListData`, `P.ShowTooltip`, `P.optionsCategory`, `P.Debug`, `P.ui`. Si
présentes : `P.Font`, `P.GetThemeColor`, `P.OnThemeChanged`, `P.ContextMenu`, `P.RegisterCharacterData`,
`P.NewLocale`, `P.AddTranslations`, `P.OnLanguageApplied`. Toute évolution de ces fonctions dans Polypode
doit rester compatible, ou ce fichier doit suivre.

## Reste à faire

- Raisons « campagne », « arme prodigieuse »... de l'aperçu : pas encore vues en jeu (aucun cas à l'essai Retail du 2026-12-30, bon par ailleurs).
- `PolypodeQuetesDB` est sauvegardé et envoyé par Polypode Profil 3.24 (`SOURCES`) ; `PolypodeQuetesKeep`, une donnée, non.
- À la publication : `MODULES` de `../Polypode/tools/publier_paquet.py`, README de Polypode, page CurseForge.

## Après chaque modification

Appliquer la procédure de `../Polypode/MODULES.md` (« Après chaque modification d'un module »),
sans attendre qu'on le demande, puis commit et push sur `origin` (https://github.com/Baktov/polypode-quetes).
