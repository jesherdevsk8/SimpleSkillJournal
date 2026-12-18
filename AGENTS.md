# AGENTS.md

Guide for AI coding agents working on this repository, whatever the tool or model. Read it before changing anything. For what the mod does, see [README.md](README.md). For release history, see [CHANGELOG.md](CHANGELOG.md).

## Project

**Simple Skill Journal** is a Project Zomboid **Build 42** mod in Lua. Players save their skills in a journal item and recover them with a new character after death. It works in singleplayer and in multiplayer, where the server is authoritative.

- Mod ID: `SimpleSkillJournal`
- Steam Workshop ID: `3857991180`
- This repository **is** the Workshop upload folder. The in-game uploader sends only `Contents/`, `preview.png` and `workshop.txt`. Files such as `.git`, `README.md` and `AGENTS.md` are never uploaded.

## Working with the maintainer

- Talk to the maintainer in **Brazilian Portuguese**. Write commits, code identifiers and repository docs in **English**.
- Commit, push, tag or publish only when the maintainer asks.
- Never rewrite history that is already on `origin`. Amending or rebasing local, unpushed commits is fine when the maintainer asks.

## Local setup

- The real folder is `~/Zomboid/Workshop/SimpleSkillJournal`. `~/github/SimpleSkillJournal` is a symlink to it. There is only one copy: never copy mod files to a second place.
- **Never make the folder the game reads a symlink.** PZ loads Lua and translations through a symlink but fails to load `media/scripts/*.txt`. When that happens, the item and recipe silently disappear and the log shows `FileNotFoundException ... simpleskilljournal.txt`.
- **Do not stay subscribed to the mod on the Workshop while developing.** The downloaded copy (`~/.steam/steam/steamapps/workshop/content/108600/3857991180`) has the same mod ID and can be loaded instead of the local one.
- Game log: `~/Zomboid/console.txt`. Check it first when in-game behavior does not match the code.
- Game install (to look up vanilla items, recipes and Lua): `~/.steam/steam/steamapps/common/ProjectZomboid/projectzomboid/media/`.

## Workflow: small releases, trunk-based

- `main` always matches what is published on the Workshop.
- Do each change on a short-lived branch: `fix/<topic>` for a bug fix, `feat/<topic>` for something new. Merge it to `main` once it is tested.
- **Keep fixes and features in separate releases.** A fix ships alone as a PATCH release. New features go in a MINOR release. If something new comes up in the middle of a fix, park it for the next release and say so. Do not let a fix release grow.
- If a fix is needed while a feature is in progress, branch the fix from `main`, release it, then rebase the feature branch on top of it.

### Versioning

`MAJOR.MINOR.PATCH`: a fix bumps PATCH (1.1.1), a new feature bumps MINOR (1.2.0).

### Release checklist

1. Set `version` and `modversion` in **both** `Contents/mods/SimpleSkillJournal/mod.info` and `Contents/mods/SimpleSkillJournal/42/mod.info`.
2. In `CHANGELOG.md`, add `## X.Y.Z - YYYY-MM-DD` with **Added** and/or **Fixed** lists.
3. Update `Current version` in `README.md`. If player-facing behavior changed, also update the EN and PT-BR descriptions in `README.md` and `workshop.txt`.
4. Commit with the message `Release X.Y.Z`.
5. The maintainer uploads to the Workshop from the game and tests on their server.
6. Once the test passes: create the annotated tag `vX.Y.Z` on the release commit, then `git push origin main --tags`.
7. Commit the `id=` line the uploader writes into `workshop.txt`. Without it, the next upload creates a new Workshop item.

### Commits

- English, imperative subject line (`Fix journal name in multiplayer`), with an optional body that says why.
- One logical change per commit.

## Code layout

| File | Role |
|---|---|
| `42/media/scripts/SimpleSkillJournal.txt` | Item `Base.SSJ_SkillJournal` and craft recipe `SSJ_MakeSkillJournal` |
| `42/media/lua/shared/SimpleSkillJournal_Shared.lua` | Rules shared by client and server: ownership, character ID, checks, recipe `OnCreate` |
| `42/media/lua/shared/TimedActions/SSJ_JournalAction.lua` | ~60s timed action. `complete()` runs on the server in MP and locally in SP |
| `42/media/lua/server/SimpleSkillJournal_Server.lua` | Authoritative save and recover logic (`SSJ_Server.handle`) |
| `42/media/lua/client/SimpleSkillJournal_Client.lua` | Context menu, result messages, per-character ID |
| `42/media/lua/client/SimpleSkillJournal_Tooltip.lua` | Hover summary under the vanilla tooltip |
| `42/media/lua/shared/Translate/{EN,PTBR}/*.json` | All player-facing text |

All paths above are under `Contents/mods/SimpleSkillJournal/`.

## Rules for code changes

- **The server is authoritative.** The client checks the rules only to warn the player immediately. The server checks everything again in `SSJ_Server.handle`, at the end of the timed action. Never add a client command that saves or recovers: that would let players skip the wait and the checks.
- **Keep saved journals compatible.** State lives in the item's modData (keys `SSJ_*` in `SSJ.KEY_*`). Never rename or reinterpret an existing key. A new key must treat "missing" as the old behavior, because journals saved by older versions do not have it. Example: `SSJ_OwnerSlot`.
- **Never reduce a player's skills.** Recovery only adds missing XP, and never above the saved value.
- **Player-facing text goes in the translation files.** Add every new key to both `EN` and `PTBR`. The PT-BR texts use plain ASCII, without accents, to match the existing files.
- **The dedicated server does not load the mod's `IGUI_` translations.** There, `getText` returns the key itself. Any text built on the server, such as the item name set in `OnCreate` or after a save, needs a fallback (see `textOr` in the shared file).
- Guard engine functions that may not exist in every context, such as `syncItemFields` and `sendRemoveItemFromContainer`, and wrap risky engine calls in `pcall`.
- Code comments are in Portuguese, without accents, like the existing code. Keep them short and about *why*.
- The game runs Kahlua, which implements Lua 5.1. Avoid features from later Lua versions (`goto`, integer division `//`, bitwise operators).
- Use vanilla item IDs, perk IDs and API calls only after checking that they exist in the game install. Perk IDs differ from the display names: Carpentry is `Woodwork`, First Aid is `Doctor`, Sneaking is `Sneak`.

## Testing

There is no automated test suite. Before handing a change over:

1. **Syntax:** parse every changed `.lua` file with a Lua 5.1 parser (`luac5.1 -p file.lua`, or any Lua runtime's `load`). Validate every changed `.json` file.
2. **Singleplayer** (the maintainer runs it, with `-debug` for cheats):
   - Recipes and translations load only when the game starts: restart the game after changing them. Lua changes load when a save is loaded.
   - After loading, grep `~/Zomboid/console.txt` for `FileNotFoundException`, `SimpleSkillJournal` and Lua errors.
3. **Multiplayer:** the maintainer tests on their own server after uploading to the Workshop. Things to check there: the item name, ownership against another account, and messages arriving from the server.

Always tell the maintainer exactly what was verified (syntax, simulated logic) and what still needs an in-game test.
