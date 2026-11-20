# live-v1275 — SOP Test code export (dated snapshot: Nov 19, 2026)

Code export from the **published v1275 backup place file** (saved Nov 19, 2026). This is a **dated snapshot of that backup, not verified current live state** — the live game may have moved on since. The original backup file is unchanged. This supersedes `live-v1109/` as the newest code export.

## Contents

- `6-sop-v1275-scripts.zip` (sha256 `2ce452f467aaa053d41e88fa085b4ce8cc628766d39e810d0968fcb34d82cbc0`; the `6-` prefix is a GitHub web-upload artifact — do not rename binary files via the web editor, it zeroes them) — one `.lua` file per script, mirroring the DataModel tree (`ServerScriptService/...`, `ReplicatedStorage/...`, etc.). Naming: `.server.lua` for Script, `.client.lua` for LocalScript, `.lua` for ModuleScript.
- `MANIFEST.csv` — searchable index: `roblox_path, class, export_file, bytes, sha256`.

**Search limitation:** GitHub's code search does not index inside the zip. Use `MANIFEST.csv` to find a script's path and hash, then read it from the zip. (Zip archive was the authorized bulk path; committing 587 individual files through the web editor was impractical.)

## Scope

- **587 scripts included** — every live (non-archived) script in the v1275 place, including 8 content-identical copies kept at their distinct DataModel paths (e.g. each GUI's own `DarkSkin` / `ButtonAnimator`), since identical code at different paths can have different runtime roles.
- **1,167 archived copies excluded by ancestry** — all sit inside ServerStorage `_Removed` / Removed / `SOPvNNN` / `_old` / `_pre` / nextpass backup folders kept in the place. (`StarterPlayerScripts/SOPv215_AmbientAudio` is version-stamped but sits in a live folder, so it is **included** at its original path.)
- **Reconciliation:** 587 included + 1,167 archived = 1,754 scripts total in the place file.
- Non-script instances (parts, models, GUIs, values) are not in this export; this is source code only.

## Privacy redactions

Applied per the repo's 2026-11-01 redaction rules; **613 replacements**, verified zero remaining hits:

- owner account name → `<owner account>`; test account name → `<test account>`
- owner user id → `<owner user id>`; test account user id → `<test account user id>`
- place id → `<place id>`; universe id → `<universe id>`
- game pass ids → `<gamepass id>`; developer product ids → `<product id>`
- the owner's first name in comments → `the owner`

Read-only reference: never paste a placeholder into the game.

## Provenance

Exported 2026-11-20 by Instinct from the owner's verified Nov 19 v1275 backup (`QXXYTSX3.zip`, sha256-verified against the backup record). Public Roblox asset ids (`rbxassetid://...`) are kept as-is.
