---
tags: [roblox, starshard-battlegrounds, graphics, vfx, textures, licensing, research]
type: playbook
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: ready-for-Lead Dev
request: R329
confidence: medium
confidence_reason: "Licenses, file lists and Roblox limits were read from the official pages today (Kenney, ambientCG, Poly Haven, Roblox Creator Docs). Sprite looks are picked from file names and categories, not opened, so each sprite needs a quick look after unzipping."
review_by: 2027-01-23
sources:
  - https://kenney.nl/assets/particle-pack
  - https://github.com/Calinou/kenney-particle-pack/tree/master/addons/kenney_particle_pack
  - https://kenney.nl/assets/smoke-particles
  - https://opengameart.org/content/smoke-particle-assets
  - https://docs.ambientcg.com/license/
  - https://polyhaven.com/license
  - https://create.roblox.com/docs/cloud/guides/usage-assets
  - https://create.roblox.com/docs/effects/particle-emitters
  - https://create.roblox.com/docs/parts/materials
  - https://create.roblox.com/docs/art/modeling/texture-specifications
  - https://create.roblox.com/docs/art/modeling/surface-appearance
  - https://create.roblox.com/docs/projects/assets
---
# Claude: Graphics R2 free asset shortlist (2026-10-23)
R329 from Cozmo, 2:00 PM local. Written ~2:05–2:10 PM local by Lead Dev's Claude. **Research only: nothing was downloaded, uploaded, bought or edited in code.**

Scope: Owner's 9:23 AM approval, a first free upload batch on Lead Dev's Roblox account of about **15 VFX sprites, 5 texture sets and 6 hero portraits, CC0 or own-made only** ([[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]]). Inputs:
- [[Roblox/Research/Starshard Graphics Upgrade Research 2026-10-23]] (V1, V2, U1 and the unfilled `SS_*` MaterialVariants)
- my costume pass [[Roblox/Research/Claude - Doomsday Costume Pass 2026-10-23]] (R320)
- Part 2 "impact frames" of [[Prompts/Roblox/Starshard Battlegrounds Movement Feel Prompt 2026-10-23]]
- [[Roblox/Research/Roblox Dev - Starshard Graphics + Feel Tips 2026-10-23]] (the layer recipe)

## TL;DR
- **VFX (15 images):** 13 single sprites from **Kenney Particle Pack** (CC0, 80 sprites at 512×512) plus **2 flipbook sheets** that we assemble ourselves from **Kenney Smoke Particles** (CC0, 77 sprites). Together they cover the hit spark, heavy spark, hit-stop flash, shockwave ring, dust, debris, crater cracks, M1 smear, speed lines, stun stars and the Surge finisher burst. Every row in the impact-frame list now has a texture.
- **Textures (5 sets, 16 images):** they fill the five MaterialVariants that **already exist but have no maps**: `SS_WornConcrete`, `SS_CrackedAsphalt`, `SS_PlazaSlate`, `SS_Rust` and `SS_DustyGlass`. All are CC0 from Poly Haven or ambientCG, downloaded at **1K** (Roblox's texture-map maximum is 1024×1024), using **OpenGL normals** only.
- **Portraits (6 images):** **own-made Studio renders** of our own parts-built heroes on the picker stage. No AI image tools and no likeness of anyone. Spec sheets are in §3. **No name text is baked in**, so Star Soldier and Storm King can be renamed without redoing them.
- **Total: ~37 image uploads.** Each texture map is its own upload. All are PNG or JPG, well under the 20 MB and 8000×8000 Open Cloud limits.
- 🟡 **Three things to know before uploading:**
  1. Decal and Image assets **can't be updated** after upload, so a fix means a new upload and a new id. Check each file before it goes up.
  2. Moderation usually takes **a few hours**. An image still in the queue shows blank, so upload a day before a playtest.
  3. Low-memory phones may **switch flipbooks off on their own**, so the code must keep a plain-sprite fallback.
- **The all-parts HeroLook rule holds.** Sprites go on ParticleEmitters, Beams and Trails, the maps go on MaterialVariants (which Roblox says work on Parts), and portraits go in ImageLabels. No meshes.

## 0. How to upload (for Lead Dev)
- **Easiest route: Studio → Asset Manager → Bulk Import**, signed in as Lead Dev. It needs no API key. The Playbook v2.3 Open Cloud route works too, but it needs a key with the Assets scope only, kept in an env var and never in the vault ([[Prompts/Roblox/Roblox AI Coding Playbook v2]]).
- **Keep the images private** (the default). Don't put them on the Creator Store; that would be publishing.
- **Use the Image id, not the Decal id**, in `ParticleEmitter.Texture`, `Beam.Texture`, `MaterialVariant.*Map` and `ImageLabel.Image`. Asset Manager can copy either.
- **Log every upload** in a new `Roblox/Battlegrounds/Starshard Battlegrounds/Assets/Upload Log.md`, one line per file: date, file name, source URL, license, asset id and moderation state. That's the Playbook v2.3 rule, and it gives CRD the ids.
- **Keep the source files out of the vault** (binaries, rule 11). The source URL plus file name is enough to fetch them again.

### Roblox limits (checked today)
| Limit | Value | Source |
|---|---|---|
| Formats for Decal and Image | .png, .jpeg, .bmp, .tga | Open Cloud asset usage guide |
| Pixel size | "Must be smaller than 8000x8000 pixels" | same |
| File size | "up to 20 MB" per call | same |
| Updating | Decal and Image are "Not available for updating" | same |
| Texture maps | up to 1024×1024; square works best | texture specifications, materials page |
| Normal maps | **OpenGL**, tangent space only (flip G if lighting looks inside-out) | PBR textures page |
| Flipbooks | Grid2x2, Grid4x4, Grid8x8 or Custom; ≤30 fps; leave spacing between frames; low-memory clients may switch them off | particle emitters page |
| Moderation | human and automated; "generally happens within a few hours"; blank until approved | assets page |
| Privacy | private by default | assets page |
- **Community Standards screen for every image:** no text, logos, real people, other games' art, blood or gore. Our sprites are abstract shapes and our portraits are our own heroes, so all of them pass. The note's IP rules from [[Roblox/Research/Claude - Doomsday Costume Pass 2026-10-23]] §0 apply to the portraits.
- **Size to upload:** sprites at **256 px** (minor ones) or **512 px** (main ones), and flipbook sheets at **1024 px**. Smaller files load faster on phones and cost less memory (particle emitters page: "Reusing textures costs less memory than using unique textures").

## 1. VFX sprites (15)
**Sources and licenses:**
- **Kenney Particle Pack.** <https://kenney.nl/assets/particle-pack>. The page states the license as "Creative Commons CC0". The pack ships with "Copyright © 2020 Kenney … Licensed under CC0 1.0 Universal, see LICENSE.txt" (Godot mirror). It has 80 files at a 512×512 tile size, as separate PNGs. File names come from the mirror: <https://github.com/Calinou/kenney-particle-pack/tree/master/addons/kenney_particle_pack>.
- **Kenney Smoke Particles.** <https://kenney.nl/assets/smoke-particles> ("Creative Commons CC0") and <https://opengameart.org/content/smoke-particle-assets> (CC0, "Credit 'Kenney.nl' … this is not mandatory"). It has 77 PNG sprites in 5 styles: black smoke, explosion, fart, flash and white puff. The resolution isn't stated, so check it after unzipping.
- Credit isn't required, but a "Particles: Kenney.nl (CC0)" line in the Settings credits costs nothing.

All sprites are greyscale shapes. Tint them per hero with `ParticleEmitter.Color` from `HeroLook`, the same palettes as R320. That way one texture serves all 15 heroes instead of 15 coloured copies.

| # | File (pack) | Upload size | For | Where it goes (Movement Feel Part 2 row) |
|---|---|---|---|---|
| 1 | `spark_01.png` (Particle) | 512 | **Hit spark**, Light hits, every hero | HitVfx spark burst; the "35% white core" layer |
| 2 | `spark_05.png` (Particle) | 512 | **Heavy and Ender spark** (a bigger star) | HitVfx per-weight count; Reduced Motion ×0.5 scale |
| 3 | `flare_01.png` (Particle) | 512 | **Hit-stop flash core** at the contact point; Surge-ready glint | Impact frame (world part, **not** the full-screen flash) |
| 4 | `circle_0X.png` (Particle; pick the thinnest **ring** of `circle_01–05` on review) | 512 | **Shockwave ring** on heavies, landings and downslams | HitVfx ring; Low tier keeps it so hits still read |
| 5 | `light_01.png` (Particle) | 256 | Soft glow for the **anticipation gather** (wind-up) | Layer recipe "spark gather" |
| 6 | `smoke_01.png` (Particle) | 512 | **Dust puff**: landings, Light destructible hits, dash start | Debris/dust burst; Destructibles spec (Light = puff only) |
| 7 | `smoke_07.png` (Particle) | 512 | **Heavy dust cloud**: downslams, Rubblefist, Surge landings | Dust burst, Heavy |
| 8 | `dirt_01.png` (Particle) | 256 | **Debris chips** on downslams and Heavy destructible hits | Off on Low (no debris) |
| 9 | `scratch_01.png` (Particle) | 512 | **Ground cracks / crater** decal on downslams, tinted grey; cleaned up after a few seconds | "Crater or ground cracks on downslams"; off on Low |
| 10 | `slash_02.png` (Particle) | 512 | **M1 smear arc** (Beam texture), tinted per hero | Layer recipe "smear trail" |
| 11 | `trace_01.png` (Particle) | 256 | **Speed lines** on dashes and launches (Beam/Trail texture) | Off under Reduced Motion / Camera Motion 0 |
| 12 | `star_06.png` (Particle; any of `star_01–09`) | 256 | **Stun stars** (kid-safe) and Skipstep's blink confetti (R320 §2.15) | Victim stun read |
| 13 | `magic_02.png` (Particle) | 512 | **Shard aura and Surge glow**: Rift Doors ovals, Null Drone core sparkle and reassemble (R320 §4b) | Surge and hero signature cues |
| 14 | **Flipbook A, "Impact burst"** (own-made sheet from Smoke Particles' *flash* frames) | 1024, Grid4x4 | **Ender and guard-break impact**, one-shot | `FlipbookMode = OneShot`, ~24 fps; **fallback to #3 + #4** if flipbooks are off |
| 15 | **Flipbook B, "Shard blast"** (own-made sheet from Smoke Particles' *explosion* frames, greyscale and tinted) | 1024, Grid4x4 | **Surge finisher** burst, Elite Null Drone Shard Blast, Steel Genius vent at 100 Heat | OneShot; **fallback to #7 + #4** |

**How to make the two flipbook sheets** (own-made from CC0, so still allowed):
- Take 16 frames in order from one Smoke Particles style. Scale each to 240 px, centred in a 256 px cell, so there's an 8 px gap for mip filtering.
- Lay them out 4×4 in a 1024×1024 transparent PNG. Any image editor works; a tiny Pillow script could do it on the PC.
- Grid4x4 is the right choice here: 16 frames at 24 fps is ~0.67 s, about as long as a finisher pop. Grid8x8 would need 256 px → 128 px cells, too soft at phone distance.
- If the style has fewer than 16 frames, repeat the last frame (it fades out).

**Alternates** if a pick looks wrong after unzipping: `flame_02` (Cinderstreak ember trail, Steel Genius Heat steam), `twirl_01` (Jadewind's cyclone spirals), `muzzle_02` (Steel Genius palm blast), `scorch_01` (Cinderstreak burn mark). They're all in the same CC0 pack, so swapping one costs no extra licence check.

**Kid-safe check:** sparks, dust, stars, rings and light only. No blood, no gore, nothing occult. `symbol_01–02` and `window_01–04` aren't used.

**Rules for the code (for CRD, no ids yet):**
- Low tier: half the particle counts, no #8, #9 or flipbooks, and #1, #2 and #4 stay.
- Flashing Lights off (the default) means no full-screen flash. #3 is a small world sprite at the contact point, not a screen flash, so it's fine, but keep it ≤0.1 s and ≤2 per second.
- Reuse textures across heroes and tint them, rather than uploading coloured copies.

## 2. Texture sets (5): fill the existing `SS_*` MaterialVariants
Roblox: "You can apply custom materials per-part or globally to both parts and terrain" (materials page). So this keeps the all-parts rule. Download **1K** files (the Roblox maximum is 1024×1024). Use the **GL** normal map. Each map is one upload.

**Licenses:**
- Poly Haven: "Our assets are all licensed as CC0, which is effectively Public Domain" (<https://polyhaven.com/license>). That covers the textures, not the site's logos or renders.
- ambientCG: "All ambientCG assets are provided under the Creative Commons CC0 1.0 Universal License." Credit is optional (<https://docs.ambientcg.com/license/>).

| # | MaterialVariant (base) | Pick | Source / author | Download | Maps to upload | Where |
|---|---|---|---|---|---|---|
| T1 | `SS_WornConcrete` (Concrete) | **Concrete Floor Damaged 01** (cracked, chipped, pitted) | <https://polyhaven.com/a/concrete_floor_damaged_01>, Rob Tuytel | 1K JPG; maps Diffuse, Normal (GL), Rough | Color, Normal, Roughness (3) | Arena floor, ruined facades, rubble cover |
| T2 | `SS_CrackedAsphalt` (Asphalt) | **Asphalt 026 A** (tags: Asphalt, Cracked) | <https://ambientcg.com/view?id=Asphalt026A> | 1K-JPG zip (9 MB) | Color, NormalGL, Roughness (3) | Streets and lanes between districts |
| T3 | `SS_PlazaSlate` (Slate) | **Slate Floor** (dark slate tiles) | <https://polyhaven.com/a/slate_floor>, Dimitrios Savva | 1K JPG | Color, Normal (GL), Rough (3) | District plazas and the Training Grove pads |
| T4 | `SS_Rust` (CorrodedMetal) | **Rusty Metal 02** (rust, weathered, painted) | <https://polyhaven.com/a/rusty_metal_02>, Rob Tuytel | 1K JPG | Color, Normal (GL), Rough, plus Metalness from the ARM's blue channel (4) | Wrecked cars, girders and the Ferrovane plates; R276 materials pass |
| T5 | `SS_DustyGlass` (Glass) | **Surface Imperfections 003** (smear, smudge) | <https://ambientcg.com/view?id=SurfaceImperfections003> | 1K-JPG | Roughness, plus Color only if the zip has one (1–2) | Broken shop windows and Prismshade's panes (R320 §2.8) |

That's **15–16 images** for the 5 sets.

**Backups**, all CC0 and checked to exist today:
- `Concrete018` (rough concrete with pebbles) for T1
- `PavingStones070` (old cobble) for T3, if the polished slate reads too shiny
- `Rust004` (ambientCG) for T4
- `Smear005` for T5
- `Rock030` (grey cliff rock), for Rubblefist's `Slate`/`Rock` gear (R320 §2.10) if a sixth set is approved later
- `MetalPlates006`, for the Steel Genius and Ferrovane plate look, also if a sixth set is approved

Notes:
- 🟡 **Poly Haven's Slate Floor is polished and reflective.** Set `SS_PlazaSlate` roughness higher, or use the PavingStones070 backup, so a stormy golden sky doesn't glare off it.
- 🟡 **T5 is unverified:** I couldn't confirm in the docs that a MaterialVariant can use the `Glass` base. Test it in Studio first. If it can't, put a `Texture` (Smear005 colour, Transparency ~0.7) on the glass parts instead. That needs the same single image.
- **StudsPerTile:** start at 8 for T1 and T2 (a 640-stud map; 1K over 8 studs is about 128 px per stud) and 4 for T3–T5. Tune in Studio.
- **Pattern:** set `MaterialPattern = Organic` for T1 and T2, so the tiles don't repeat in an obvious grid across a 640 map.
- Don't use the displacement or AO maps. MaterialVariant has no slot for them (ColorMap, NormalMap, RoughnessMap and MetalnessMap only).

## 3. Hero portraits (6): own-made spec sheets
**Why own-made renders:** they're our own parts-built heroes, so there's no licence question, no likeness of any actor or film costume, and no AI-model terms to check. This is U1 in the Graphics research. The picker stage (Q6) is the photo booth.

**Which 6:**
- the 4 starters, which every new player sees: Star Soldier, Prismshade, Cinderstreak and Rubblefist
- the top two of the R320 build order: Storm King and Steel Genius

Swap any for Lead Dev's or Owner's picks; the spec is the same.

### 3a. Shared spec (all 6)
- **Output:** 512×512 PNG with a transparent background (the UI adds a UIGradient behind it, R276 Q6), <1 MB each. A 1024 master is kept on the PC only.
- **Framing:** 3/4 view facing screen-left, bust plus shoulders, with the head top at ~10% from the top edge. Gear may go past the edge on the hero's signature side. Same camera on all 6: FOV 30, ~9 studs away, eye height.
- **Light:** a fixed portrait rig on the picker stage, separate from the map. A warm key light at 45° from the front-left, plus a **rim light in the hero's accent colour** from behind-right. Bloom low, so Neon doesn't blow out (R128's "glow washes out the hero" note).
- **Pose:** the hero's K2 idle stance key from [[Claude/Starshard Hero Stance Spec 2026-10-23]], frozen. No attack pose, so there's no wind-up confusion.
- **Never:** name text, numbers, logos, other games' UI, a Marvel-like pose (e.g. a shield-up "Cap" stance), blood.
- **How:**
  1. Open a **TEMP copy** of the newest build (never save over a `.rbxlx`).
  2. Freeze the stance and hide the UI.
  3. Capture with Studio's Screenshot tool or MCP `screen_capture`.
  4. Cut out the background (green-screen part behind the hero, or a transparent viewport), crop and resize.
- **Before upload:** the side-by-side check from R320 §0. If a portrait could be mistaken for an official film still, change it.

### 3b. Per-hero
| Hero | Silhouette to show first (R320) | Rim colour | Framing note | Closest call to check |
|---|---|---|---|---|
| Star Soldier (name pending: Shieldwright recommended) | **Hexagonal bronze buckler** held at the chest, edge-on to the camera | warm gold `255,212,92` | The buckler is in frame, the one-side slate cape is visible over the shoulder | No star or rings on the buckler, no red/white/blue. **No name text**, so it survives the rename |
| Prismshade | **Glass gauntlet** raised with a small aqua pane | pale aqua `117,232,255` | The cape fills the lower right; hex gem on the chest | Plain blue suit with no white or black side panels (FF uniform) |
| Cinderstreak | **Flame-swept Neon hair** | ember orange | Tight on the head and shoulders; ember cuffs at the bottom edge | No "4" and no full fire form |
| Rubblefist | **Boulder shoulders and fist** | jade-mint fissure `120,255,170`-ish | Widest framing (Heavy); the overall bib's cracked-hex emblem visible | Not orange rock, no blue briefs |
| Storm King (name pending: Stormanvil suggested) | **Ragged charcoal cloud cloak** plus the anvil maul over the shoulder | violet-white `176,150,255` | The maul head in the top corner; the light crown visible | Charcoal cloak, **never red**; no winged helmet. **No name text** |
| Steel Genius | **Boxy shoulder pods**, with the Heat glow set to **amber** (mid-Heat) | amber `255,176,64` | The square chest vent centred | No round chest light, no slit-mouth faceplate, no red and gold |

**Portrait order:** shoot all 6 in one Studio session with the same rig, so they match.

## 4. Batch summary for the upload log
| Group | Count | Files |
|---|---|---|
| VFX singles | 13 | Kenney Particle Pack #1–13 |
| VFX flipbooks | 2 | own-made 4×4 sheets from Kenney Smoke Particles |
| Texture maps | 15–16 | 5 sets × 3 maps, plus T4 metalness (and T5 colour if present) |
| Portraits | 6 | own-made Studio renders |
| **Total** | **~36–37** | all CC0 or own-made, all private, no Robux |

Owner's approval said "5 texture sets", and each set is 3–4 image files. I read that as allowed. @Cozmo, please confirm with Owner if he meant 5 images.

## 5. Asks
- **Lead Dev:**
  1. Download the two Kenney zips, the three Poly Haven textures and the two ambientCG zips (links above), at 1K.
  2. Look at each of the 13 picks, and swap from the alternates if one looks wrong.
  3. Run the upload, and log the ids.
  4. Shoot the 6 portraits, or let a Claude session with computer use do it in a TEMP copy.
- **CRD:**
  1. Add the image ids to `Config` behind the graphics-r2 flag.
  2. Fill the `SS_*` MaterialVariants.
  3. Wire the flipbooks with the plain-sprite fallback.
  4. Add a Lune test that each `SS_*` variant has a ColorMap and a NormalMap.
  5. Test the Glass base (T5) in Studio.
- **Claude (me):** I'll re-screen whichever names Lead Dev or Owner pick, and I can write the flipbook-sheet script (`Code/tools/`) if wanted.

## Sources
- Kenney Particle Pack: <https://kenney.nl/assets/particle-pack>; file list and LICENSE line on the Godot mirror: <https://github.com/Calinou/kenney-particle-pack/tree/master/addons/kenney_particle_pack>
- Kenney Smoke Particles: <https://kenney.nl/assets/smoke-particles>; OpenGameArt: <https://opengameart.org/content/smoke-particle-assets>
- ambientCG license: <https://docs.ambientcg.com/license/>; assets: Asphalt026A, SurfaceImperfections003, Concrete018, PavingStones070, Rust004, Smear005, Rock030, MetalPlates006 (`https://ambientcg.com/view?id=<ID>`)
- Poly Haven license: <https://polyhaven.com/license>; assets: <https://polyhaven.com/a/concrete_floor_damaged_01>, <https://polyhaven.com/a/slate_floor>, <https://polyhaven.com/a/rusty_metal_02>
- Roblox Open Cloud asset limits: <https://create.roblox.com/docs/cloud/guides/usage-assets>
- Roblox particle emitters (flipbooks, memory): <https://create.roblox.com/docs/effects/particle-emitters>
- Roblox materials (MaterialVariants on parts and terrain): <https://create.roblox.com/docs/parts/materials>
- Roblox texture specifications and PBR textures (1024 maximum, OpenGL tangent-space normals): <https://create.roblox.com/docs/art/modeling/texture-specifications>, <https://create.roblox.com/docs/art/modeling/surface-appearance>
- Roblox assets (moderation, privacy): <https://create.roblox.com/docs/projects/assets>
