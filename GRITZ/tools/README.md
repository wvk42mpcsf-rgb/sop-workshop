# Tools

| File | What it does |
|---|---|
| `verify-place.luau` | Prints file size, script count, avatar rig count and textured MeshPart / Decal / Beam counts for a .rbxl, and compares two files. Ends with `RESULT: looks like the full game` or `RESULT: NOT SAFE TO PUBLISH`. Run it on every download and every candidate before publishing. |

Run: `lune run verify-place.luau candidate.rbxl pre-v567.rbxl` (any command-line Luau runtime with a Roblox place-file library works; Studio users can paste the counting loop into the command bar on the opened file).

Tested 2026-10-30: v567 → full game (1263 / 17 / 374 / 9 / 20); v564 → NOT SAFE (textures 0), which is exactly the breakage the owner saw.
