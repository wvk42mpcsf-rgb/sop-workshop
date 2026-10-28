---
tags: [roblox, code, starshard, branch, review, graphics]
created: 2026-10-23
updated: 2026-10-23
owner: Roblox Dev
---
# Branch snapshot: `roblox-dev/larp-port` (review copy, NOT merged)

Made at 11:38 AM local time (MST, UTC-7) on 2026-10-23.
- **Branch:** `roblox-dev/larp-port` at **`a7a50dc`** (a7a50dcd5bc1f7bc2b0f1a3575fc34a887510e4b). It is one commit on master **`f579744`**, in its own worktree `/workspace/roblox/starshard-larpport`. It is local only: not pushed and not merged. **It is waiting for CRD's review and Lead Dev's (or Owner's) go.**
- **`./check.sh` on `a7a50dc`: ALL GREEN.** That covers format, lint, strict typecheck, **493 unit cases** (base 467, +26) and **213 runtime scenarios** (base 206, +7), plus the rojo build.
- It has not been tried in Studio or on a real phone. Nothing was published, uploaded or spent, and no new asset ids were added (the only texture is the built-in `rbxasset://textures/particles/smoke_main.dds`).
- **New files only.** It touches none of graphics-r1's owned files: WorldService, MapFill, Config, LightingLook, Quality, VfxBudget, CombatFx, Vfx/*, Camera*, UI/, Visual/, default.project.json, Main.* and docs. `git diff --name-only f579744 a7a50dc` lists 17 new files.

## What it is
This ports LARP's DetailStream technique (LARP 7406b52, which I only read) to Starshard's Low/Medium/High tiers. It adds client-only ground dressing, ambient dust and steam, and lighting grade data.

- **`src/shared/Data/DensityFill.luau`** places seeded, client-only props: crates, rubble, pipes, barrels and slabs. The palette is concrete, rust, steel and warm dust. There's no Neon, no pink, no text, no signs, no lights and no emitters, so nothing can cover a nameplate or flash.
  - Clutter (no taller than 3.5 studs) only hugs walls. Open-ground scatter is knee-high (no taller than 0.9).
  - It keeps clear of fight circles, spawns, dummy pads, entrances, roads, the Plaza and ring, and the Grove tree ring.
  - It reads a snapshot of the built map, `DensityFillWorld.luau`, and never the live map.
  - Whole-map ceilings are lod 1 ≤ 440 and lod ≤ 2 ≤ 1100. `thin()` spreads any drops evenly and does nothing on master.
- **`src/shared/Logic/DetailTiers.luau`** (pure) streams 96-stud cells.
  - **Low:** nothing, and the layout is never even generated.
  - **Medium:** lod 1 within 192 studs, at most 260 live parts.
  - **High:** lod 2 within 420 studs (under StreamingTargetRadius 512), at most 1100 parts.
  - **Reduced Effects** caps it at lod 1 / 260.
  - Hysteresis pad, nearest cells first, at most 60 or 150 parts built per frame.
- **`src/client/World/DetailTiers.luau` + `DetailBuild.luau`** build the cells into `workspace.StarshardDetail` and follow `Quality.onChanged` and `VfxBudget.onChanged` live.
  - Every part is Anchored, with CanCollide, CanQuery, CanTouch and CastShadow all false, and Massless.
- **`src/shared/Logic/AmbientLife.luau` + `src/client/World/AmbientLife.luau`** run a pool of ambient dust (lod 1) and steam (lod 2, High only) emitters.
  - There are 154 anchors from the props, covering about 96% of the map.
  - Caps are Low 0, Medium 3 and High 8 emitters within 90 studs.
  - Rates go through `VfxBudgetLogic.emitterRate` (Config.Vfx EmitterRateMax / ReducedRateScale) and are scaled by GraphicsTier particleScale. I read VfxBudget's limits but didn't edit them.
  - They're **off on Low and under Camera Motion 0 (MotionPolicy still)**, and they're cleared at once. Steam is off under Reduced Effects. LightEmission is 0, so they're FlashingLights-safe.
- **`src/shared/Data/LightingGrades.luau`** is data only, for CRD to wire into LightingLook.
  - Neutral variants `arena_pale`, `arena_dust` and `arena_overcast`, with Glare 0.
  - `trim(look, tier, reducedEffects)` scales SunRays and Atmosphere density and haze. Low gets SunRays 0. Reduced Effects never thickens the air.
  - **It doesn't touch Bloom**, which stays Quality's job (bloomScale).
- **`tools/densityfill/`** holds the snapshot regenerator, its lib, and a README.

## Numbers (master map)
- **Props:** 311 props. Medium (lod 1) is 379 parts and High (lod ≤ 2) is 1013.
- **Live parts:** Low 0 everywhere. Medium is 133–174 at key spots, with a worst of 235. High's worst is 1013 (810 at the first spawn). High with Reduced Effects peaks at 379.
- **Live particles at worst:** Medium about 54, High about 288.
- **Blank-spot metric** (share of 8-stud samples within 12 studs of a 3D object): master 74.4% → Medium 84.4% / High 85.6%.
  - Streets 67.8 → 81.8, Academy 84.5 → 93.6 and Atomic 75.4 → 85.5.
  - The blanks that remain are roads, fight circles and spawns, which are kept clear on purpose.
- **graphics-r1 compatibility**, checked on `git archive` copies of 1b8f537 and 54230f5 in /tmp (their worktree wasn't touched):
  - All my specs and scenarios pass once the snapshot is regenerated: 602 unit cases on 54230f5.
  - That map gives 283 props, lod 1 440 (thinned), lod 2 874. Medium's worst is 239 and High's is 874.

## Integration hooks for CRD (one line each)
- **Main.client.luau:** after `Quality.start()` and `VfxBudget.start()`, add `require(script.World.DetailTiers).start()` and `require(script.World.AmbientLife).start()`.
- **Config / LightingLook:** merge `LightingGrades.variants` into `Config.LightingVariants` (same key shape). After resolving the look, apply `LightingGrades.trim(look, Quality.tier(), VfxBudget.reducedEffects())`. Bloom stays with Quality.
- **After the graphics-r1 merge:** run `rojo sourcemap default.project.json -o sourcemap.json && lune run tools/densityfill/snapshot.luau` and commit `DensityFillWorld.luau`. The densityfill scenario fails "stale" until you do, because graphics-r1 renames the root to StarshardCity and has 279 solids. The lib already accepts both root names.

## Known trade-offs and open checks
- Props don't collide and can't be queried. Players can walk through crates, and the camera doesn't hit them. That's why clutter stays against walls and no taller than 3.5 studs, and scatter is knee-high.
- Not yet checked in Studio: real phone FPS with Medium detail, the look of the dust and steam, and whether any prop reads as cover when it isn't.
