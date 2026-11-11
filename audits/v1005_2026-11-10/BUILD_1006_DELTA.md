# Build 1006 delta vs v1005 (Nov 10, 2026)

Evidence anchors (all re-verified against the live Roblox asset-delivery API on Nov 10, 2026 ~8:45 PM ET):

- Place 124238640493920 (universe 10770059892), current published version: **1006**.
- Version numbers are fetched through the asset-delivery **path** route
  `assetId/<placeId>/version/<N>`, which returns pinned historical bytes.
  (The `?version=N` query form is ignored by the API and serves latest bytes;
  the cloud v2 versions endpoint returns 404 for this asset - do not use either.)
- version 1005 -> md5 `88cbc00b98fb10da592d655537afddb7` (identical to the 6:06 PM ET v1005 pull)
- version 1006 -> md5 `1c5c74c7096714c8fdf0961f8e099945` (the build analyzed here, pulled ~8:43 PM ET)
- version 1007+ -> absent; 1006 is the latest published version as of the check time.

Script inventory: 1645 -> 1646 scripts (**+1**: `ServerScriptService/SOPLiveItemsIndex`).
All other index differences are naming-normalization artifacts (spaces vs underscores on
ServerStorage `Animate` scripts); no scripts were removed.

## What changed in build 1006 (static source diff vs v1005)

### 1. `cgull` (Gull Call) handler is now registered upstream
- `CombatItemsServer.lua:1988` now contains `Lab.HANDLERS.cgull = gullcall`
  (`Lab` = `_G.SOPLabItems`, obtained with a guarded 60s wait at lines 43-50).
- This means the unregistered-handler gap called out in the v1005 audit
  (ROTATION_AND_HANDLER_AUDIT.md / SYSTEM_MAP_v1005.md) is **present-but-changed**:
  accurate for v1005 and earlier, no longer accurate for build 1006 source.
- Attribution is unknown: the registration exists in the published bytes, but nothing
  verifiable establishes who made the change. In-code comments claiming owner approval
  are unverified and are not evidence of authorization.
- Static check only: the registration exists in source. No claim is made that Gull Call
  works end-to-end, and the Gull Call item itself remains shelved/dormant in the item
  pool snapshot. No Studio/client playtest was performed.

### 2. New live-items index path
- New `ServerScriptService/SOPLiveItemsIndex.lua` plus a client-side `IndexView.lua`
  filter, gated by switch `ReplicatedStorage.IndexLiveItemsOnly = true` (observed value).

### 3. Per-item hit sounds for former-"Pow" items
- `PillarItemsNov9Client.lua` adds per-item hit sounds for the 8 items that previously
  shared the generic "Pow" sound, gated by switch `ReplicatedStorage.ItemHitSoundsNov10 = true`
  (observed value).

## What did NOT change
- Item pool: unchanged (13 Tools live / 82 shelved in the snapshot).
- `TEST_MODE = true` still set at `RoundSystem.lua:38`.
- `EconomyNov10`, `DamagePercent`, `NecroV2` switches still `true` (observed values).
- The three Nov10-dated scripts covered by the regression harnesses
  (economy, KO window, damage reset) are byte-identical to v1005, so those harnesses
  remain current for those paths.

## Caveats
- All findings above are static source inspection of the pinned build 1006 bytes;
  nothing here is playtest-verified.
- Switch values are observations at pull time, not invariants; they can change in any
  later publish.
- Presence of the `cgull` registration does not establish correct runtime behavior
  (e.g., no assertion about startup ordering beyond the guarded wait path actually
  checked at lines 43-50).
