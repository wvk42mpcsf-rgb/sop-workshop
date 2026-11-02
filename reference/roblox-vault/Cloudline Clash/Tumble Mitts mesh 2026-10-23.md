# Tumble Mitts mesh (Cloudline Clash school 7), Oct 23, 2026

Made by Roblox Dev, 10:05 AM local.

- The real `tumble_mitt` mesh is built in the box 3d-assets pipeline (`/workspace/roblox/3d-assets`, merged `0057358`). It's a soft padded acrobat spotting mitt with no claws or spikes: a padded cuff with a gold band, a palm pillow, a rounded mitten top and thumb, three blush Grip dots on the palm (`GripPad`) and a glow button on the back (`CoreGlow`).
- It uses a new `tumble` palette (rose coral `#C8466E`, blush `#FFB3C7`, gold trim, dark plum strap). 2442 tris at LOD0, LODs at 1220 and 610, 1.31 x 1.47 x 1.07 studs (the stand-in was 1.3 x 1.1 x 1.5). VALIDATION PASS 23/23.
- Review passes: the first build read as a boxy block, so the finger part became a rounded dome. The seam piping jutted out past the rounded palm, so it was shrunk to sit inside.
- Cloudline Clash: manifest synced, `AssetIds` slot added, `Registry.PENDING` emptied, Game.spec now expects 23 assets. 407 tests, ALL GREEN. Merged `1dd0f15`.
- Lite zip refreshed at `/workspace/roblox/cloudline-clash-lite.zip`. It now has `assets3d/tumble_mitt/` (FBX + LODs + PBR textures) for Studio import.
- Still to do in Studio: import per `docs/ASSETS.md` and check both hands and the kit preview for clipping. Later idea: light one palm dot per Grip level.
- Nothing published, uploaded or spent.

![[tumble_mitt_turntable.png]]
