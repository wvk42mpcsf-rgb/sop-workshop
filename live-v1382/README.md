# live-v1382 — SOP Test code export (dated snapshot: Nov 26, 2026)

Code export from the **published v1382 backup place file** (live v1382, published
2026-11-26T21:11:23.399Z). This is a **dated snapshot of that backup, not verified
current live state** — the live game may have moved on since. The original backup
file is unchanged. This supersedes `live-v1377/` as the newest code export.

## Contents

- `sop-v1382-scripts.zip` (sha256 `f509f8568fa8c0f9af0dff5f069132ef3ca6f84c6ad58c694bddf1452511ec40`)
  — one `.lua` file per script, mirroring the DataModel tree (`ServerScriptService/...`,
  `ReplicatedStorage/...`, etc.). Naming: `.server.lua` for Script, `.client.lua` for
  LocalScript, `.lua` for ModuleScript. (No `6-` prefix: the v1275 zip's prefix was a
  GitHub web-upload artifact. Do not rename binary files via the web editor, it zeroes them.)
  The ZIP is NOT in this repository commit (text-only push; kept locally with the SHA above).
- `MANIFEST.csv` — searchable index: `roblox_path, class, export_file, bytes, sha256`.

## Read in GitHub without unpacking

Open [the complete 587-script map](61-SCRIPT-MAP.md). All exported source is also available in 60 bounded-size Markdown code packs, with original paths, class, starting source lines and full-script hashes. Large scripts have numbered parts. These are separate-script reading copies, not executable bundles. [Verification](62-SOURCE-VERIFICATION.json) reassembled all 587 scripts from the displayed code and matched every manifest size/hash. The original ZIP and manifest are unchanged.

The ZIP itself is not indexed as source. The new text files can be read on demand; search indexing and Muse's own GitHub connector/cache have not been verified. If a preview is incomplete, use the file's Raw view or connector full-file read. Keep the snapshot label with all findings.

See [Muse start page](../MUSE-START-HERE.md). (That page now points at this v1382 snapshot.)

## Scope

- **587 scripts included** — every live (non-archived) script in the v1382 place: 586 carried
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
  (Same counts as v1377: no script was added or removed between v1377 and v1382; only 4 scripts
  changed content — see below.)
- **103 scripts changed since v1275** (new hashes): the Nov 20–26 Tab work (Stormbreak loading
  screen rewrite v1336, menu rework, v1279 idle-animation patch on the avatar rigs) plus the
  overnight batches v1348–v1382 (press buffer, hitstop, mastery, augments, titles, KO rewards,
  GUI reskins, streaming, FPS GUI phone fix, native emotes, native leaderboard, ragdoll on big
  knock-offs, victory screen restored, lobby-screen cutscene fix, hit-direction chevron for
  items and blessing Qs). 483 scripts are byte-identical to v1275 after redaction
  (408 unique + 75 identical copies).
- **What changed since the v1377 export (4 scripts):** `ServerScriptService/ItemHandler`
  (v1378: ragdoll on heavy knock-offs), `StarterPlayer/StarterPlayerScripts/WinScreenV2`
  (v1379: menu-rework suppressor stub replaced by a comment-only script — the victory screen
  is back), `StarterPlayer/StarterPlayerScripts/LobbyArenaScreenClient` (v1380: lobby screen
  no longer freezes on "NEXT ROUND IN 1" during the cutscene hold), and
  `StarterPlayer/StarterPlayerScripts/ItemVFXBoost` (v1381+v1382: hit-direction chevron now
  fires for live items and for blessing Q hits). Total grew +8,468 bytes vs v1377.
- Non-script instances (parts, models, GUIs, values) are not in this export; this is source code only.

## Method notes (read before trusting a path)

- The live set was determined from the v1275 SCRIPT-MAP plus name matching against a fresh
  extraction of the v1382 place file, disambiguated by redacted-content hash, then lowest
  instance index (live scripts carry low indices; archived copies carry high ones). 483 of 587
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
- `WinScreenV2` is 1,155 bytes in this snapshot on purpose: the Nov 22 menu rework left a
  suppressor stub ("Victory presentation removed. Keep legacy victory widgets suppressed."),
  and batch 74 (v1379) replaced it with a comment-only script documenting that RoundUI's
  WinnerModal is the live victory presentation. That is the live code, not an export error.
  `RoundResults` (14,392 bytes) is the batch-10 cash-return presentation, not the old results card.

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

Exported 2026-11-26 by Muse (overnight batch 78) from the owner's verified live v1382 backup
(`live-v1382-dec.rbxl`, sha256 `aca086a89cf2c281574f6def10bfef52505085a338abed4ebde703a448b9ce0d`,
byte-identical to the fresh live download). Public Roblox asset ids (`rbxassetid://...`) are kept as-is.
