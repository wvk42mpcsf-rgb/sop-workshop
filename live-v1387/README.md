# live-v1387 — SOP Test code export (dated snapshot: Nov 28, 2026)

Code export from the **published v1387 backup place file** (live v1387, published
2026-11-28T09:37:11.951Z). This is a **dated snapshot of that backup, not verified
current live state** — the live game may have moved on since. The original backup
file is unchanged. This supersedes `live-v1386/` as the newest code export.

## Contents

- `sop-v1387-scripts.zip` (sha256 `6764e8efc8ad02f97ad68ba328674bceb989216dfb042256255f02ba88ad2121`)
  — one `.lua` file per script, mirroring the DataModel tree (`ServerScriptService/...`,
  `ReplicatedStorage/...`, etc.). Naming: `.server.lua` for Script, `.client.lua` for
  LocalScript, `.lua` for ModuleScript. (No `6-` prefix: the v1275 zip's prefix was a
  GitHub web-upload artifact. Do not rename binary files via the web editor, it zeroes them.)

The ZIP is NOT in this repository commit (text-only push; kept locally with the SHA above).
- `MANIFEST.csv` — searchable index: `roblox_path, class, export_file, bytes, sha256`.

## Read in GitHub without unpacking

Open [the complete 587-script map](61-SCRIPT-MAP.md). All exported source is also available in 60 bounded-size Markdown code packs, with original paths, class, starting source lines and full-script hashes. Large scripts have numbered parts. These are separate-script reading copies, not executable bundles. [Verification](62-SOURCE-VERIFICATION.json) reassembled all 587 scripts from the displayed code and matched every manifest size/hash. The original ZIP and manifest are unchanged.

The ZIP itself is not indexed as source. The new text files can be read on demand; search indexing and Muse's own GitHub connector/cache have not been verified. If a preview is incomplete, use the file's Raw view or connector full-file read. Keep the snapshot label with all findings.

See [Muse start page](../MUSE-START-HERE.md). That page now points at this v1387 snapshot.

## Scope

- **587 scripts included** — every live (non-archived) script in the v1387 place: 586 carried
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
  (Same counts as v1382/v1386: no script was added or removed between v1382 and v1387.)
- **123 scripts changed since v1275** (new hashes): the Nov 20–26 Tab work (Stormbreak loading
  screen rewrite v1336, menu rework, v1279 idle-animation patch on the avatar rigs) plus the
  overnight batches v1348–v1386 (press buffer, hitstop, mastery, augments, titles, KO rewards,
  GUI reskins, streaming, FPS GUI phone fix, native emotes, native leaderboard, ragdoll on big
  knock-offs, victory screen restored, lobby-screen cutscene fix, hit-direction chevron for
  items and blessing Qs, lobby practice pad ring + dummy % tags, code-quality lane:
  gcinfo → collectgarbage, unpack → table.unpack, Animate :connect/:wait modernization).
  463 scripts are byte-identical to v1275 after redaction
  (400 unique + 63 identical copies).
- **What changed since the v1386 export: NOTHING in script content.** All 587 scripts are
  byte-identical to the v1386 export (same per-file SHAs, same MANIFEST.csv, same zip entry
  contents — verified entry-for-entry; total still 10,858,356 bytes). Live v1387 differs
  from v1386 only by batch 106: `LocalScript_SOPGripProbe` Disabled 0 → 1, a PROP byte in
  the place file, not script content. The v1386 export's scripts already were v1387's
  scripts; this export re-labels them as v1387 so the pending commit matches live.
- Non-script instances (parts, models, GUIs, values) are not in this export; this is source code only.

## Method notes (read before trusting a path)

- The live set was determined from the v1275 SCRIPT-MAP plus name matching against a fresh
  extraction of the v1387 place file, disambiguated by redacted-content hash, then lowest
  instance index (live scripts carry low indices; archived copies carry high ones). 463 of 587
  paths verified by exact hash against v1275.
- **The Animate group is resolved by PRNT parentage, not hash-match (batch 86 fix).** Batch 85
  changed all 17 live Animate files, so archived copies (which still carry the pre-batch-85
  code) hash-match the v1275 rows and would steal them — the first v1386 build attempt did
  exactly that (11 rows got `SOPAvatarFix_Old` `*_pre_rollback` copies, 6 got the wrong
  blessings). The resolver now matches each Animate row to the candidate whose PRNT parent is
  the same blessing (`KitRigs/<blessing>/Animate`, or `R6Template`), using the parentage map
  in `batch86-work/animate-parents.json` (reused unchanged for v1387 — parentage did not
  change; only a PROP byte did). Every resolved Animate file was verified to carry
  the batch-85 header comment (except R6Template, which batch 85 deliberately left alone),
  and all 17 show the uniform +234-byte batch-85 delta. A tripwire in the resolver now warns
  if any row is ever assigned a high-index (idx > 400) candidate again.
- **PRNT ancestry is otherwise still not trusted in general.** The parent chunk decodes to
  nonsense for most purposes (batch 78's shift test over 185 known service-children matched
  0/185). The Animate exception works because batch 85 validated the H3 rule (parent = child
  + delta, odd deltas rounded up) against known facts (Dummy_Outer1-4 → DummyTemplates,
  SOPDamagePercentClient → StarterPlayerScripts) and all 17 Animate deltas are even.
- **`SOPLowGfx_unproven`'s path is inferred, not ancestry-verified:** it is placed at
  `StarterPlayer/StarterPlayerScripts/` because every functional sibling (SOPPerfGuard,
  SOPPerfStats, DeviceLayout) lives there and batch records confirm it is an enabled
  LocalScript. If Studio shows it elsewhere, correct the path, not the content.
- Where copies are byte-identical, the flat-file index backing a path is interchangeable;
  paths are correct by content hash, not by index. (Animate is the exception: paths are
  correct by parentage, verified as above.)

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

(Canonical `the owner` count in the staged sources is 595, matching v1386 — 522 replaced
plus 73 already present. Same totals as the v1386 export, as expected: identical script content.)

Read-only reference: never paste a placeholder into the game.

## Provenance

Exported 2026-11-28 by Muse (overnight batch 107) from the owner's verified live v1387 backup
(`live-v1387-dec.rbxl`, sha256 `20fd3e269896def3ab90bf7fc2262962090ca27303ae7c98c614ecb336daf0be`,
byte-identical to the fresh live download). Public Roblox asset ids (`rbxassetid://...`) are kept as-is.
