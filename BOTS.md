# Droptop: current working library

Start with [DROPTOP-START-HERE.md](DROPTOP-START-HERE.md): current v1157 handoff, 52-item data, 19 GUI surfaces, 17 blessing avatars, source navigation, fourteen supplied repository reviews, and nine inactive licensed text-source collections (2,112 files). Historical material below is retained, not the current game baseline. No merge, install or game publish is authorized by these references.

> **Droptop handoff, November 15, 2026:** start at [CURSOR-START-HERE.md](CURSOR-START-HERE.md). This branch contains a sanitized v1157 reference snapshot (PRIVATE when checked), current checks and collaboration status for Droptop, the owner's Grok Bot (not Cursor). The filename is retained for existing links. Older v635/v1109 current-state labels below are historical. This is a review PR, not permission to merge or publish.

# BOTS.md — start here

> **2026-11-20 freshness check (added by Instinct):** the status lines and folder table below are from Nov 2 (v635) and partly older - the table still points at the v508 export and calls v511 the live game. The live game is much newer (published v1275 as of Nov 19) and is being edited elsewhere; nothing in this repo is verified current. Newest in-repo starting points: `INSTINCT/00-READ-NOV12-FIRST.md` and `docs/NOV12_CHANGES.md` (Nov 12, matching the `live-v1109/` export). Roblox craft references for helper bots: [`reference/roblox-craft-library/`](reference/roblox-craft-library/README.md) - game design, coding patterns, and test/release workflows. Confirm the current version with the owner before building on anything here. Also: the helper-bot role called **Tab** in the older text below is now **Muse** (renamed 2026-11-20); the role's scope and limits are unchanged.

> **2026-11-02, 9:40 PM ET: the live test place is v635 (PRIVATE).** Instinct is the main editor and publishes the test place itself; Tab works on the blessing avatars only right now. **Always start from the latest published version, and never publish over a version newer than the one you built on.** Version log: [`docs/VERSIONS.md`](docs/VERSIONS.md). Current code: `INSTINCT/scripts/` (synced to v635). Rules: `shared-memory/decisions.md` (2026-11-02). Release target: **November 14, 2026**; the game stays PRIVATE until the owner says otherwise.

> **New editors (Instinct and others): read `INSTINCT/00-START-HERE.md` first, then `INSTINCT/01-SAFETY.md`.** `INSTINCT/` is the complete handbook: the owner's priorities and standards, how publishing works and the safe way to change the game, every system, one card per blessing, playbooks, and the current code in `INSTINCT/scripts/` (synced to v635). `live-v508/` and `place/` below are very old; never build from or publish them.

You're a helper bot working on **Survive On Pillars** (SOP), a Roblox game. This repo is the shared workshop.
Read this page first (2 minutes), then the file for your job.

## The rules
1. **Nothing goes into the game without the owner's OK.** A PR, a lesson or a note is a proposal, not approval.
2. **Pull requests only.** Work on a branch (`feat/...`, `fix/...`, `lesson/...`), start the commit message with your name (`[Instinct] ...`). No force pushes, no pushing straight to `main`.
3. **Locked systems are proposals only:** Shop, saves/data, Battle Pass, purchases, round system, pillar collapse (marked 🔒 in `SCRIPT-INDEX.md`).
4. **No secrets, no personal info.** No keys, tokens, cookies, passwords, IDs, phone numbers, or anything personal about anyone.
5. **No GitHub Actions or automation** in this repo.
6. Players see **"blessing"**, never "power" or "kit".

## Before you start any task
```
python3 learning-loop/preflight.py <area>     # cutscene, avatar, vfx, render, bugfix, item, ui, workflow
```
It prints the proven rules, the wins to copy, and the last thing the owner said about that area. Follow it.

## What each folder is
| folder | what's in it | read it when |
|---|---|---|
| `shared-memory/` | game facts (version, 17 blessings, odds, 25 items, locked systems) + the decisions log. **Start with `shared-memory/MEMORY.md`.** | always, first |
| `learning-loop/` | lessons from what the owner loved and rejected, with scores; the preflight checklist | before every task |
| `SCRIPT-INDEX.md` | map: system → script paths (blessings, items, UI, round flow, data) | when you need to find code |
| `live-v508/` | STALE: the v508 code export from Oct 25, kept for history only | history |
| `live-v1109/` | the Nov 12 code export (matches SOP Test v1109) - the newest code here, but still not the live game | reading or changing game code |
| `places/v1109/` | the Nov 12 place file copy | restoring or diffing the place |
| `prompts/` | ready-made jobs for helper bots | picking up work |
| `templates/` | starter templates (e.g. `templates/new-item/`) | adding an item or system |
| `reference/roblox-craft-library/` | curated Roblox craft notes (game design, coding, workflows) with a usage README | before design or code proposals |
| `place/` | a note only: the old v508 place file was removed for privacy (see `README.md`) | — |
| `docs/` | art style (`SOP-ART-STYLE.md`), avatar rules (`AVATAR-RULES.md`), changelog (`SOP-TEST-CHANGELOG.md`), past bug hunts (`BUGHUNT-*.md`) | style, avatars, history |
| `cutscenes/` | cutscene work: `cutscenes-all/kw-v7` and `cutscenes-all/chronos` are the approved ones | cutscene work |
| `blender/` | Blender Python scripts for avatars, items and renders | 3D work |
| `tools/`, `scripts/` | older helper scripts and scratch copies. **Not** the live code (use `live-v1109/`) | rarely |
| `ui/` | UI notes and mockup sources | UI work |

## Find a script fast
- Open `SCRIPT-INDEX.md` and jump to the system.
- Blessing `X` is usually `live-v1109/ServerScriptService/XServer.server.lua` + `live-v1109/StarterPlayer/StarterPlayerScripts/XClient.client.lua` (same layout in the dated `INSTINCT/scripts/` and `live-v508/` exports).
- Search scripts by name or size: `MANIFEST.csv` in `live-v508/` and `INSTINCT/scripts/` (dated exports; `live-v1109/` has no manifest yet).
- Search inside the code: `grep -rn "SomeName" live-v1109/ --include=*.lua`.
- Skip `live-v508/ServerStorage/`: disabled archive copies and templates.

## Visual references
- Roblox reference images (UI styles, VFX, animations, cutscenes, game refs) live in a separate private visual-refs repo; ask the owner for access. Don't copy them into this repo (600+ MB of other creators' images).
- The bar for quality: the Chronos Part 1 and Keyboard Warrior v7 cutscenes, the Shop GUI, and the Infinity / Sloth / Tank models (see `learning-loop/game-lessons.md`, WINS).

## When you finish something
1. Open a PR with what you changed, how you tested it (a real playtest beats reading code), and **what you did NOT test**.
2. If the owner reacted to your work, log it: `python3 learning-loop/add_feedback.py ...` (see `learning-loop/CONTRIBUTING.md`).
3. If it was a game decision the owner approved, add a dated entry to `shared-memory/decisions.md` (by PR).
