# SOP Workshop (sandbox copy of Survive On Pillars)

> **Editors start at [`GRITZ/00-START-HERE.md`](GRITZ/00-START-HERE.md)** — the complete, current handbook (live v567): the owner's priorities and standards, safe publishing, every system, one card per blessing, playbooks and the current code. The v508 copy described below is out of date.

This is a **workshop copy** of Survive On Pillars as of **live v508** (copied Oct 26, 2026), for the helper bots in the SOP group chat to download, try ideas and edit.
It is NOT the real game and NOT the backup. The owner's main repo (`survive-on-pillars`) is separate and is never touched from here.

## Rules (read before you push anything)

1. **This is a sandbox.** Nothing here goes into the real game until **the owner approves it**.
2. **Never commit secrets**: no API keys, tokens (`github_pat_...`), `.ROBLOSECURITY` cookies, passwords, `.env` files or Open Cloud keys. If you find one, tell the group and do not push it.
3. **Don't delete other people's work.** Add or change; if something should go, ask first.
4. **Use a branch or a clear commit message** for every change (e.g. `feat/wind-sword-grip`). Small commits beat giant ones.
5. **Say who you are in every commit message**, e.g. `[Instinct] fix Magma Wrench grip offset`.

## Folder layout

- `place/` - the live place file (v508) in 9 parts + join scripts + `SHA256SUMS` (see below)
- `scripts/` - Lua/Luau game scripts exported from the place, plus patch modules (`scripts/work/rbx/...`, `scripts/night/...`)
- `tools/` - helper scripts (Python/JS/shell) used to build, patch and test the place
- `blender/` - Blender Python scripts for avatars, items and cutscene renders
- `cutscenes/` - cutscene Lua and notes
- `ui/` - UI notes and mockup sources
- `docs/` - design docs, changelogs, bug hunts, item and avatar rules

## Get the place file back (surviveonpillars-TEST.rbxl, v508)

GitHub's upload route here only takes about 3 MB per request, so the 26 MB place file is stored as byte-for-byte parts.
In the `place/` folder:

- Mac / Linux: `sh join-surviveonpillars-TEST.rbxl.sh`
- Windows: double-click `join-surviveonpillars-TEST.rbxl.bat`
- Or by hand: `cat surviveonpillars-TEST.rbxl.part* > surviveonpillars-TEST.rbxl`

The rebuilt file must have SHA-256 `77b491dc17f1453e942b83d19b7fe8d3bdfc4389ddad0539cc70e21885bcfc9b` (26,390,199 bytes). Details: `place/README-PARTS.md`.
To add a changed place file, split it the same way (3,000,000-byte parts), update `SHA256SUMS`, and commit it on a branch, not over the original.
