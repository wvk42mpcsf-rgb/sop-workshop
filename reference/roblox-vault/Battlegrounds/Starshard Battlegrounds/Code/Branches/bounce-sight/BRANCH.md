---
tags: [roblox, code, starshard, branch, combat, projectiles, hit-confirm]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/bounce-sight
base: master 5c8a078
head: 151e572
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/bounce-sight` (NOT merged, flag OFF)
Made 1:32 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev (overnight slice 18, hit-confirm consistency on skills).

## The gap
Melee boxes and sweeps rewind by the attacker's ping and need line of sight (`Hitboxes.box` / `Hitboxes.sweep`). Projectiles are simulated on the server and stop at walls (per-step map cast), so that's consistent too. The odd one out is the **bounce retarget**: `Hitboxes.nearest(projectile.position, 40, ...)` picks the nearest fighter in 40 studs **through walls**. The projectile then flies into the wall and the bounce is lost, even when a visible target is in range.

Repro on master (box, real server): Shield's RicochetBuckler hits A. B is 8 studs to the side behind a wall; C is 15 studs to the other side in the open. Result: A 1, B 0, **C 0**. Controls: no wall gives A 1, B 1, C 1; B moved out of range gives A 1, C 1. Same for Hexcharge.BounceBurst.

Affected moves: `Shield.RicochetBuckler`, `Hexcharge.BounceBurst`, `Hexcharge.SurgeBounce` (all share the Projectiles retarget).

## The change (flag OFF)
- New `src/shared/Logic/BounceSight.luau`: `Settings{Enabled=false}`, `active()`, `check(lineOfSight)` returns the function only when ON (anything but a literal `true` stays master).
- `Hitboxes.nearest` +optional `visible` param (nil = master); a candidate counts only if `visible(from, position)` passes. The ray runs only for a candidate already nearer than the current best.
- `Projectiles` +2/-1: passes `BounceSight.check(Hitboxes.lineOfSight)`.
- ON: a bounce skips anyone behind a wall (same map-only ray melee uses). Server-only; it only narrows who a bounce can go to and never adds reach. No client, VFX, Low graphics or Reduced Motion impact.

## Tests
- `tests/BounceSight.spec.luau` (4): ships OFF; ON hands over the exact function; bad settings stay master; the list of shipped bouncing moves is pinned (a new bouncer fails it).
- `tests/runtime/bouncesight.scenario.luau` (12, Shield + Hexcharge): OFF (master) pins the wasted bounce (1/0/0); ON hits C (1/0/1); no wall chains A→B→C OFF and ON; ON with only a walled target hits no one; ON with nothing in range retargets no one.
- check.sh ALL GREEN (716 units). Mutations 6/6 killed (always ON, never hands check, ignore visible, inverted, Projectiles drops it, wrong ray endpoint).
- Scratch `scratch/rd-on-v44` 9064c91, then fd9183f with the sweep-hygiene commits: ALL GREEN 910/538.

## For CRD
Flip `BounceSight.Settings.Enabled` in a Studio test place; QA card 16 in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/QA - Roblox Dev flags]].
