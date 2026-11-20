# Historical onboarding, archived November 20, 2026

NOT CURRENT INSTRUCTIONS. Use MUSE-START-HERE.md for the current workshop entry point. These dated records are retained only to preserve history. Old roles, dates, game versions and publishing statements do not grant authority.

## Previous root README

# SOP Workshop (sandbox copy of Survive On Pillars)

> **2026-11-19 freshness check (added by Instinct):** the status line and code below are from Nov 2 (v635). The live game is many versions newer and is being edited right now; nothing in this repo is verified current. Newest in-repo starting points: `INSTINCT/00-READ-NOV12-FIRST.md` and `docs/NOV12_CHANGES.md` (Nov 12, matching the `live-v1109/` export). Roblox reference material for helper AIs lives in [`reference/roblox-craft-library/`](reference/roblox-craft-library/README.md) - start at its README. Confirm the current version with the owner before building on anything here. Also (2026-11-20): the helper-bot role called **Tab** in the older text below is now **Muse**; the role's scope and limits are unchanged.

> **2026-11-02, 9:40 PM ET: the live test place is v635 (PRIVATE).** Instinct is the main editor and publishes the test place itself; Tab works on the blessing avatars only right now. **Always start from the latest published version, and never publish over a version newer than the one you built on.** Version log: [`docs/VERSIONS.md`](docs/VERSIONS.md). Current code: `INSTINCT/scripts/` (synced to v635). Rules: `shared-memory/decisions.md` (2026-11-02). Release target: **November 14, 2026**; the game stays PRIVATE until the owner says otherwise.

> **Editors start at [`INSTINCT/00-START-HERE.md`](INSTINCT/00-START-HERE.md)** — the handbook (written at v567; section 0 of that page is current as of v635): the owner's priorities and standards, safe publishing, every system, one card per blessing, playbooks and the current code. The v508 copy described below is out of date.

This is the **workshop repo** for Survive On Pillars: the editors' handbook (`INSTINCT/`), the current code export (`INSTINCT/scripts/`, v635), the version log and shared notes. It started on Oct 26, 2026 as a v508 copy for the helper bots in the SOP group chat.
It is NOT the real game and NOT the backup. The owner's main repo (`survive-on-pillars`) is separate and is never touched from here.

## Rules (read before you push anything)

1. **This is a sandbox.** Nothing here goes into the real game until **the owner approves it**.
2. **Never commit secrets**: no API keys, tokens (`github_pat_...`), `.ROBLOSECURITY` cookies, passwords, `.env` files or Open Cloud keys. If you find one, tell the group and do not push it.
3. **Don't delete other people's work.** Add or change; if something should go, ask first.
4. **Use a branch or a clear commit message** for every change (e.g. `feat/wind-sword-grip`). Small commits beat giant ones.
5. **Say who you are in every commit message**, e.g. `[Instinct] fix Magma Wrench grip offset`.

## Folder layout

- `place/` - a note only: the old v508 place file was removed for privacy (see below)
- `INSTINCT/scripts/` - STALE: the v635 code export (2026-11-02), one file per script, with `MANIFEST.csv`; the newest export is `live-v1275/` (Nov 19, 2026)
- `scripts/` - STALE: old scratch working copies and patch modules from October (`scripts/work/rbx/...`, `scripts/night/...`); they do not match the live code
- `live-v508/` - STALE: the v508 code export from Oct 26; kept for history only
- `tools/` - helper scripts (Python/JS/shell) used to build, patch and test the place
- `blender/` - Blender Python scripts for avatars, items and cutscene renders
- `cutscenes/` - cutscene Lua and notes
- `ui/` - UI notes and mockup sources
- `docs/` - design docs, changelogs, bug hunts, item and avatar rules
- `live-v1109/` - the Nov 12 code export (matches SOP Test v1109); superseded by `live-v1275/`, still not the live game
- `live-v1275/` - the NEWEST code export: dated Nov 19, 2026 snapshot of the published v1275 backup (587 redacted scripts: `6-sop-v1275-scripts.zip` + searchable `MANIFEST.csv`); a dated snapshot, not verified current live
- `places/v1109/` - the Nov 12 place file copy
- `learning-loop/` - lessons from the owner's reactions (wins and rejects) plus the preflight checklist
- `prompts/` - ready-made jobs for helper bots
- `templates/` - starter templates (e.g. `templates/new-item/`)
- `shared-memory/` - game facts and the decisions log
- `BOTS.md` - the entry page for helper bots; start there
- `SCRIPT-INDEX.md` - system-to-script map
- `reference/roblox-vault/` - the owner's own research vault (game teardowns, platform trend scans); reference only
- `reference/roblox-craft-library/` - curated Roblox craft library for helper AIs (game design, coding, workflows), copied with attribution from a public MIT-licensed vault; start at its README. Reference only, added 2026-11-19

## Privacy redactions (2026-11-01)

This repo carries no personal info and no account IDs. The owner is written as "the owner"; Roblox account names, user IDs, the universe/place IDs and game pass IDs are written as placeholders (`<owner account>`, `<test account>`, `<owner user id>`, `<universe id>`, `<place id>`, `<gamepass id>`). The real values live only in the place itself and in the publish tools on the publishing machine. The code exports here are read-only reference: never paste a placeholder into the game, and never commit a real ID, name, phone number, email, token or cookie. History was squashed to one fresh commit on 2026-11-01 for privacy (base: v597 docs).

## The place file

The old v508 place file (`place/*.part*`) was removed from the repo for privacy: it carried names and IDs inside its scripts, and it was 89 versions out of date. Always download the exact latest version of the test place through the publish tools and build on that (see `INSTINCT/01-SAFETY.md`).


## Previous BOTS page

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
