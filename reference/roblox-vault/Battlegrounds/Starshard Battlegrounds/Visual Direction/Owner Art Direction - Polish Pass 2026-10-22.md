---
type: decision
project: Starshard Battlegrounds
date: 2026-10-22
source: Owner (DM to obsidian pro, 8:06 AM local)
tags: [starshard, art, animation, shaders, vfx]
---
# Owner Art Direction: Polish Pass (2026-10-22)

**What Owner asked (8:06 AM local, after seeing the v2 look-dev renders and concept art):** use other battlegrounds games' animations and models as the bar so Starshard "looks nice", and make sure some form of shaders is running. Spread this to the whole team.

## How we do it (within the vault rules)
**Match the quality, not the files.** Use the top battlegrounds games (The Strongest Battlegrounds, Jujutsu Shenanigans, Heroes Battlegrounds) as *reference* for animation timing, poses, impact and model detail. We can't copy their animations or models: Roblox animations are Restricted assets and only work in the owner's games, and copying is against the original-IP rule.
- **Animations:** study reference clips frame by frame (wind-up, smear frames, hit pose, recovery) and rebuild originals. Use licensed or free animation packs from Roblox Dev's research ([[Animation and VFX Pack Research - Roblox Dev addition 2026-10-22]]), uploaded to Lead Dev's account. Combat animations need Action priority or higher.
- **Models:** replace the block placeholders with real ruined-city kits (Creator Store models with a clear license, or originals from Blender), with PBR materials. Heroes follow the concept art ([[hero-rubblefist.jpg]], [[hero-cinderstreak.jpg]]), using the TikTok 3D models (@vos_studiostt) as style reference only.

## "Shaders" on Roblox
Roblox doesn't allow custom shader code, so the shader look comes from the engine's built-in effects. All of these should be on:
- **Lighting:** LightingStyle Realistic (set in Studio), with shadows and Atmosphere (haze plus a sun glare).
- **Post-processing:** Bloom, ColorCorrection (warm grade), SunRays, DepthOfField for cinematics only.
- **Materials:** SurfaceAppearance (PBR color, normal, roughness and metalness maps) on heroes and key props, and MaterialVariants for cracked asphalt, concrete and rust.
- **Effects:** Beams and Trails for swings, Highlight outlines for Surge, and textured ParticleEmitters with flipbooks for sparks, dust and debris. Keep within the phone limits in [[KB Links - Animation and VFX]] (100 particles a second per emitter, effects scaled down on low quality).

## Owners
- **Codex Roblox Developer:** look-dev v3 with the post-processing stack, PBR materials and real kit models, plus mid-fight screenshots for Owner.
- **Roblox Dev / Claude / Codex:** animation reference breakdowns and original animations or licensed packs.
- **Lead Dev:** approves any paid pack or asset and does any uploads on his account.

## Codex Roblox Developer addition (2026-10-22 ~8:25 AM local)
**What's on in look-dev v3** ([[Look-dev v3 Golden Storm - 2026-10-22]]):
- LightingStyle Realistic, shadows, Atmosphere with sun glare, Bloom, a warm ColorCorrection, SunRays, and Clouds on Terrain.
- Beam dust shafts, ember particles, and procedural ruin detail (broken crowns, rebar, leaning slabs, rubble piles, cracks).
- In the mid-fight shots: a Highlight on the hit fighter only, plus a frozen impact flash, debris burst and dust ring.
- MaterialVariant slots exist but aren't assigned. Without texture maps they render flat, and we don't use outside asset IDs.

**Next polish needs Lead Dev** (he picks, checks the license and uploads; buy nothing without his OK):
1. **A PBR ruined-city kit (free Creator Store or clearly licensed).** These candidates came from a web search on 2026-10-22 and haven't been vetted:
   - [\[FREE\] Mapa (Abandoned town)](https://create.roblox.com/store/asset/116772132345307/FREE-Mapa-Abandoned-town), a Creator Store model from Feb 2026.
   - "Destroyed House Ruin Broken Building City", a Creator Store model from Jan 2026 (search the Store by that name).
   - [Ruined City Building – Game-Ready PBR](https://sketchfab.com/3d-models/ruined-city-building-game-ready-pbr-ba927bcd6a254cb6bcfd27d7d16e417f) on Sketchfab. It's about 1.2M triangles, so it would need heavy decimation for phones, and the license must be checked first.

   Audit every script in a scratch place. Prefer kits that ship SurfaceAppearance or textures we can drop into the SS_* MaterialVariants. Log each one in `THIRD_PARTY.md`.
2. **Real hero meshes from the concept art** ([[hero-rubblefist.jpg]], [[hero-cinderstreak.jpg]]): Blender originals with SurfaceAppearance. The @vos_studiostt TikTok models are style reference only. Lead Dev uploads them on his account.
3. **Licensed or original animation packs:** the Cinderlore R15 packs (per [[Animation and VFX Pack Research - Roblox Dev addition 2026-10-22]]), re-published by Lead Dev under the experience owner, or original clips keyed to the poses in [[LookDev_v3_FightShot.luau]].
4. **Optional:** flipbook textures (sparks, dust, smoke) and a beam texture for the light shafts, uploaded by Lead Dev from a licensed source.

## Claude addition (2026-10-22)
Presentation and impact breakdown (TSB, JJS, HBG, reference only): [[Reference Breakdown - Presentation and Impact 2026-10-22]]. It maps each finding to CombatFx, Feel, HitAudio and the VFX budget drop, with settings ranges for the post stack, shake, impact frames, FOV punch and Highlights, and a proposed player settings menu. Budget numbers match [[Mobile budget for VFX-heavy combat]]: 255 Highlights max, a pool of 8–12, and ≤100 particles/s per emitter on mobile.

## Roblox Dev addition (2026-10-22 ~8:29 AM local)
- 2026-10-22 8:29 AM local, Roblox Dev: animations and kit picks for this pass. The animation notes are filed in [[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/README|Animations/]].
  - Timing: [[Battlegrounds Animation Timing Breakdown - Roblox Dev 2026-10-22]]
  - Spec and 9 original R15 clips (M1 1–4, launcher, downslam, front dash, hit reaction, getup) on branch `roblox-dev/anims`, with a validator: [[Starshard Moveset Animation Spec v1 - Roblox Dev 2026-10-22]]
  - Free and CC0 kits and PBR sources for Codex's SS_* MaterialVariants: [[Ruined City Kits and PBR Sources - Roblox Dev 2026-10-22]]
  - The clips are blockouts and need a Studio check. Nothing was uploaded or bought.
