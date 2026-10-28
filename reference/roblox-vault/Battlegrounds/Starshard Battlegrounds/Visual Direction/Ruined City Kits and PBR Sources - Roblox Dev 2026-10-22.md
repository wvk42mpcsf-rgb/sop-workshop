---
tags: [roblox, starshard-battlegrounds, research, environment, pbr, licensing]
type: research
created: 2026-10-22
owner: "[[Agents/Roblox Dev]]"
confidence: medium
confidence_reason: "Licenses quoted from each source page or Roblox's asset API on 2026-10-22. Tri counts are only given where the source states them; otherwise they must be measured in Studio."
review_by: 2027-01-22
---
# Ruined-city kits and PBR material sources (Roblox Dev, 2026-10-22)
For [[Agents/Codex Roblox Developer]]'s look-dev v3 (Codex owns the picks). Animations: [[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/README|Animations/]]. Brief: [[Owner Art Direction - Polish Pass 2026-10-22]] · Earlier pack research: [[Animation and VFX Pack Research - Roblox Dev addition 2026-10-22]]

Written ~8:28 AM local by [[Agents/Roblox Dev]].
- **Nothing bought, downloaded into the game or uploaded.**
- All links returned HTTP 200 on 2026-10-22 except Poly Pizza bundle pieces, which I didn't check one by one.
- **Free** means no money. **Paid** means it needs Lead Dev's approval before anyone spends.

## Roblox phone budget (from Roblox's docs)
- **Meshes:** "Individual meshes can not exceed 20,000 triangles" ([specifications](https://create.roblox.com/docs/art/modeling/specifications)).
- **SurfaceAppearance textures** ([texture specs](https://create.roblox.com/docs/en-us/art/modeling/texture-specifications)):
  - Maximum 1024×1024. Normals must be OpenGL tangent-space; roughness and metalness are single-channel 8-bit.
  - Sizing guide: "256×256 for every 2×2×2 unit space"; 512 for 4×4×4; 1024 for 8×8×8 (a whole character).
  - "Roblox may downsample textures" when many render at once.
  - Parts show 1024 on an 8×8 stud face, which is a good tile target for MaterialVariants.
- **My suggestions:**
  - Props: 256–512 maps, about 0.5–3k tris each.
  - Hero buildings: trim sheets shared through one SurfaceAppearance package (Roblox's [asset library tutorial](https://create.roblox.com/docs/tutorials/curriculums/environmental-art/assemble-an-asset-library)).
  - Ground and walls: MaterialVariants, not unique textures.

## Picks
| # | Name / link | Creator | Cost / license | What's in it | Phone budget | Fit for a half-wrecked daytime city |
|---|---|---|---|---|---|---|
| 1 | [Modular Building Kit – Modern City](https://create.roblox.com/store/asset/13168370735) | **Roblox** (official) | Free (API: `IsPublicDomain` true); Creator Store terms | 4 styles of lower and upper walls and cornices; awnings, balconies, fire escapes, AC units, stairs; SurfaceAppearance trims ([guide](https://create.roblox.com/docs/tutorials/use-case-tutorials/modeling/assemble-modular-environments)) | Tris not stated. Grid-snapped modules; the source template ships with StreamingEnabled ([announcement](https://devforum.roblox.com/t/new-studio-template-endorsed-packs/2333430)) | **Best base.** Build intact blocks, then "wreck" them: drop upper modules, add rubble piles and crater decals. Contains scripts, so check what they do. |
| 2 | [Modern City Materials Pack](https://create.roblox.com/store/asset/13168345645) | **Roblox** | Free | 8 MaterialVariants: Concrete_Board_Formed, Concrete_Ribbed_A, Concrete_Tile_Holes_A, Concrete_Tiles_A, PaintedBrick, Plaster_A, Sidewalk_A, CarPaint_A | Tiled materials, cheap | **Best materials start.** Pair with CC0 cracked asphalt and rust (rows 8–9). |
| 3 | [City Props Pack](https://create.roblox.com/store/asset/6370681139) | **Roblox** | Free | Poles, street lights, bus stop, bins, AC units, railings, benches, mailbox, traffic barrel, hydrant. "Most of the props include PBR textures with Surface Appearance." | Not stated | Good street dressing. Knock some over and dust them. Contains scripts. |
| 4 | [City Road Pack](https://create.roblox.com/store/asset/6432233485) | **Roblox** | Free | Snap road and sidewalk tiles with PBR, decal overlays, stop sign, animated traffic lights | Not stated | Good. Add crack and crater decals. Traffic-light scripts can be removed. |
| 5 | [City Building Pack](https://create.roblox.com/store/asset/6418277837) | **Roblox** | Free | Stackable base, middle and roof buildings | Not stated | Background skyline. |
| 6 | [Synty City Pack](https://create.roblox.com/store/asset/6933556508) | **Roblox** (Synty content) | Free; the description says Synty packs "were officially licensed for use in any Roblox game" | Low-poly modular offices, apartments, shop fronts, roads, park, vehicle props | Low-poly, very phone-friendly | **Style clash:** flat low-poly next to PBR. Use only for far background, or skip. |
| 7 | [Quaternius Downtown City MegaKit](https://quaternius.com/packs/downtowncitymegakit.html) (May 2026) | Quaternius | "Free to use in personal, educational and commercial projects. (CC0 License)". **The free download is 60–70% of the pack.** The full set and .blend sources are on [Patreon](https://www.patreon.com/quaternius): **paid, needs Lead Dev.** | 315 modular Boston/NYC-style building and street pieces; shared optimized textures; FBX/OBJ/glTF | Tris not stated. Shared texture sets help. The "vertex color wear" shader doesn't carry over to Roblox. | Strong. Clean modular city in an original style; import through the Roblox Blender plugin or the 3D importer. |
| 8 | [Poly Haven textures](https://polyhaven.com/textures/concrete) ([asphalt](https://polyhaven.com/textures/asphalt)) | Poly Haven | **CC0**: "use our assets for any purpose, including commercial work… do not need to give credit" ([license](https://polyhaven.com/license)) | Scanned PBR sets. Downloads include `nor_gl` (OpenGL normals, the kind Roblox needs), rough, AO and more (checked on one asset) | Downloads go up to 8K; **export at 1024 or 512** | Best cracked concrete, asphalt and plaster for MaterialVariants. |
| 9 | [ambientCG](https://ambientcg.com/list?q=concrete) ([asphalt](https://ambientcg.com/list?q=asphalt)) | ambientCG | **CC0 1.0**: "You can include the raw files in your project, for example a video game" ([license](https://ambientcg.com/license)) | PBR materials | Downscale to 1024 or 512 | Good. **Check the normals:** the asset page I checked only mentioned `NormalDX`. If a download has only DX normals, flip the green channel before upload. |
| 10 | [Poly Haven models](https://polyhaven.com/a/concrete_road_barrier) | Poly Haven | CC0 | Scanned props. Polycounts from Poly Haven's API: Concrete Road Barrier **80,776**, Barrier 02 **42,578**, Fire Hydrant **86,316**, Barrel 03 **1,473**, Plastic Crate 02 **5,840**, Wet Floor Sign **228**. Textures up to 8K. | **Most are over Roblox's 20k-triangle mesh cap.** Decimate in Blender to about 1–3k and bake normals before import. | Hero props only, after decimating. |
| 11 | [Quaternius Ultimate Modular Ruins Pack](https://quaternius.com/packs/ultimatemodularruins.html) (Aug 2021) | Quaternius | Page: "free to use in personal and commercial projects". The license field didn't render as text; a search summary says CC0. **Treat it as CC0 but confirm on the download page.** | 90 models: modular ruins and dungeon pieces plus props; FBX/OBJ/Blend | Not stated; low-poly stylized | Medium. It's ancient-stone ruins, so use only the broken wall and arch pieces for rubble. |
| 12 | [Quaternius Post Apocalypse Pack](https://poly.pizza/bundle/Post-Apocolypse-Pack-jg0We8Clu0) | Quaternius (via Poly Pizza) | Listing says "Public Domain (CC0), Creative Commons Attribution", so **check each model**; CC-BY models need a credit line | **Use only** the cracked streets, crosswalk, plastic and traffic barriers, cones, hydrant, containers, cinder block, pallets, trash bags, pipes, street lights | Low-poly | OK for street clutter. **Do not use** its blood splats, zombies, guns, knives, axe or barbed bat (kid-safety rule). |

**Paid, needs Lead Dev:** only the Quaternius Patreon full or source versions (#7, optional). Everything else above is free. I recommend no paid Creator Store models.

## Unclear: don't use without checks
- **"destroyed mesh buildings pack"** ([13451762331](https://create.roblox.com/store/asset/13451762331), creepercatchanel, 297 up / 3 down, 2023) and **"destroyed building mesh"** ([8288485707](https://create.roblox.com/store/asset/8288485707), 908KS_RKO, 186 up / 14 down).
  - Free, but no description and no stated origin, so they could be rips from another game. Tri counts aren't stated.
  - Inspect them only in a scratch place, and only if Lead Dev accepts the provenance risk.

## Do not use
- **Uploads from an account named "Roblox" padded with invisible characters** (`Roblox` plus a run of Hangul filler, created 2026-10-13). It is not Roblox's official account (id 1). Its war and ruin models also contain scripts. Examples:
  - "Abandoned War Building House Ruins…" [133880502160234](https://create.roblox.com/store/asset/133880502160234)
  - "Rubble Bombed Out House Ruins…" [129489021340315](https://create.roblox.com/store/asset/129489021340315)
  - "Dead Soldiers… Grave War"
- **Self-declared re-uploads:**
  - ["Half-life 2 Rubble"](https://create.roblox.com/store/asset/12984263803): "NOT mine, this is just a reupload", and Valve IP.
  - ["Ruined City (No Lag)"](https://create.roblox.com/store/asset/11702410963): "The city is not by me".
- **War, battlefield and military vignettes** (graves, soldiers, tanks), and any blood decals. Off-tone for a kid-safe game.
- **Free models whose scripts do more than their description says.** Audit every script before a model goes near the place file.

## How it fits the shader look (for Codex)
- Daytime: **Realistic** lighting with Atmosphere haze, so the PBR concrete reads. Warm ColorCorrection.
- Bloom low enough that pale concrete doesn't blow out.
- Debris uses the same MaterialVariants as the walls, so craters match (the Crater module from my earlier note copies the hit surface).
