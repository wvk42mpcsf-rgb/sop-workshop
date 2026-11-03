# INSTINCT — the Survive On Pillars handbook

This folder is the complete guide for **Instinct**, the AI that now edits **Survive On Pillars** (SOP). You know Roblox; this explains *this* game: what it is trying to be, how it is built, how to change it without breaking it, what the owner wants, what has already been tried and rejected, and what to do next.

> **2026-11-02, 9:40 PM ET: the live test place is v635 (PRIVATE).** Instinct is the main editor and publishes the test place itself; Tab works on the blessing avatars only right now. **Always start from the latest published version, and never publish over a version newer than the one you built on.** Version log: [`docs/VERSIONS.md`](../docs/VERSIONS.md). Current code: `INSTINCT/scripts/` (synced to v635). Rules: `shared-memory/decisions.md` (2026-11-02). Release target: **November 14, 2026**; the game stays PRIVATE until the owner says otherwise.

The handbook was written against the **live test place, version 567** (2026-10-30). What changed since then is in section 0 of [00-START-HERE.md](00-START-HERE.md) and in `../docs/VERSIONS.md`. The real code in [`scripts/`](scripts/) is synced to **v635** (2026-11-02).

## Read in this order

| # | File | What it gives you | Time |
|---|---|---|---|
| 0 | [00-START-HERE.md](00-START-HERE.md) | **Read first.** The owner, the vision, the Nov 14 release target, priorities in order, how the owner likes to work. | 5 min |
| 1 | [01-SAFETY.md](01-SAFETY.md) | **Read before any edit.** Why a publish replaces the whole game, the safe way to change it, the "is this the real game" checklist, the locked list. | 5 min |
| 2 | [02-GAME-OVERVIEW.md](02-GAME-OVERVIEW.md) | The map, the round loop, items, water, pillar collapse, lobby, rewards. | 5 min |
| 3 | [03-BLESSINGS.md](03-BLESSINGS.md) | All 17 blessings, odds, pity, luck, how rolling and the morph work end to end, how to add a blessing. | 10 min |
| 4 | [04-SCRIPT-MAP.md](04-SCRIPT-MAP.md) | Every script outside the archive: where, what, which remotes. | look up |
| 5 | [05-AVATARS.md](05-AVATARS.md) | The locked avatar method, allowed fixes, the re-bake work, real-client checks. | 5 min |
| 6 | [06-CUTSCENES.md](06-CUTSCENES.md) | Roll cutscenes: how they are wired, what is approved, the rules. | 5 min |
| 7 | [07-HISTORY-AND-LESSONS.md](07-HISTORY-AND-LESSONS.md) | Version history from v1 to v567 and the lessons behind every rule. | 5 min |
| 8 | [08-TOOLS.md](08-TOOLS.md) | How the place file is downloaded, edited, checked and published with scripts. | 5 min |
| 9 | [09-DESIGN-PHILOSOPHY.md](09-DESIGN-PHILOSOPHY.md) | The owner's quality bar and style, **ideas he rejected (never re-pitch)**, things that are **not bugs (never report)**. | 5 min |
| 10 | [10-ROADMAP.md](10-ROADMAP.md) | All open work, in priority order, with what each item waits on. | 3 min |
| 11 | [11-INCIDENTS.md](11-INCIDENTS.md) | Every time the game broke, why, and the rule it produced. | 5 min |
| — | [blessings/](blessings/) | **One card per blessing (17):** rarity, ability, cooldown, scripts, avatar status, known issues, what the owner approved and rejected, open work. | look up |
| — | [playbooks/](playbooks/) | Step by step: safe publish, rollback, add a blessing, fix an avatar texture, real-client test (incl. low graphics), bug report format. | when needed |
| — | [tools/](tools/) | `verify-place.luau`: prints the numbers that prove a place file is the real game. | when needed |
| — | [scripts/](scripts/) | Read-only source of every active script in v567 (394 files), path = instance path. | look up |

## The seven rules that matter most

1. **A publish replaces the whole game.** Whatever file you upload *becomes* the game. Always edit inside the exact current version.
2. **Find the live version by number** (N, N+1, … until "not found"). The "latest" link has served a stale copy.
3. **Verify the file before and after publishing:** ~31 MB, **1,263 scripts**, **17 avatar rigs**, ~**374 textured MeshParts**. Size alone is not proof; identical scripts are not proof either.
4. **One publisher at a time. Tell the owner before you publish.** Wait if anyone is testing.
5. **Never touch the locked systems** (Shop, data saving, Battle Pass, purchases, round system, pillar collapse, water, centre loot, fonts, ability HUD, roll screen and roll cutscene) and **never touch player data**.
6. **The game stays PRIVATE.** No UGC or paid assets.
7. **Players see "blessing".** Never "power", never "kit".

## Words used in this handbook

- **The owner**: the game's creator; the only person who approves changes.
- **SOP Test**: the private test place where all work happens. Place and universe ids and API keys come from the owner; they are never written in this repo.
- **vNNN**: place version NNN. Every publish adds one.
- **Kit**: the code's internal word for a blessing (`KitHandler`, `KitRigs`, `CurrentKit`). Fine in code, never on screen.
- **Rig / avatar**: the R6 model a player morphs into for their blessing (`ServerStorage.KitRigs.<name>`).
- **Real client**: the actual Roblox player app joining the live test place (not Studio, not a render).

## Other folders in this repo (older)

- `shared-memory/` — the decisions log (`decisions.md`), game facts, older per-blessing notes from Oct 27 (superseded by `INSTINCT/blessings/`).
- `learning-loop/game-lessons.md` — the owner's feedback, scored into lessons. The important ones are folded into this handbook.
- `SCRIPT-INDEX.md` — the older system-to-script index (points at `live-v508/`). Use `INSTINCT/04-SCRIPT-MAP.md` and `INSTINCT/scripts/` instead.
- `live-v508/` and `place/` — a v508 code export and place file. **Very out of date (59 versions behind). Never build from or publish them.**
