# live-v1377 — SOP Test code export (dated snapshot: Nov 26, 2026)

Code export from the **published v1377 backup place file** (live v1377, published
2026-11-26T09:11:10.879Z). This is a **dated snapshot of that backup, not verified
current live state** — the live game may have moved on since. The original backup
file is unchanged. This supersedes `live-v1275/` as the newest code export.

## Contents

- `sop-v1377-scripts.zip` — NOT in this repository commit: the push used here carries text files only, so the binary ZIP stayed local (sha256 `e738c705a384ad2e32c04d9a6d5bc888484be356fbfa98626168012d70ec608a`). Its contents — one `.lua` file per script, mirroring the DataModel tree (`ServerScriptService/...`, `ReplicatedStorage/...`, etc.), naming `.server.lua` for Script, `.client.lua` for LocalScript, `.lua` for ModuleScript — are fully represented below by the 60 packs + `MANIFEST.csv`.
- `MANIFEST.csv` — searchable index: `roblox_path, class, export_file, bytes, sha256`.

## Read in GitHub without unpacking

Open [the complete 587-script map](61-SCRIPT-MAP.md). All exported source is also available in 60 bounded-size Markdown code packs, with original paths, class, starting source lines and full-script hashes. Large scripts have numbered parts. These are separate-script reading copies, not executable bundles. [Verification](62-SOURCE-VERIFICATION.json) reassembled all 587 scripts from the displayed code and matched every manifest size/hash. The original ZIP (kept locally, sha256 `e738c705a384ad2e32c04d9a6d5bc888484be356fbfa98626168012d70ec608a`) and manifest are unchanged.

The ZIP itself is not indexed as source. The new text files can be read on demand; search indexing and Muse's own GitHub connector/cache have not been verified. If a preview is incomplete, use the file's Raw view or connector full-file read. Keep the snapshot label with all findings.

See [Muse start page](../MUSE-START-HERE.md). (That page now points at this v1377 snapshot.)

## Scope

- **587 scripts included** — every live (non-archived) script in the v1377 place: 586 carried
  from the v1275 live set plus `StarterPlayer/StarterPlayerScripts/SOPLowGfx_unproven`
  (low-graphics client, enabled in live since v1344), including 8 content-identical copies
  kept at their distinct DataModel paths (e.g. each GUI's own `DarkSkin` / `ButtonAnimator`),
  since identical code at different paths can have different runtime roles.
- **1,166 archived copies excluded** — same ancestry rule as v1275 (inside ServerStorage
  `_Removed` / Removed / `SOPvNNN` / `_old` / `_pre` / nextpass backup folders, test scripts,
  path-encoded dotted-name copies, and Disabled copies of live scripts).
  (`StarterPlayerScripts/SOPv215_AmbientAudio` is version-stamped but sits in a live folder, so it is
  **included** at its original path, as in v1275.)
- **Reconciliation:** 587 included + 1,166 archived = 1,753 scripts total in the place file.
  (v1275 was 587 + 1,167 = 1,754. The one-script drop is `ServerScriptService/DoozaTestGrant`,
  deleted from the place after v1275; `SOPLowGfx_unproven` moved archived → live, so the live
  count stays 587.)
- **102 scripts changed since v1275** (new hashes): the Nov 20–26 Tab work (Stormbreak loading
  screen rewrite v1336, menu rework, v1279 idle-animation patch on the avatar rigs) plus the
  overnight batches v1348–v1377 (press buffer, hitstop, mastery, augments, titles, KO rewards,
  GUI reskins, streaming, FPS GUI phone fix, native emotes, native leaderboard). 484 scripts are
  byte-identical to v1275 after redaction (409 unique + 75 identical copies).
- Non-script instances (parts, models, GUIs, values) are not in this export; this is source code only.

## Method notes (read before trusting a path)

- The live set was determined from the v1275 SCRIPT-MAP plus name matching against a fresh
  extraction of the v1377 place file, disambiguated by redacted-content hash, then lowest
  instance index (live scripts carry low indices; archived copies carry high ones). 484 of 587
  paths verified by exact hash against v1275.
- **PRNT ancestry is not recoverable from the place file.** The parent chunk decodes to
  nonsense (every script's parent reads as the root; a shift test over 185 known
  service-children matched 0/185). This was re-verified for v1377; do not trust parent chains.
- **`SOPLowGfx_unproven`'s path is inferred, not ancestry-verified:** it is placed at
  `StarterPlayer/StarterPlayerScripts/` because every functional sibling (SOPPerfGuard,
  SOPPerfStats, DeviceLayout) lives there and batch records confirm it is an enabled
  LocalScript. If Studio shows it elsewhere, correct the path, not the content.
- Where copies are byte-identical, the flat-file index backing a path is interchangeable;
  paths are correct by content hash, not by index.
- `WinScreenV2` is 920 bytes in this snapshot on purpose: the Nov 22 menu rework removed the
  victory presentation and left a suppressor stub ("Victory presentation removed. Keep legacy
  victory widgets suppressed."). That is the live code, not an export error. `RoundResults`
  (14,392 bytes) is the batch-10 cash-return presentation, not the old results card.

## Privacy redactions

Applied per the repo's 2026-11-01 redaction rules (same rules as v1275); **565 replacements**,
verified zero remaining hits:

- owner account name → `<owner account>`; test account name → `<test account>` — **0 occurrences
  in the live set; nothing to replace for these two rules**
- owner user id (681077373) → `<owner user id>` — 16
- place id (124238640493920) → `<place id>` — 10
- universe id (10770059892) → `<universe id>` — 1 (NEWSOP universe 10770615055: 0 occurrences)
- game pass ids (6 ids) → `<gamepass id>` — 6
- developer product ids (10 ids) → `<product id>` — 10
- the owner's first name in comments → `the owner` — 522

Read-only reference: never paste a placeholder into the game.

## Provenance

Exported 2026-11-26 by Muse (overnight batch 64) from the owner's verified live v1377 backup
(`live-v1377-dec.rbxl`, sha256 `f39dda91d196ee0545641f39032eba3cf7f3ed1c901ebe700270f075b55ad9ac`,
byte-identical to the fresh live download). Public Roblox asset ids (`rbxassetid://...`) are kept as-is.
