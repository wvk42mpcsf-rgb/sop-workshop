# live-v1398 — SOP Test code export (dated snapshot: Nov 29, 2026)

Code export from the **published v1398 backup place file** (live v1398, published
2026-11-29T16:59:37.887Z). This is a **dated snapshot of that backup, not verified
current live state** — the live game may have moved on since. The original backup
file is unchanged. This supersedes `live-v1388/` as the newest code export.

## Contents

- `sop-v1398-scripts.zip` (sha256 `35f06c4eb24f3e165f4c99db71cadd828d42cf8f9306e929954b276601d977d3`)
  — one `.lua` file per script, mirroring the DataModel tree (`ServerScriptService/...`,
  `ReplicatedStorage/...`, etc.). Naming: `.server.lua` for Script, `.client.lua` for
  LocalScript, `.lua` for ModuleScript. (No `6-` prefix: the v1275 zip's prefix was a
  GitHub web-upload artifact. Do not rename binary files via the web editor, it zeroes them.)
- `MANIFEST.csv` — searchable index: `roblox_path, class, export_file, bytes, sha256`.

## Read in GitHub without unpacking

Open [the complete 587-script map](61-SCRIPT-MAP.md). All exported source is also available in 60 bounded-size Markdown code packs, with original paths, class, starting source lines and full-script hashes. Large scripts have numbered parts. These are separate-script reading copies, not executable bundles. [Verification](62-SOURCE-VERIFICATION.json) reassembled all 587 scripts from the displayed code and matched every manifest size/hash. The original ZIP and manifest are unchanged.

The ZIP itself is not indexed as source. The new text files can be read on demand; search indexing and Muse's own GitHub connector/cache have not been verified. If a preview is incomplete, use the file's Raw view or connector full-file read. Keep the snapshot label with all findings.

See [Muse start page](../MUSE-START-HERE.md). (That page now points at the v1388 snapshot; update it to v1398 when this export lands.)

## Scope

- **587 scripts included** — every live (non-archived) script in the v1398 place: 586 carried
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
  (Same counts as v1382/v1386/v1387/v1388: no script was added or removed between v1382 and v1398.)
- **145 scripts changed since v1275** (new hashes): the Nov 20–26 Tab work (Stormbreak loading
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
  counts the swift augment v1398).
  441 scripts are byte-identical to v1275 after redaction
  (378 unique + 63 identical copies).
- **What changed since the v1388 export: exactly 32 scripts** (verified entry-for-entry
  against the v1388 zip; all other 555 scripts byte-identical, same per-file SHAs; total
  10,859,538 → 10,873,193 bytes, +13,655):
  - v1389 (batch 161): `ShopView` (+750 bytes: 63,379 → 64,129) — a failed cash purchase
    now jumps the Shop to the Cash Robux packs instead of leaving the player on the
    wrong section.
  - v1390 (batch 162): `RoundPopupSkin` (+1,480: 7,069 → 8,549) — the winner modal now
    shows the missed ×1.5 VIP multiplier; `ShopView` (+2 lines).
  - v1391 (batch 163): `SpectateController` (+1,710: 37,895 → 39,605) — spectate Follow /
    Watch Leader buttons rebuilt in the Shop style (white face, navy text, 4px ink
    outline, navy drop shadow; ON state gold).
  - v1392 (batch 164): `Instance.new("X", parent)` parent-arg → Parent last, 9 files —
    `HotPotatoHUD` (+340), `ItemClient` (+211), `SOPDamagePercentClient` (+156),
    `SOPLuckOrbClient` (+147), `PotionsClient` (+104), `ItemVFXBoost` (+40),
    `Cine2D` (+46), `Neo` (+50), `Necromancer` (+38).
  - v1393 (batch 165): `Vide/context` (−8: 2,090 → 2,082) — deprecated `newproxy()` sentinel
    replaced with a fresh-table sentinel.
  - v1394 (batch 166): `HudSkin` (+2,125: 42,635 → 44,760) — gold "2x" luck orb on the
    roll screen's Odds card pointing at the Shop Global Boost; `ShopView` (comment + 2 lines).
  - v1395 (batch 167): `IndexView` (+3,921: 48,943 → 52,864) — index-milestone claim UI
    restored (claim buttons + claimed state were wired to a dead event).
  - v1396 (batch 169): `KitManager` (+809: 7,188 → 7,997) — new `effAbilityCooldown`
    helper (mastery −2% per 10 levels, cap −10% at level 50, then swift ×0.9);
    `KitAbilityHandler` (−386: 43,281 → 42,895) — the mastery block replaced by the
    helper; 10 blessing servers now call it with their own base cooldowns —
    `KangarooServer` (+116), `FlashServer` (+58), `SwimmerDashServer` (+44),
    `HotPotatoServer` (+119), `PhantomServer` (+58), `WebShooterServer` (+59),
    `BuildermanServer` (+58), `PhoenixServer` (+58), `JudasServer` (+58),
    `BerserkerRageServer` (+51).
  - v1397 (batch 170): `InfinitySingularityConfig` (+185), `InfinitySingularityServer`
    (+327), `TemporalStasisConfig` (+297), `TemporalStasisServer` (+241) — Infinity and
    Chronos now use the same effective-cooldown helper (Infinity 13s → 11.7s, Chronos
    25s → 22.5s at max mastery).
  - v1398 (batch 171): `BlessingsView` (+393: 61,133 → 61,526) — the blessing card's
    cooldown chip now counts the swift augment ×0.9, matching the enforced cooldown.
  Live v1398 differs from v1388 only by batches 161–171.
- Non-script instances (parts, models, GUIs, values) are not in this export; this is source code only.

## Method notes (read before trusting a path)

- The live set was determined from the v1275 SCRIPT-MAP plus name matching against a fresh
  extraction of the v1398 place file, disambiguated by redacted-content hash, then lowest
  instance index (live scripts carry low indices; archived copies carry high ones). 441 of 587
  paths verified by exact hash against v1275.
- **The Animate group is resolved by PRNT parentage, not hash-match (batch 86 fix).** Batch 85
  changed all 17 live Animate files, so archived copies (which still carry the pre-batch-85
  code) hash-match the v1275 rows and would steal them — the first v1386 build attempt did
  exactly that (11 rows got `SOPAvatarFix_Old` `*_pre_rollback` copies, 6 got the wrong
  blessings). The resolver now matches each Animate row to the candidate whose PRNT parent is
  the same blessing (`KitRigs/<blessing>/Animate`, or `R6Template`), using the parentage map
  in `batch173-work/animate-parents.json` (reused unchanged for v1398 — parentage did not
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

(Canonical `the owner` count in the staged sources is 595, matching v1388 — 522 replaced
plus 73 already present. Same totals as the v1388 export, as expected: none of the 32 changed
scripts contains a redaction hit.)

Read-only reference: never paste a placeholder into the game.

## Provenance

Exported 2026-11-29 by Muse (overnight batch 173) from the owner's verified live v1398 backup
(`live-v1398-dec.rbxl`, sha256 `7ff5004668082188283d79ed2a9d7c4558af25fcb144b3fd43821dbfecbd1e72`,
byte-identical to the fresh live download). Public Roblox asset ids (`rbxassetid://...`) are kept as-is.
