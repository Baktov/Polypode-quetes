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

While the quest logs of the other characters have not arrived, and during sharing or cleanup, the window
shows a waiting indicator and its buttons are disabled (except **Stop**). A character that does not answer
within 12 seconds is named at the bottom of the window.

- **Sync**: shares everything that is missing, then opens the cleanup preview.
- **Share**: each character in turn shares the quests the others are missing; they are accepted
  automatically. Sharing waits for combat to end. **Stop** interrupts it.
- **Clean up**: opens the preview of the quests that not everyone has and that sharing will not fix.
- **List** / **Collapse**: expands or collapses the list.
- **Show**: all quests, or only those that not every character has.
- **Sort**: number of characters who have it, name or level.
- **?**: on hover, sums up the rules: what is shown, what Share, Clean up and Sync do, who abandons what.

On each row, the first letters of each character take the color of its state: yellow in progress,
green complete, red missing, orange sharing refused, gray already turned in. The tooltip gives the
details (progress, reason of the refusal). A **click** opens the menu: share this quest, or have one
character or all of them abandon it, after confirmation, or **always keep** it.

### Clean up

The preview only ticks quests that **cannot be shared and are not started**. The others stay unticked,
with the reason: class, profession, complete, started, already turned in by another, sharing refused,
always kept. A **click** ticks or unticks, a **right-click** always keeps the quest (choice shared by
your accounts). **Abandon** asks for confirmation; without it, nothing is abandoned.

The window and its button are not available in Polypode's **solo mode**.

---

## How it works

- A refused share (level too low, missing prerequisite...) is not tried again by **Share** until the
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
