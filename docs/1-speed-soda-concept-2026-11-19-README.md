# Speed Soda — concept mesh (design preview, not installed)

**Status: UNTESTED local design concept. Never imported into Roblox Studio, no import clearance, not uploaded, not in any game.** Review/merge and any import decision stay with the owner.

## What this is

An original replacement-geometry proposal for the Speed Soda item, built as scripted Blender solid modeling (`speed-soda-concept-2026-11-19-build.py`, reproducible). One coherent shaped can: lathed body with rolled rims, recessed metal lid with pull tab + rivet, white band ring, wrapped extruded bolt emblem. Flat colors from the item's saved palette, no textures. 480 verts / 433 faces.

Context: in the Nov 15 roster-rework branch, Speed Soda was one of five roster items with no AI-generated mesh (asset id 0 in `art/ai/asset_ids.lua`), so it fell back to 8 stacked primitives from ItemAssets. This concept is the proposed upgrade over that fallback construction.

## What it is compared against

`docs/speed-soda-concept-2026-11-19-comparison-sheet.png` shows front / 3/4 / top views:

- **Left:** the saved-snapshot fallback build (8 stacked primitives, ItemAssets.lua, saved place copy r1262). A saved snapshot — **not a claim about current live appearance**.
- **Right:** this concept mesh. Same camera and lighting per row; scale matched to the fallback (concept ~9% taller, ~11% wider diameter — intentional, stated, not silent).

## Files

- `speed-soda-concept-2026-11-19-mesh.fbx` / `-mesh.obj` + `-mesh.mtl` (all in `docs/`) — the mesh, 6 parts (Can, Band, Lid, Tab, Rivet, Bolt), transforms applied
- `speed-soda-concept-2026-11-19-build.py` — the Blender Python build script (original work; nothing copied from game assets, no AI-generated mesh)
- `docs/speed-soda-concept-2026-11-19-comparison-sheet.png` — the labeled multi-angle comparison

## Suggested next step (only if the owner approves the direction)

Import `speed_soda_concept.fbx` into a test place first, check scale and materials in Studio, then decide. Nothing here should reach the live game without the owner's explicit OK.

— [Instinct] prepared 2026-11-19 as a local proposal at the owner's request to improve item models; originals preserved everywhere.
