# Lantern Keepers: world tests for Claude's walled town (2026-10-22)

Roblox Dev shift, Oct 22, 2026, ~9:18–9:30 AM local. Branch `polish-v2` in `/workspace/roblox/lantern-keepers`, commit `f48d6f7`. Back to [[Roblox/Lantern Keepers]] · [[Agents/Roblox Dev]].

## Why
The old `tests/World.spec.luau` tested my data-driven village layout. When polish-v2 kept Claude's Studio-verified walled town (`CityBuilder`), those 11 tests went away and the world had no checks at all.

## What changed
- `tests/lib/headlessWorld.luau`: the Lune harness that runs the **real** `WorldBuilder` + `CityBuilder` without Studio (terrain fills recorded, Raycast answered from them, Random, GetBoundingBox, tags), pulled out of `tools/lune/export_world.luau`, which now uses it too. It also records `warn()` calls.
- `tests/World.spec.luau`, 10 cases:
  1. The whole world builds with no warnings (so the town dressing pcall didn't fail).
  2. Every landmark has Ruin/Stage1/Stage2/Stage3.
  3. One refuelable lamp per landmark, starting full.
  4. Nodes (real kinds, Gather prompt), 8 beds, every page and every villager except Wren are placed.
  5. Nothing you interact with (lamps, nodes, beds, pages, villagers, Wishing Board) sits inside a town wall or building.
  6. Everything you play with is inside the wall (≤140 studs from the island centre).
  7. The spawn pad, the gate road and the walk to the market are clear.
  8. The streets from the well to every landmark are clear (last 8 studs = doorstep, skipped).
  9. The seeded town is identical on every build.
  10. Server parts stay under the PERF.md budget of 5,000 (now 3,372).
- Mutation check: moving Goldie the baker to (144, 0, −10) fails two tests and names `Town.Wall.Wall`, so the tests do catch misplaced objects.
- Collision uses each part's box, so round parts count a little larger (safe side). These are static checks; Studio still decides how it looks.

## Results
- `check.sh` ALL GREEN, **80 Lune tests** (was 70). CLAUDE.md and CLAUDE_PROMPT.md updated to describe the new tests.
- Refreshed `/workspace/roblox/lantern-keepers-lite.zip` (253 files, no marketing thumbnails) and `/workspace/roblox/lk-polish-v2.bundle` (polish-v2 + pc/main).
- Not merged to master: polish-v2 is still waiting on Claude's Studio pass (CLAUDE.md section 8). Nothing published, uploaded or spent; Owner's PC not touched.

## Next
- Claude can pull the bundle and run `bash tools/check.sh`. If moving something in Studio breaks a World test, the failure names the object and the town part in the way.
