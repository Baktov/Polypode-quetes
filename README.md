# Polypode Quêtes

*English version: [README.en.md](README.en.md)*

Petite fenêtre qui compare les journaux de quêtes de vos **personnages groupés** et partage les
quêtes qui manquent aux uns ou aux autres. Elle ne remplace pas le suivi de quêtes de Blizzard.
Addon compagnon de [Polypode](https://github.com/Baktov/polypode), séparé.

Nécessite **Polypode 2.36** ou plus récent.

> **Langues** : français, anglais, allemand, espagnol, italien et portugais du Brésil, selon la
> langue choisie dans Polypode (option « Langue / Language »). Les traductions ont été faites avec
> l'aide de Claude, l'IA d'Anthropic : les retours de joueurs dont c'est la langue maternelle sont
> les bienvenus ([issue GitHub](https://github.com/Baktov/polypode-quetes/issues)).

---

## Installation

1. Installer d'abord **Polypode** (dépendance obligatoire).
2. Placer le dossier `Polypode_Quetes` dans `World of Warcraft/_retail_/Interface/AddOns/`
   (et, pour **WoW Forever**, dans `World of Warcraft/_forever_/Interface/AddOns/`).
3. Cocher « Polypode Quêtes » dans la liste des AddOns, **sur chaque personnage** à comparer.

---

## Utilisation

Le bouton **Quêtes** de Polypode ou `/poly quetes` ouvre la fenêtre. Seuls sont comparés les
personnages **du groupe**, connectés, dont le compte est reconnu par Polypode et qui ont ce module.

Tant que les journaux de quêtes des autres personnages ne sont pas arrivés, et pendant un partage ou un
nettoyage, la fenêtre affiche une attente et ses boutons sont inactifs (sauf **Arrêter**). Un personnage
qui ne répond pas au bout de 12 secondes est nommé en bas de la fenêtre.

- **Synchro** : partage tout ce qui manque, puis ouvre l'aperçu du nettoyage.
- **Partager** : chaque personnage partage à son tour les quêtes qui manquent aux autres ; elles sont
  acceptées automatiquement. Le partage attend la fin des combats. **Arrêter** l'interrompt.
- **Nettoyer** : ouvre l'aperçu des quêtes que tous n'ont pas et qu'un partage ne rendra pas communes.
- **Liste** / **Replier** : déplie ou replie la liste.
- **Afficher** : toutes les quêtes, ou seulement celles que tous n'ont pas.
- **Tri** : nombre de personnages l'ayant, nom ou niveau.
- **?** : au survol, rappelle les règles : ce qui est affiché, ce que font Partager, Nettoyer et Synchro, qui abandonne quoi.

Sur chaque ligne, les premières lettres de chaque personnage prennent la couleur de son état : jaune
en cours, vert terminée, rouge manquante, orange partage refusé, gris déjà rendue. L'infobulle donne
le détail (avancement, raison du refus). Un **clic** ouvre le menu : partager cette quête, ou la faire
abandonner à un personnage ou à tous, après confirmation, ou **toujours la conserver**.

### Nettoyer

L'aperçu coche d'office les seules quêtes **non partageables et pas commencées**. Les autres restent
décochées, avec la raison : de classe, de métier, terminée, commencée, déjà rendue par un autre,
partage refusé, toujours conservée. Un **clic** coche ou décoche, un **clic droit** conserve toujours la
quête (choix commun à vos comptes). **Abandonner** demande une confirmation ; sans elle, rien n'est abandonné.

La fenêtre et son bouton n'existent pas en **mode solo** de Polypode.

---

## Fonctionnement

- Un partage refusé (niveau trop bas, quête préalable manquante...) n'est pas réessayé par
  **Partager**, jusqu'à ce que le personnage gagne un niveau ou rende une quête, ou jusqu'au
  prochain `/reload`. Le menu d'une quête permet de réessayer.
- Le jeu n'indique pas les quêtes de classe ou de métier : elles sont reconnues à l'en-tête du journal
  sous lequel il les range. Une quête de classe n'est proposée qu'aux personnages de la même classe.
  Sur WoW Forever, les quêtes de métier ne sont souvent pas reconnues : les vérifier dans l'aperçu.
- Rien n'est gardé entre deux sessions, sauf les réglages de la fenêtre et les quêtes à toujours conserver.
- `/poly quetes` ouvrait le panneau « Quêtes » de Polypode Suivi : celui-ci reste accessible par son
  bouton, et montre aussi les personnages déconnectés.

---

## Options

Dans **Options → AddOns → Polypode → Quêtes** (réglages propres à chaque personnage) :

| Option | Défaut | Effet |
|---|---|---|
| Fond | Oui | Fond de la fenêtre, à la couleur du thème de Polypode |
| Bordure | Oui | Bordure de la fenêtre, à la couleur du thème de Polypode |

---

## Licence

Polypode Quêtes est un logiciel libre, sous licence **GNU GPL version 3** (fichier
[`LICENSE`](LICENSE)) : vous pouvez le reprendre, le modifier et le redistribuer, à condition de
garder cette licence et de citer l'auteur. Copyright (C) 2026 Baktov.

## Version

`2.3.0` : attente affichée pendant la réception des journaux, le partage et le nettoyage ; un journal qui n'arrive pas est redemandé, et un personnage sans réponse est nommé.
`2.2.0` : « ? » qui rappelle les règles ; infobulles aux retours à la ligne plus nets ; un long journal de quêtes n'est plus lu à moitié pendant sa réception.
`2.1.0` : boutons Nettoyer (aperçu à cocher, puis confirmation) et Synchro (partage puis aperçu), quêtes à toujours conserver ; fenêtre fermée et commande indisponible en mode solo.
`2.0.0` : nouveau module : comparaison des quêtes des personnages groupés, partage de tout ce qui manque avec acceptation automatique, partage et abandon quête par quête, fond et bordure en option.
`1.3.0` : obsolète : fonctions reprises par le panneau « Quêtes » de Polypode Suivi 1.23.0 ; l'addon ne fait plus que rappeler, à la connexion, qu'il peut être désactivé.
`1.2.0` : masqué en mode solo de Polypode (0.54.0) : bouton retiré de la fenêtre et de la barre flottante, fenêtre fermée.
`1.1.0` : clic sur une quête pour l'ouvrir dans le journal de quêtes.
`1.0.0` : fenêtre « Quêtes de l'équipe » sortie de Polypode 0.48.3.
