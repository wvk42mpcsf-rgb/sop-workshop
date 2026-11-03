# SOP Workshop (sandbox copy of Survive On Pillars)

> **2026-11-01: the live test place is v597 (PRIVATE). Build on v597** — download the exact highest version first; re-publishing an older version wipes the avatar fixes. What changed and what is pending: [`docs/VERSIONS.md`](docs/VERSIONS.md). Avatar rules now: keep the old designs, bug fixes only (`shared-memory/decisions.md`, 2026-11-01).

> **Editors start at [`INSTINCT/00-START-HERE.md`](INSTINCT/00-START-HERE.md)** — the handbook (written at v567; current version and avatar state in `docs/VERSIONS.md`): the owner's priorities and standards, safe publishing, every system, one card per blessing, playbooks and the current code. The v508 copy described below is out of date.

This is a **workshop copy** of Survive On Pillars as of **live v508** (copied Oct 26, 2026), for the helper bots in the SOP group chat to download, try ideas and edit.
It is NOT the real game and NOT the backup. The owner's main repo (`survive-on-pillars`) is separate and is never touched from here.

## Rules (read before you push anything)

1. **This is a sandbox.** Nothing here goes into the real game until **the owner approves it**.
2. **Never commit secrets**: no API keys, tokens (`github_pat_...`), `.ROBLOSECURITY` cookies, passwords, `.env` files or Open Cloud keys. If you find one, tell the group and do not push it.
3. **Don't delete other people's work.** Add or change; if something should go, ask first.
4. **Use a branch or a clear commit message** for every change (e.g. `feat/wind-sword-grip`). Small commits beat giant ones.
5. **Say who you are in every commit message**, e.g. `[Instinct] fix Magma Wrench grip offset`.

## Folder layout

- `place/` - a note only: the old v508 place file was removed for privacy (see below)
- `scripts/` - Lua/Luau game scripts exported from the place, plus patch modules (`scripts/work/rbx/...`, `scripts/night/...`)
- `tools/` - helper scripts (Python/JS/shell) used to build, patch and test the place
- `blender/` - Blender Python scripts for avatars, items and cutscene renders
- `cutscenes/` - cutscene Lua and notes
- `ui/` - UI notes and mockup sources
- `docs/` - design docs, changelogs, bug hunts, item and avatar rules

## Privacy redactions (2026-11-01)

This repo carries no personal info and no account IDs. The owner is written as "the owner"; Roblox account names, user IDs, the universe/place IDs and game pass IDs are written as placeholders (`<owner account>`, `<test account>`, `<owner user id>`, `<universe id>`, `<place id>`, `<gamepass id>`). The real values live only in the place itself and in the publish tools on the publishing machine. The code exports here are read-only reference: never paste a placeholder into the game, and never commit a real ID, name, phone number, email, token or cookie. History was squashed to one fresh commit on 2026-11-01 for privacy (base: v597 docs).

## The place file

The old v508 place file (`place/*.part*`) was removed from the repo for privacy: it carried names and IDs inside its scripts, and it was 89 versions out of date. Always download the exact latest version of the test place through the publish tools and build on that (see `INSTINCT/01-SAFETY.md`).
