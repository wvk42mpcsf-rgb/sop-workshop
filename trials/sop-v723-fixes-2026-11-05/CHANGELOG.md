# CHANGELOG - Instinct trial work, 2026-11-05 (nothing here is published)

## candidate "v723fix" (UNPUBLISHED, built on live v723, PRIVATE place)
- ServerScriptService.ItemHandler only:
  - Hookshot: refused shot (bad anchor / water destination / shooter down) refunds the charge. Misses still spend it.
  - Swap Blaster: swapSafe now requires the whole body to fit at both landing spots (box overlap, was water + headroom raycast).
    No room = swap cancelled and charge refunded.
  - consume() gained a destroy-cancel token (SOPConsumeTok) so refunds beat the 0.25 s used-up destroy.
  - Round guard: projectiles carry ItemHandler.roundGen from launch; a refusal resolving after a round turn-over
    does not re-grant a charge into the next round.
- These are handoff "Do next" items 2 and 3. Item 1 (real Studio test with 2+ clients) is NOT done - it cannot be
  done in this environment. Item 4 (roster revamp continuation) is not in this folder.
  - Roster tranche 1 (from design/; live-path verified first):
    - Lasso: NO CHANGE - the live classo handler already wall-checks at targeting and bounds the pull; the design
      requirement was already satisfied. Documented, deliberately unchanged.
    - Bolas (CombatItemsServer cbola): grace refuse-before-spend (1.5 s SOPBolasRecovUntil after any wrap; no
      charge eaten), and the first new strong knock clears the wrap early via CombatUtil.clearMod (+cbolaFree fx).
      The ItemHandler bolasOn/leash code is a dead path in v723 (no live def routes to it); left byte-identical.
- Tested: luau compile 0 errors (live and both candidates); 45/45 offline stub tests on the exact extracted blocks
  (swap geometry, refund incl. round-gen guard, cbola grace/knock-break).
- Not tested: anything inside Roblox. No runtime proof exists. Do not publish without the standard gate
  (Studio, 2+ clients, all 17 rigs, Closing Pillars on/off, mobile, water/round/reset).

## live verification notes (2026-11-05 ~5:50 PM ET)
- Live place is exactly v723 (724+ do not exist yet; Luau tasks run on versions/723; universe still PRIVATE).
- Live v723 vs PR #3 branch: byte-identical to candidates - ExtraDefs_Combat, ItemDefs, MovementCore,
  CombatItemsServer, AimCore, ItemsV2Server, LabItemsServer, ItemClient, ItemVFXBoost (= the WIP longbow/fireball/gust file).
- Tab merge adaptations (differ from any candidate, expected): ItemHandler, ExtraDefs_Movement, MovementItemsServer,
  MovementItemsClient, LabItemsR4Server, LabItemsR4Client.

## Addendum (same unpublished chunk, 6:35 PM ET)
- StarterPlayerScripts.CombatItemsClient.lua: adds H.cbolaFree (wrap-break cue: ends the bola wrap visual early, "BROKE FREE!" word + star burst + sound - built-in FX only, no new assets). Server side already fired cbolaFree; client now receives it. cbolaBlock needed NO client change: verified live client already has H.cbolaBlock with the exact signature the server calls.
- Compile check (lune): CombatItemsClient live + candidate both 0 errors. Static only - NOT runtime tested.

## Addendum 2 (same unpublished chunk, 6:42 PM ET)
- KickMeSign REWORKED: the sign now amplifies only a STRONG knock (>= 30 strength at the knock reader in ItemHandler), and the first strong knock consumes the sign (mark + attributes cleared, ckickmeEnd fires via the existing stepSigns cleansed-path). Weak taps no longer get 1.5x. Spyglass (shared SOPMarkedUntil/SOPMarkMult attributes, no SOPKickSign) is byte-preserved in behavior - every hit still amplified. New def field strongMin = 30; desc + ui text updated to match. Consume site grounded at the actual reader: ItemHandler knock chain (line ~262), not proposals.
- GullCall REWORKED: the dive target is locked at CALL time (the ring + SQUAWK beat telegraphs the committed spot); the dive no longer re-reads the target's live position after the warn. Strafing during warn + dive dodges. Desc updated.
- ExtraDefs_Combat.lua added to the chunk (strongMin field + the two desc updates; nothing else touched).
- Proofs: lune compile 0 errors on all live + candidate files; static harness now 60/60 (10 new kickme reader cases incl. Spyglass regression + threshold edge, 5 new gull lock cases with mid-warn target strafe). Static only - NOT runtime tested.

## Addendum 3 (same unpublished chunk, 6:46 PM ET)
- KickMeSign overlap refactor: the sign no longer shares Spyglass's SOPMarkedUntil/SOPMarkMult attributes. Dedicated SOPKickUntil/SOPKickMult/SOPKickStrongMin attributes + a separate reader branch in ItemHandler's knock chain; the Spyglass line is restored to exact live text. Simultaneous Spyglass mark + sign on one target now stack independently (weak hit: Spyglass only; strong hit: both amplify, only the sign is consumed) - covered by 5 explicit overlap regression tests. The ItemHandler v148 line is byte-identical to live again.
- Harness now 65/65.
