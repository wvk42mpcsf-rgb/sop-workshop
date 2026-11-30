# live-v1405 — SOP Test code export (dated snapshot: Nov 29, 2026)

Code export from the **published v1405 backup place file** (live v1405, published
2026-11-30T05:12:28.104Z). This is a **dated snapshot of that backup, not verified
current live state** — the live game may have moved on since. The original backup
file is unchanged. This supersedes `live-v1400/` as the newest code export.

## Contents

- `sop-v1405-scripts.zip` (sha256 `bd5224ed2b89ff6cd5f7a8de748411661ba96703225d4ac2f22fa797126309e4`)
  — one `.lua` file per script, mirroring the DataModel tree (`ServerScriptService/...`,
  `ReplicatedStorage/...`, etc.). Naming: `.server.lua` for Script, `.client.lua` for
  LocalScript, `.lua` for ModuleScript. (No `6-` prefix: the v1275 zip's prefix was a
  GitHub web-upload artifact. Do not rename binary files via the web editor, it zeroes them.)
- `MANIFEST.csv` — searchable index: `roblox_path, class, export_file, bytes, sha256`.

## Read in GitHub without unpacking

Open [the complete 587-script map](61-SCRIPT-MAP.md). All exported source is also available in 60 bounded-size Markdown code packs, with original paths, class, starting source lines and full-script hashes. Large scripts have numbered parts. These are separate-script reading copies, not executable bundles. [Verification](62-SOURCE-VERIFICATION.json) reassembled all 587 scripts from the displayed code and matched every manifest size/hash. The original ZIP and manifest are unchanged.

The ZIP itself is not indexed as source. The new text files can be read on demand; search indexing and Muse's own GitHub connector/cache have not been verified. If a preview is incomplete, use the file's Raw view or connector full-file read. Keep the snapshot label with all findings.

See [Muse start page](../MUSE-START-HERE.md). (That page now points at the v1400 snapshot; update it to v1405 when this export lands.)

## Scope

- **587 scripts included** — every live (non-archived) script in the v1405 place: 586 carried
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
  (Same counts as v1382/v1386/v1387/v1388/v1398/v1400: no script was added or removed between v1382 and v1405.)
- **150 scripts changed since v1275** (new hashes): the Nov 20–26 Tab work (Stormbreak loading
  screen rewrite v1336, menu rework, v1279 idle-animation patch on the avatar rigs) plus the
  overnight batches v1348–v1398 (press buffer, hitstop, mastery, augments, titles, KO rewards,
  GUI reskins, streaming, FPS GUI phone fix, native emotes, native leaderboard, ragdoll on big
  knock-offs, victory screen restored, lobby-screen cutscene fix, hit-direction chevron for
  items and blessing Qs, lobby practice pad ring + dummy % tags, code-quality lane:
  gcinfo → collectgarbage, unpack → table.unpack, Animate :connect/:wait modernization,
  Q blessing button ready pop v1388, failed-cash-purchase Shop jump v1389, winner-modal VIP
  multiplier v1390, spectate buttons Shop style v1391, Instance.new parent-last v1392,
  newproxy → table sentinel v1393, gold 2x luck orb v1394, index-milestone claim UI v1395,
  blessing-mastery Q cooldown enforcement for all 17 blessings v1396–v1397, blessing card
  counts the swift augment v1398, sudden-death cold shift v1399, own-pillar ring gold v1400,
  12 distinct pillar colours v1401, win-moment warm grade pulse v1402, COMMON blessing warm
  sand v1403, centre-drop teal ring v1404, own-pillar marker cyan on warm pillars v1405).
  436 scripts are byte-identical to v1275 after redaction
  (373 unique + 63 identical copies).
- **What changed since the v1400 export: exactly 5 scripts** (verified entry-for-entry
  against the v1400 zip; all other 582 scripts byte-identical, same per-file SHAs; total
  10,876,056 → 10,882,405 bytes, +6,349):
  - v1401 (batch 197): `SOPArenaLookNov10` (+2,676: 14,534 → 17,210) — each of the 12 arena
    pillars now its own fixed colour by position (red, orange, gold, lime, green, cyan, sky,
    indigo, purple, magenta, peach, charcoal; centre stays white), full saturated colours so
    they stay distinct after the ~30% slate lerp in `SOPGuiRedesignNov15`.
  - v1402 (batch 198): `WaterRisingEffects` (+1,538: 5,622 → 7,160) — win-moment warm grade
    pulse: on a real win the arena blooms warm gold (MainColor Tint → #FFF2CC, Saturation
    +0.55) for ~1.5s, then settles back; draws get a plain restore.
  - v1403 (batch 199): `BlessingsView` (+93: 61,526 → 61,619) — COMMON blessing cards warm
    sand #C9B8A3 instead of steel #9AA8BF, so Common no longer blurs into Rare blue.
  - v1404 (batch 200): `CenterLootSpawner` (+921: 9,785 → 10,706) — flat Neon teal ring
    (#36D6E7, 9 studs) under the gold Epic centre drop, so the claim spot reads from any pillar.
  - v1405 (batch 201): `OwnPillarMarker` (+1,121: 13,931 → 15,052) — your pillar's rim +
    Highlight outline now go cyan #28ECF2 on warm pillars (red, orange, gold, peach), gold
    elsewhere, fixing the v1400 gold ring washing out on the gold pillar.
  Live v1405 differs from v1400 only by batches 197–201.
- Non-script instances (parts, models, GUIs, values) are not in this export; this is source code only.

## Method notes (read before trusting a path)

- The live set was determined from the v1275 SCRIPT-MAP plus name matching against a fresh
  extraction of the v1405 place file, disambiguated by redacted-content hash, then lowest
  instance index (live scripts carry low indices; archived copies carry high ones). 436 of 587
  paths verified by exact hash against v1275.
- **The Animate group is resolved by PRNT parentage, not hash-match (batch 86 fix).** Batch 85
  changed all 17 live Animate files, so archived copies (which still carry the pre-batch-85
  code) hash-match the v1275 rows and would steal them — the first v1386 build attempt did
  exactly that (11 rows got `SOPAvatarFix_Old` `*_pre_rollback` copies, 6 got the wrong
  blessings). The resolver now matches each Animate row to the candidate whose PRNT parent is
  the same blessing (`KitRigs/<blessing>/Animate`, or `R6Template`), using the parentage map
  in `batch206-work/animate-parents.json` (reused unchanged for v1405 — parentage did not
  change). Every resolved Animate file was verified to carry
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

Applied per the repo's 2026-11-01 redaction rules (same rules as v1275); **567 replacements**,
verified zero remaining hits:

- owner account name → `<owner account>`; test account name → `<test account>` — **0 occurrences
  in the live set; nothing to replace for these two rules**
- owner user id (681077373) → `<owner user id>` — 16
- place id (124238640493920) → `<place id>` — 10
- universe id (10770059892) → `<universe id>` — 1 (NEWSOP universe 10770615055: 0 occurrences)
- game pass ids (6 ids) → `<gamepass id>` — 6
- developer product ids (10 ids) → `<product id>` — 10
- the owner's first name in comments → `the owner` — 524

(Canonical `the owner` count in the staged sources is 597, matching v1400 — 524 replaced
plus 73 already present. The +2 vs v1400 are both replacements in `SOPArenaLookNov10`
(batch 197's new pillar-colour comments mention the owner twice).)

Read-only reference: never paste a placeholder into the game.

## Provenance

Exported 2026-11-29 by Muse (batch 206) from the owner's verified live v1405 backup
(`live-v1405-dec.rbxl`, sha256 `e8b7c64dc4dcba5e328af4e825d8159d82c305b4a1cb97473d66a571cc6a6b91`,
byte-identical to the fresh live download). Public Roblox asset ids (`rbxassetid://...`) are kept as-is.
