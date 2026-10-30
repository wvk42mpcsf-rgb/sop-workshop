# FOLK — the Survive On Pillars handbook (start here)

Written 2026-10-30 for **Folk** and any other AI that edits **Survive On Pillars** (SOP). You know Roblox. This folder explains *this* game: how it is built, how to change it without breaking it, and what has already been tried.

Everything here was read from the **live test place, version 564** (downloaded 2026-10-30), not from memory. The real code is in [`scripts/`](scripts/) (read-only export, one file per script).

## Read these in order

| # | File | What it tells you | Time |
|---|---|---|---|
| 1 | [01-SAFETY.md](01-SAFETY.md) | **Read before you touch anything.** How publishing works, the exact safe way to change the game, what you must never touch. | 5 min |
| 2 | [02-GAME-OVERVIEW.md](02-GAME-OVERVIEW.md) | The map, the round loop, items, water, pillar collapse, how a round starts and ends. | 5 min |
| 3 | [03-BLESSINGS.md](03-BLESSINGS.md) | All 17 blessings, odds and pity, how rolling and the morph work, **how to add a new blessing** (worked example). | 10 min |
| 4 | [04-SCRIPT-MAP.md](04-SCRIPT-MAP.md) | Every script in the place: where it is, what it does, which remotes it uses. | look up |
| 5 | [05-AVATARS.md](05-AVATARS.md) | The locked avatar method, allowed fixes, the re-bake work, how to check an avatar in the real client. | 5 min |
| 6 | [06-CUTSCENES.md](06-CUTSCENES.md) | Roll cutscenes (Legendary and up only), how they are wired, what is approved. | 5 min |
| 7 | [07-HISTORY-AND-LESSONS.md](07-HISTORY-AND-LESSONS.md) | Version history and the lessons learned, including the baseplate incident. | 5 min |
| 8 | [08-TOOLS.md](08-TOOLS.md) | How the place file is edited and published with scripts, so you can do the same with your own tools. | 5 min |
| — | [scripts/](scripts/) | The source of every active script in v564, path = instance path. | look up |

## The five rules that matter most

1. **Publishing replaces the whole game.** A place publish is not a patch. Whatever file you upload *becomes* the game. Upload a baseplate and the game is a baseplate.
2. **Always start from the exact highest version number**, edit inside that file, and check the version again right before you publish. The "latest" download link can serve an old copy.
3. **One publisher at a time.** Tell the owner before you publish, so the other editor can pause.
4. **Never touch the locked systems** (Shop, data saving, Battle Pass, purchases, round system, pillar collapse, water, centre loot, fonts, ability HUD, roll cutscene, roll view) and **never touch player data**.
5. **The game stays PRIVATE.** Never change its visibility. No paid or UGC assets.

## Words

- Players see **"blessing"**. Never write "power" or "kit" in anything a player can read. (In the code a blessing is called a *kit*: `KitHandler`, `KitManager`, `KitRigs`, `CurrentKit`. That is fine inside code; just never on screen.)
- **SOP Test** = the private test place. All work happens there.
- **v564** = place version 564. Every publish adds one version number.

## Other folders in this repo (older, still useful)

- `shared-memory/` — game facts, the decisions log, one card per blessing (`shared-memory/blessings/`).
- `learning-loop/game-lessons.md` — what the owner loved and rejected, scored.
- `SCRIPT-INDEX.md` — the older system-to-script index (points at `live-v508/`). For the current code use `FOLK/scripts/`.
- `live-v508/` — an older code export (v508). **Out of date**: 56 versions behind. Do not build from it.
- `place/` — the v508 place file in parts. **Out of date. Never publish it.** It is 56 versions old and would undo weeks of work.
