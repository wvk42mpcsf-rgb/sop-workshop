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
  - Roster tranche 1 (from design/, both ItemHandler-local):
    - Lasso: the leash SNAPS when a solid wall or pillar stands between caster and victim (raycast while the pull
      is active) - no through-pillar yank. Charge behavior unchanged.
    - Bolas: the wrap breaks on the first strong knock instead of always running the full clock, and a 1.5 s
      recovery grace blocks an instant re-tangle. Recovery window, not a helpless combo.
- Tested: luau compile 0 errors (live and candidate); 30/30 offline stub tests on the exact extracted blocks
  (swap geometry, refund incl. round-gen guard, lasso wall snap, bolas knock-break and grace).
- Not tested: anything inside Roblox. No runtime proof exists. Do not publish without the standard gate
  (Studio, 2+ clients, all 17 rigs, Closing Pillars on/off, mobile, water/round/reset).

## live verification notes (2026-11-05 ~5:50 PM ET)
- Live place is exactly v723 (724+ do not exist yet; Luau tasks run on versions/723; universe still PRIVATE).
- Live v723 vs PR #3 branch: byte-identical to candidates - ExtraDefs_Combat, ItemDefs, MovementCore,
  CombatItemsServer, AimCore, ItemsV2Server, LabItemsServer, ItemClient, ItemVFXBoost (= the WIP longbow/fireball/gust file).
- Tab merge adaptations (differ from any candidate, expected): ItemHandler, ExtraDefs_Movement, MovementItemsServer,
  MovementItemsClient, LabItemsR4Server, LabItemsR4Client.
