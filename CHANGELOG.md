# Changelog

Versions follow `MAJOR.MINOR.PATCH`: fixes bump PATCH (1.0.1), new features bump MINOR (1.1.0).
Update `version`/`modversion` in both `mod.info` files on every release.

## 1.1.0 - 2026-12-18

Added:

- Craft the Skill Journal with a Notebook or Notepad too (easier to find than a Diary or Journal).
- Hover summary shows the save date in the player's language format (English: MM/DD/YYYY, Portuguese: DD/MM/YYYY). Works for journals saved in 1.0.0 too.

Fixed:

- Multiplayer: the crafted journal was named `IGUI_SSJ_OwnedName` instead of "<account>'s Journal". The dedicated server does not load the mod's UI texts, so the name now falls back to English there. Journals already crafted with the wrong name are renamed on the next save.
- Split-screen singleplayer: a journal is now bound to the local player who saved it (before, player 2 could recover player 1's journal while player 1 was alive).
- Split-screen: result messages go to the player who used the journal, not always to player 1.
- An unexpected error while saving or recovering no longer breaks the action silently: it is logged and the player gets a message.

## 1.0.0 - 2026-12-17

First public release.

- Skill Journal item and craft recipe (any writing tool + Diary/Journal, any work surface).
- Save and recover skills with a ~60s vanilla progress bar (server-authoritative in MP).
- 2 recoveries per journal, destroyed after the last one.
- Recover only after death; journal bound to its owner.
- Re-save only after gaining XP; new character must recover before saving over.
- Profession/trait bonuses are not carried over.
- Light and literacy required; Fast/Slow Reader change the duration.
- Hover summary with date, recoveries left and saved skills.
- English and Portuguese (BR) translations.
