---
tags: [roblox, code, starshard, branch, review, map]
created: 2026-10-23
updated: 2026-10-23
owner: Roblox Dev
---
# Branch snapshot: `roblox-dev/map-fill` (review copy, NOT merged)

Made at about 1:20 AM local time (MST, UTC-7) on 2026-10-23.
- **Branch:** `roblox-dev/map-fill` at **`c522e01`**, one commit on master **`28dd3dc`**. Local only: not pushed, not merged. **Awaiting Lead Dev's (or Owner's) go.** Codex Roblox Developer owns master and does the merge.
- `./check.sh` on `c522e01`: **ALL GREEN**. That covers format, lint, strict typecheck, **270 unit cases** (base 258, +12) and **153 runtime scenarios** (base 148, +5), plus the rojo build.
- Not tried in Studio or on a phone. Nothing published, uploaded or spent. No place file was made; the `.rbxlx` is the usual gitignored check.sh output.
- Files: `map-fill.diff` is `git diff 28dd3dc..c522e01` without the PNG. `map-fill-topdown.png` shows before and after.

Why: [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Map Size Comparison 2026-10-22]] answered Lead Dev's map-size question. Keep Neon Nexus at 640 × 640, and fill the city with cover, rooftops and wreckage instead of making it bigger. Ideas came from [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Map Polish Ideas - Wrecked City Arena 2026-10-22]].

![[map-fill-topdown.png]]

## What changed
- **`src/shared/Data/MapFill.luau` (new):** a data-driven, seeded fill layout (`SEED = 20261023`, LCG), built from reusable prefabs. Each prefab carries a `kitHook` name for the free-kit mesh swap. Placement rules are checked as each piece goes in. The build runs in three passes:
  1. Hand-placed district pieces: landmarks, rooftops and cover.
  2. Edge facades and container stacks.
  3. Street clusters on a 50-stud grid with ±8 jitter, 2–3 items each.
- **`src/shared/Data/Map.luau`:**
  - Adds `Map.fightCircles`: one per district, radius 31, so 62 studs across.
  - Adds `Map.fillRules`, the clearances.
  - The Plaza's circle is at (56, 41), past the benches and entrance posts. It spills onto the ring street, which stays open anyway.
- **`src/server/Services/WorldService.luau`:**
  - Builds the fill under `NeonNexus/Fill/<group>/`: one Model per placement, `ModelStreamingMode = Atomic`, with `Prefab` and `KitHook` attributes.
  - The Plaza star is now a **Glass Starshard crystal with its PointLight**, no Neon. `KitHook = Starshard/CrystalMesh`.
  - The Atomic cooling tower gets one low-rate steam emitter (Rate 3).
- **Landmarks, one per district:**
  - Plaza: the crystal.
  - Skyline: a leaning tower, 120 tall, tilted 9°.
  - Atomic: a substation with a cooling tower, plus a smaller second tower that counts as cover.
  - Academy: a stopped-clock crown on the existing tower.
  - Grove: a big tree.
- **Rooftops:** two in Skyline (24 and 28 tall) and one in Academy (24). Each has 2-stud lips and a rubble ramp at about 29°, so the climbable tops are 26–30 studs.
- **Edges:** collapsed facades (40 and 32 wide, notched) and container stacks along all four ±320 edges.
- **Street wreckage:** cars (kid-safe tints), barriers, slabs, rubble, containers and buses. No gore, traps, pits or knockback hazards.

## Numbers
Cover = floor where a collidable part is at chest height (y = 3.25), sampled on a 1-stud grid with `tools/mapfill/coverage.py`.

| Region | Before (`28dd3dc`) | After (`c522e01`) |
|---|---|---|
| Plaza | 6.2% | 9.9% |
| Skyline | 15.3% | 19.4% |
| Atomic | 11.4% | 17.2% |
| Academy | 8.9% | 13.4% |
| Grove | 2.4% | 5.3% (kept open on purpose: practice area) |
| Streets | 0.0% | 11.6% |
| **Whole map** | **4.2%** | **12.6%** |

- **Parts:** 461 → 1044, so **+583**. That's 210 placements, 63 street clusters and 368 collidable fill parts; the rest is decor.
- **Clearances:**
  - Every fight circle has 0 collidable cells at chest height. That includes the existing map geometry.
  - The fill keeps 14 studs from spawns and the first spawn, 30 from training dummies and 13 from the spoke roads, and stays out of the 77–97 ring.
  - 0 fill parts overlap existing collidables.
- **Flags:**
  - Everything is anchored. CanTouch is off on every fill part.
  - Decor has CanCollide and CanQuery off.
  - Small parts have CastShadow off.
  - Collidables use the SmoothPlastic feel (`PhysicalProperties 0.7/0.2/0.5`).

## Tests
- `tests/MapFill.spec.luau` (12 cases):
  - determinism, and a different seed changes the layout
  - budget ≤ 650 parts
  - bounds
  - fight circles at least 60 across and clear
  - spawns and dummies clear
  - roads and ring clear
  - no dropped hand-placed pieces
  - one landmark per district
  - rooftops 20–30 with a ramp
  - cluster spacing 40–60
  - all four edges lined
  - kit hooks, no Neon and no near-black paints
- `tests/runtime/mapfill.scenario.luau` (5 cases), run on the real built map:
  - cover per region within its band
  - fight circles empty at chest height, and the fill keeps spawns clear
  - Fill flags
  - atomic, kit-hooked Models, plus steam
  - the crystal is Glass with a PointLight
- Dev tools (not in check.sh) are in `tools/mapfill/`; the README there has the commands.

## Studio checks still open
1. **Rooftop knockback:** launch someone off a 26–30 stud roof edge and onto rubble ramps. Check landing damage and feel, and that nobody gets stuck between the lip and the ramp.
2. **Camera clipping:** check close to the facades, the leaning tower, the cooling tower and inside street clusters. Rooftops are on the follow-camera path.
3. **Phone FPS:** run with all 1044 parts and StreamingEnabled. Decide whether the steam emitter stays on the Low graphics tier.
4. **Wedge orientation:** rubble ramps should rise toward the roof.
5. **Talonix wall-run:** test along the facades and the container stacks. Also check that rush and sweep moves don't snag on the street clusters.
6. **Kit swap:** when meshes replace the parts under a `KitHook` Model, keep the collidable footprint and rerun check.sh.
7. **Existing geometry, not from the fill:** Atomic's entrance post at (88.8, 3.8) stands about 4 studs from the (95, 0) spawn.

## Decisions
- I kept Grove low on purpose (5.3%). It's the new-player practice area with the dummies.
- The Plaza's fight circle couldn't fit fully inside the plaza, because the spire, benches and entrance posts take the room. It sits on the south-east diagonal instead.
