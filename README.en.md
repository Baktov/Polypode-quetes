# Polypode Quests

*Version française : [README.md](README.md)*

Small window that compares the quest logs of your **grouped characters** and shares the quests some
of them are missing. It does not replace Blizzard's quest tracker. Companion addon of
[Polypode](https://github.com/Baktov/polypode), separate.

Requires **Polypode 2.36** or later.

> **Languages**: French, English, German, Spanish, Italian and Brazilian Portuguese, following the
> language chosen in Polypode ("Langue / Language" option). The translations were made with the help
> of Claude, Anthropic's AI: feedback from native speakers is welcome
> ([GitHub issue](https://github.com/Baktov/polypode-quetes/issues)).

---

## Installation

1. Install **Polypode** first (required dependency).
2. Put the `Polypode_Quetes` folder in `World of Warcraft/_retail_/Interface/AddOns/`
   (and, for **WoW Forever**, in `World of Warcraft/_forever_/Interface/AddOns/`).
3. Tick "Polypode Quests" in the AddOns list, **on each character** to compare.

---

## Usage

The **Quests** button of Polypode or `/poly quests` opens the window. Only characters **in the
group**, online, whose account is recognized by Polypode and who have this module are compared.

**Sync** does it all: it shares the missing quests (each character in turn, accepted automatically), then
opens the cleanup preview. The summary stays at the bottom of the window: how many quests were accepted,
refused and why, abandoned.

Until the quest logs of the other characters have arrived, and during sharing or cleanup, the window shows
a waiting indicator **on every character**; **Stop** works from any of them. A character that does not
answer within 30 seconds is named at the bottom.

- **More...**: share only, clean up only, list order (characters, name, level).
- **List** / **Collapse**: expands or collapses the list.
- **Track common ones**: in Blizzard's quest tracker, leaves only the common quests ticked, on every
  character of the group (after combat if there is one).
  A tracker addon such as EllesmereUI may also show the quests of the zone, even unticked: that is its own
  automatic zone tracking setting.
- **Shift + right-click** on the **Quests** button (floating bar or Polypode window): **quick sync**, without
  opening the window: shares what is missing, then tracks only the common quests, with no cleanup preview.
  **Right-click** alone: options.
- **Cross**: closes the window. **Handle** at the bottom right: resizes it (size kept for each character);
  **double-click** it to return to the automatic size, based on the number of quests.
- **?**: on hover, sums up the rules.

The list has three groups, collapsed or expanded by clicking their heading:

- **To share**: the row says who lacks the quest;
- **Cannot be shared**: the row says why, for each character (level too low, missing prerequisite quest,
  cannot be shared, already turned in...);
- **In common** (collapsed at first): name in yellow, in progress; in green, complete.

The tooltip gives the details (progress, reason of the refusal). A **click** on a quest opens the menu:
share it, have one character or all of them abandon it, after confirmation, or **always keep** it.

### Clean up

The preview only ticks quests that **cannot be shared and are not started**. The others stay unticked,
with the reason: campaign, important, legendary, artifact weapon, class, profession, complete, started, already turned in by another, sharing refused,
always kept. A **click** ticks or unticks, a **right-click** always keeps the quest (choice shared by
your accounts). **Abandon** asks for confirmation; without it, nothing is abandoned.

**Done** closes the preview without abandoning anything.

The window and its button are not available in Polypode's **solo mode**.

---

## How it works

- A refused share (level too low, missing prerequisite...) is not tried again by **Sync** until the
  character gains a level or turns in a quest, or until the next `/reload`. The menu of a quest lets
  you try again.
- The game does not flag class or profession quests: they are recognized by the quest log header they
  are listed under. A class quest is only offered to characters of the same class. On WoW Forever,
  profession quests are often not recognized: check them in the preview.
- Nothing is kept between sessions, except the window settings and the quests to always keep.
- `/poly quests` used to open the "Quests" panel of Polypode Tracker: that panel remains available
  through its button, and also shows offline characters.

---

## Options

In **Options → AddOns → Polypode → Quests** (settings specific to each character):

| Option | Default | Effect |
|---|---|---|
| Background | Yes | Window background, in the color of the Polypode theme |
| Border | Yes | Window border, in the color of the Polypode theme |

---

## License

Polypode Quests is free software under the **GNU GPL version 3** ([`LICENSE`](LICENSE) file): you may
reuse, modify and redistribute it, provided you keep this license and credit the author.
Copyright (C) 2026 Baktov.

Version history: see the "Version" section of the [French README](README.md).
