# live-v1275 — SOP Test code export (dated snapshot: Nov 19, 2026)

Code export from the **published v1275 backup place file** (saved Nov 19, 2026). This is a **dated snapshot of that backup, not verified current live state** — the live game may have moved on since. The original backup file is unchanged. This supersedes `live-v1109/` as the newest code export.

## Contents

- `6-sop-v1275-scripts.zip` (sha256 `2ce452f467aaa053d41e88fa085b4ce8cc628766d39e810d0968fcb34d82cbc0`; the `6-` prefix is a GitHub web-upload artifact — do not rename binary files via the web editor, it zeroes them) — one `.lua` file per script, mirroring the DataModel tree (`ServerScriptService/...`, `ReplicatedStorage/...`, etc.). Naming: `.server.lua` for Script, `.client.lua` for LocalScript, `.lua` for ModuleScript.
- `MANIFEST.csv` — searchable index: `roblox_path, class, export_file, bytes, sha256`.

## Read in GitHub without unpacking

Open [the complete 587-script map](61-SCRIPT-MAP.md). All exported source is also available in 60 bounded-size Markdown code packs, with original paths, class, starting source lines and full-script hashes. Large scripts have numbered parts. These are separate-script reading copies, not executable bundles. [Verification](62-SOURCE-VERIFICATION.json) reassembled all 587 scripts from the displayed code and matched every manifest size/hash. The original ZIP and manifest are unchanged.

The ZIP itself is not indexed as source. The new text files can be read on demand; search indexing and Muse's own GitHub connector/cache have not been verified. If a preview is incomplete, use the file's Raw view or connector full-file read. Keep the snapshot label with all findings.

See [Muse start page](../MUSE-START-HERE.md). The latest reported publication at this handoff is v1279, but no v1279 source was fetched by this update. Do not assume this snapshot contains that idle patch or other intervening changes.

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
