# SOP Workshop (sandbox copy of Survive On Pillars)

> **2026-11-19 freshness check (added by Instinct):** the status line and code below are from Nov 2 (v635). The live game is many versions newer and is being edited right now; nothing in this repo is verified current. Newest in-repo starting points: `INSTINCT/00-READ-NOV12-FIRST.md` and `docs/NOV12_CHANGES.md` (Nov 12, matching the `live-v1109/` export). Roblox reference material for helper AIs lives in [`reference/roblox-craft-library/`](reference/roblox-craft-library/README.md) - start at its README. Confirm the current version with the owner before building on anything here. Also (2026-11-20): the helper-bot role called **Tab** in the older text below is now **Muse**; the role's scope and limits are unchanged.

> **2026-11-02, 9:40 PM ET: the live test place is v635 (PRIVATE).** Instinct is the main editor and publishes the test place itself; Tab works on the blessing avatars only right now. **Always start from the latest published version, and never publish over a version newer than the one you built on.** Version log: [`docs/VERSIONS.md`](docs/VERSIONS.md). Current code: `INSTINCT/scripts/` (synced to v635). Rules: `shared-memory/decisions.md` (2026-11-02). Release target: **November 14, 2026**; the game stays PRIVATE until the owner says otherwise.
> **Snapshot notice, checked 2026-11-08:** this repository's game code export is v635 from 2026-11-02, not the current live game. Its older editor-role, version and release-target notes below are historical context, not current authority. Tab owns current game work; verify the latest published build and current owner instructions before planning any implementation. Keep the game private. For the new review library, start at [`free_models_for_tab/START_HERE.md`](free_models_for_tab/START_HERE.md).

> **Editors start at [`INSTINCT/00-START-HERE.md`](INSTINCT/00-START-HERE.md)** — the handbook (written at v567; section 0 of that page is current as of v635): the owner's priorities and standards, safe publishing, every system, one card per blessing, playbooks and the current code. The v508 copy described below is out of date.

This is the **workshop repo** for Survive On Pillars: the editors' handbook (`INSTINCT/`), the dated code export (`INSTINCT/scripts/`, v635), the version log and shared notes. It started on Oct 26, 2026 as a v508 copy for the helper bots in the SOP group chat.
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
- `INSTINCT/scripts/` - STALE: the v635 code export (2026-11-02), one file per script, with `MANIFEST.csv`; the newer export is `live-v1109/` (Nov 12, see `INSTINCT/00-READ-NOV12-FIRST.md`)
- `INSTINCT/scripts/` - **dated repository snapshot of the game code at v635 (2026-11-02)** - not the current live state; the live test place was v747 on 2026-11-06 and may be newer. Every script from that snapshot, exported read-only, one file per script, with `MANIFEST.csv`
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
- `knowledge_for_tab/` - **FOR TAB: game-design knowledge library** (start at [`knowledge_for_tab/README.md`](knowledge_for_tab/README.md)): 20 studied videos across Roblox dev, retention, gameplay loops, UI, monetization and fun, with labeled claims and conditional SOP applications, plus performance/device-fit and analytics/playtesting guides (docs 08-09)
- `free_models_for_tab/` - **FOR TAB: free-model resource index, archives, and reviews**

## Privacy redactions (2026-11-01)

This repo carries no personal info and no account IDs. The owner is written as "the owner"; Roblox account names, user IDs, the universe/place IDs and game pass IDs are written as placeholders (`<owner account>`, `<test account>`, `<owner user id>`, `<universe id>`, `<place id>`, `<gamepass id>`). The real values live only in the place itself and in the publish tools on the publishing machine. The code exports here are read-only reference: never paste a placeholder into the game, and never commit a real ID, name, phone number, email, token or cookie. History was squashed to one fresh commit on 2026-11-01 for privacy (base: v597 docs).

## The place file

The old v508 place file (`place/*.part*`) was removed from the repo for privacy: it carried names and IDs inside its scripts, and it was 89 versions out of date. Always download the exact latest version of the test place through the publish tools and build on that (see `INSTINCT/01-SAFETY.md`).
