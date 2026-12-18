# Simple Skill Journal

Mod for **Project Zomboid Build 42**: save your skills in a Skill Journal and recover them after death. Light, vanilla-style, works in **singleplayer and multiplayer** (server-authoritative).

> Portugues mais abaixo.

![preview](preview.png)

## Features

- **Craft** the Skill Journal with any pen, pencil, marker or crayon + a Diary, Journal, Notebook or Notepad, next to any work surface (table, counter, big rock, stump table...).
- **Save** your skills (right-click the journal, near a work surface, with light). About 1 minute with the vanilla progress bar.
- **Recover** after dying, with a new character. About 1 minute.
- **Hover summary**: save date, days survived, recoveries left and every saved skill level.

## Rules

- Each journal can be recovered **2 times** and is destroyed after the second recovery.
- Recover only after dying (the same character cannot recover twice).
- Bound to its owner: in MP other players cannot use it (username + SteamID; in SP, SteamID).
- Re-saving only if you gained XP since the last save; it does not reset recoveries.
- A new character must recover before saving over a journal from a previous character.
- Profession/trait XP bonuses are not carried over: the new character's bonuses apply, never above the saved level.
- Needs light and the ability to read (Illiterate cannot use it), like vanilla reading.
- Fast Reader ~42s, Slow Reader ~78s. Fixed time, independent of the sandbox reading speed.
- ESC or walking cancels the action: nothing is saved or spent.

Languages: English, Portuguese (BR). Other languages fall back to English.

Current version: **1.1.0** - see [CHANGELOG.md](CHANGELOG.md).

## Repository layout

This repository **is** the Workshop upload folder:

```
SimpleSkillJournal/
├── workshop.txt          # Workshop title, description, tags
├── preview.png           # Workshop image (256x256)
└── Contents/mods/SimpleSkillJournal/
    ├── mod.info
    ├── poster.png
    ├── common/
    └── 42/
        ├── mod.info
        ├── poster.png
        └── media/
            ├── scripts/SimpleSkillJournal.txt              # item + craft recipe
            └── lua/
                ├── shared/SimpleSkillJournal_Shared.lua    # rules (client + server)
                ├── shared/TimedActions/SSJ_JournalAction.lua  # 60s action, complete() on server
                ├── server/SimpleSkillJournal_Server.lua    # save / recover logic
                ├── client/SimpleSkillJournal_Client.lua    # context menu and messages
                ├── client/SimpleSkillJournal_Tooltip.lua   # hover summary
                └── shared/Translate/{EN,PTBR}/             # texts
```

Local development: this repository lives in `~/Zomboid/Workshop/SimpleSkillJournal`, so the game loads and uploads it directly. `~/github/SimpleSkillJournal` is a symlink to it, for editing and git.

Do not do the reverse (Workshop folder as a symlink to the repo): Project Zomboid loads the Lua and translations through it but fails to load `media/scripts/*.txt`, so the item and recipe disappear. The game log (`~/Zomboid/console.txt`) shows a `FileNotFoundException` for `simpleskilljournal.txt`.

Do not stay subscribed to the mod on the Workshop while developing: the downloaded copy has the same mod ID and can be loaded instead of the local one.

## Server setup

Steam Workshop: https://steamcommunity.com/sharedfiles/filedetails/?id=3857991180

In the server `.ini`:

```ini
WorkshopItems=3857991180
Mods=SimpleSkillJournal
```

## License

[MIT](LICENSE). Project Zomboid and its assets belong to The Indie Stone; this license covers only this mod's own files.

---

# Diario de Habilidades (PT-BR)

Mod para **Project Zomboid Build 42**: grave suas habilidades no Diario de Habilidades e recupere depois de morrer. Leve, estilo vanilla, funciona no **solo e no multiplayer**.

- **Fabricar:** qualquer caneta, lapis, marcador ou giz de cera + Diario, Journal, Caderno ou Bloco de notas, perto de qualquer superficie. Busque "diario" no menu de fabricacao.
- **Gravar:** botao direito no diario, perto de uma superficie e com luz (~1 minuto).
- **Recuperar:** depois de morrer, com o personagem novo (~1 minuto).
- **Resumo:** passe o mouse no diario.
- Cada diario recupera **2 vezes** e some depois da segunda.
- So recupera depois de morrer; o diario e do dono.
- Regravar so se ganhou XP desde a ultima gravacao.
- Bonus de profissao e tracos nao passam para o personagem novo.
- Precisa de luz e saber ler. Leitura Dinamica mais rapida, Leitura Lenta mais lenta.
- ESC ou andar cancela: nada e gravado nem gasto.

## Autor

Swamp Server

## Licenca

[MIT](LICENSE).
