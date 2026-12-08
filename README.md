# Ultimate Supercharged OpenHyperAI

Local-dev fork of [Supercharged OpenHyperAI](https://github.com/anggara-ts/Supercharged-OpenHyperAI) (itself based on [Open Hyper AI](https://github.com/forest0xia/dota2bot-OpenHyperAI)) for Dota 2 patch **7.42**.

In-game identity: **Ultimate Supercharged OpenHyperAI**. Chat `!about` shows this fork’s name. Bot names use DreamLeague Season 30 tags (no `.SHy` suffix).

- **This repo:** https://github.com/shuangliu1993/dota2_ultimate_supercharged_hyperopenai_bot
- **Upstream Supercharged:** https://github.com/anggara-ts/Supercharged-OpenHyperAI
- **Upstream Workshop (reference only):** [Supercharged OpenHyperAI](https://steamcommunity.com/sharedfiles/filedetails/?id=3843444501)

This project is meant to be played via **Local Dev Script**, not by editing the Steam Workshop download.

---

## Play (Local Dev)

1. Clone this repo to a writable path (not under Program Files).
2. Point Dota’s bot folder at this repo’s `bots/` (junction/symlink). Example on Windows:

   ```bat
   mklink /J "C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta\game\dota\scripts\vscripts\bots" "C:\path\to\this-repo\bots"
   ```

   Or run `tools/verify-local-dev.ps1` after linking to confirm the wiring.
3. In Dota 2: **Play → Custom Lobbies → Create → Edit Lobby Settings**:
   - **Server Location:** Local Host
   - **Bot script:** **Local Dev Script** (for Radiant and Dire)
   - **Enable Cheats:** on (needed for Fretbots)
4. Join **slot 1** for mid by default (`Customize.Slot_Roles = { 2, 1, 3, 4, 5 }`). Other slots: 2 carry, 3 offlane, 4 soft support, 5 hard support.
5. Start the game. Bots should look like `Liquid.m1CKe` / `Spirit.Yatoro` (DL S30 tags). Type `!about` — it should say **Ultimate Supercharged OpenHyperAI**.

If names look like Valve defaults, Local Dev is not loading this folder.

### Fretbots (difficulty bonuses)

Fretbots is **vendored in this repo** under `bots/FretBots/` (not a separate branch).

It is a **server** script. Local Host auto-injects it when **Enable Cheats** is on:

1. Lobby **Enable Cheats** on (required). Do **not** need F7 if bootstrap works.
2. Map start runs `listenserver.cfg` / `server.cfg` / `lan_server.cfg` → `exec sohai_fretbots_bootstrap` → `script_reload_code bots/FretBotsBootstrap`.
3. At hero selection, bootstrap loads full Fretbots. Chat shows the vote — type `0`–`10`.
4. Console should print `[SHy-FRETTBOTS] bootstrap` then `[SHy-FRETTBOTS] enabled`.

**Fallback:** press **F7** (`exec sohai_fretbots`) if the vote never appears. Cfg copies live in `install/cfg/` (synced into `<dota>/game/dota/cfg`). Default difficulty is **0** when nobody votes (`bots/customize/fretbots.lua`).

With Fretbots on, `Aggressive_Team_Push` (same file) turns on mid/late team-push bias and wipe-follow. Without Fretbots loaded, default bot farm/push AI is unchanged.

### Human push / defend orders

- Ping an **enemy tower or barracks** once: bots treat it as **force-near** push at desire **0.97** (beats farm).
- `!push top|mid|bot` — force-near push that lane; add `all` for the whole team (`!push mid all`).
- `!def top|mid|bot` — defend that lane (same force tiers).
- Double/triple ping still escalates ask → force-near → force-all for other order kinds.

Settings that should survive upstream syncs belong in:

```text
<Steam>/steamapps/common/dota 2 beta/game/dota/scripts/vscripts/game/customize
```

That overlay wins over `bots/customize/` (see `bots/lib/systems/custom_loader.lua`).

---

## What this fork changes (vs upstream Supercharged)

| Area | Change |
|---|---|
| Branding | Welcome / `!about` → **Ultimate Supercharged OpenHyperAI** |
| Bot names | Random **DreamLeague Season 30** team tags + rosters (`Show_Team_Names`); no `.SHy` suffix |
| Roles | Lobby **slot 1 defaults to mid** via `Customize.Slot_Roles` |
| Fretbots | Vendored into `bots/`; cfg bootstrap auto-start + F7 fallback; default difficulty **0**, vote still enabled |
| Push bias (Fretbots only) | With Fretbots on: from **20:00** prefer team push; wipe (**≥4** dead) hard push floor. Default AI unchanged. |
| Human tower/rax ping | First ping on an enemy tower/barracks is **force-near** at desire **0.97** (beats farm) |
| Meepo | **Banned** in `Customize.Ban` for now (7.42 mid/late hang, often around Aegis fights). Forced lineup picks still work for testing. |
| Tooling | `tools/sync-upstream.ps1`, `tools/verify-local-dev.ps1` |

---

## Settings

Edit durable settings under `vscripts/game/customize/` when possible:

| File | Purpose |
|---|---|
| `general.lua` | Bans (Meepo), forced picks, language, `Slot_Roles`, MatchTrace, etc. |
| `fretbots.lua` | Difficulty, ally scale, vote, sounds, `Aggressive_Team_Push` / wipe bias |
| `hero/*.lua` | Per-hero overrides |

Repo defaults live in `bots/customize/` and are the fallback if the overlay is missing.

### Useful Customize knobs

- `Customize.Slot_Roles` — lobby slot → role (`{ 2, 1, 3, 4, 5 }` = first slot mid)
- `Customize.Show_Team_Names` — DL S30 `Team.player` tags on bot names (default on)
- `Customize.Radiant_Team_Name` / `Dire_Team_Name` — force a tag; empty = random DL S30 team
- `Customize.Ban` — includes `npc_dota_hero_meepo` until the hang is fixed
- `Customize.Radiant_Heros` / `Dire_Heros` / `Debug_Ally_Heros` / `Debug_Enemy_Heros`
- `Customize.MatchTrace` — console decision logging
- `Customize.Fretbots.Aggressive_Team_Push` — Fretbots-only mid/late push bias (requires Fretbots loaded)
- `Customize.Fretbots.Team_Push_Bias_Start` / `Wipe_Dead_Min` — when that bias starts / wipe threshold

---

## In-game chat commands

| Command | What it does |
|---|---|
| `!pos X` | Swap your role with a bot (e.g. `!pos 2` for mid); before the horn |
| `!Xpos Y` | Swap positions X and Y; before the horn |
| `!pick HERO` | Force a bot pick |
| `!ban HERO` | Ban a hero from bot picks during draft |
| `!push top\|mid\|bot [all]` | Force push that lane (`all` = whole team) |
| `!def top\|mid\|bot [all]` | Force defend that lane |
| `!sp XX` | Bot language: `en`, `ru`, `ja`, `zh`, `id` |
| `!about` | Script name + version |

---

## Keep up with upstream

```powershell
powershell -ExecutionPolicy Bypass -File tools/sync-upstream.ps1
```

- `origin` → this fork  
- `upstream` → `anggara-ts/Supercharged-OpenHyperAI`  

Do **not** edit `steamapps/workshop/content/570/3843444501` for lasting changes; Workshop updates overwrite that folder.

---

## Project layout

| Path | What it is |
|---|---|
| `bots/` | Scripts loaded by Local Dev (`vscripts/bots`) |
| `bots/heroes/` | Per-hero skill/item/ability logic |
| `bots/lib/` | Shared systems |
| `bots/customize/` | Default settings (overlay in `game/customize` wins) |
| `bots/FretBots/` | Vendored Fretbots difficulty plugin |
| `bots/Buff/` | Lighter Buff alternative (`script_reload_code bots/Buff/buff`) |
| `bots/mode_*_generic.lua` | Bot modes |
| `tools/` | Dev helpers (sync, verify, logs, export, …) |
| `tests/` | LuaJIT tests |

---

## Credits

Built on **Supercharged OpenHyperAI** ([anggara-ts](https://github.com/anggara-ts/Supercharged-OpenHyperAI)) and **Open Hyper AI** ([forest0xia](https://github.com/forest0xia/dota2bot-OpenHyperAI)), with Fretbots heritage from fretmute and earlier community bot scripts.

## License

MIT, see [`LICENSE`](LICENSE). Upstream MIT notices are preserved.
