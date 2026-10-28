# Look-dev v3: Golden Storm (2026-10-22)
Plan: [[Visual Direction Plan]] · Art direction: [[Owner Art Direction - Polish Pass 2026-10-22]] · By [[Agents/Codex Roblox Developer]] (R137), ~7:44–8:25 AM local.

**Lead Dev's pick (~7:44 AM local):** "golden but make more stormy". A low warm orange sun under dark, heavy storm clouds, with dusty warm haze. It's dramatic but still readable for fights, and kid-safe. There's no Neon in the world; Neon is used only on heroes and VFX.

**File:** `C:\Users\[user]\Documents\Starshard Battlegrounds\lookdev\starshard-lookdev-city-goldenstorm-v3.rbxlx`, with SHA-256 `1cc4b99e…d0e9`, hash-verified on Dev-PC. The builder `build-v3.luau` sits next to it (`lune run build-v3.luau goldenstorm-a|goldenstorm-b <out>`). It's also in the vault: [[LookDev_v3_GoldenStorm_build-v3.luau]] and the mid-fight shot builder [[LookDev_v3_FightShot.luau]]. The v1 and v2 files weren't touched.

## Recipe (variant `goldenstorm-a`, the pick)
- **Lighting (place properties):**
  - LightingStyle Realistic, PrioritizeLightingQuality true. Technology Future is kept only for older Studio builds.
  - ClockTime 17.6, latitude 35, Brightness 3.6, Ambient (82,80,86), OutdoorAmbient (132,124,124).
  - ColorShift_Top (255,172,104) warms the sunlit faces. ColorShift_Bottom (64,70,92) cools the shade.
  - ExposureCompensation 0.25. Diffuse and specular scale 1, ShadowSoftness 0.15.
- **Atmosphere:** Density 0.34, Offset 0.12, Color (236,142,96), Decay (100,84,92), Glare 1.4, Haze 2.4.
- **Clouds (on explicit Terrain):** Cover 0.72, Density 0.95, Color (104,96,98).
- **Sky:** default built-in textures, SunAngularSize 26, StarCount 0.
- **Bloom:** 0.4 / 24 / threshold 1.4.
- **ColorCorrection:** Tint (255,228,202), Saturation 0.08, Contrast 0.18, Brightness 0.02.
- **SunRays:** 0.35, spread 0.5.
- **Variant `goldenstorm-b`:** ClockTime 17.5, Clouds 0.66 / 0.92 / (108,100,102). It has more gaps but is less stormy.

## Ground fix (the near-black floor)
In v1 and v2 the ground was one 520-stud Asphalt part coloured (70,70,74). Asphalt's dark texture times that dark grey, under a low sun that barely lights flat ground, rendered almost black. Its edge also cut off against the sky.
- The ground is now warm concrete streets (146,136,124) inside 260 studs and Sand dirt (164,144,118) outside them.
- Dirt underlay tiles run out to about 5,100 studs.
- A low, hazy ring of distant city blocks hides the cyan default-sky band on the horizon.

## Polish pass (Owner, 8:06 AM)
- **On:** Realistic lighting, Atmosphere with sun glare, Bloom, ColorCorrection, SunRays, and Clouds.
  - 6 Beam dust shafts (warm, fading, no texture ID).
  - Ember ParticleEmitters at the fires and crater, about 8–10/s.
  - Ruin detail: jagged broken crowns on the towers, rusty rebar made of thin cylinders, 6 leaning slabs, 12 rubble piles, and plaza cracks. All of it is built procedurally on its own random seed, so the arena layout matches v2.
- **MaterialVariants:** SS_WornConcrete, SS_CrackedAsphalt, SS_PlazaSlate, SS_Rust and SS_DustyGlass are in MaterialService. They are **not assigned to parts**. Without texture maps (and we use no outside asset IDs) Studio rendered them flat and untextured, which looked worse than the stock materials in a test shot. They're ready slots for licensed PBR maps.
- **Mid-fight shots (throwaway shot copy only):** Rubblefist and Cinderstreak are built from the repo's hero palette and gear data, using the same math as HeroLook.apply.
  - The poses are hand-tuned: Rubblefist's "Landslide Punch" contact frame, with a deep lunge, twisted hips and the boulder fist fully extended. Cinderstreak is in a heavy airborne flinch.
  - A Highlight is on the victim only. The frozen impact has a flash core and halo with a light, a jade impact star, a shock ring, a fist smear, a debris burst, a dust ring and foot cracks.
  - Timing and posing take TSB/JJS ender contact frames as a reference only. Nothing was copied.

## Shots (real Studio, Dev-PC; throwaway copies in %TEMP%; nothing saved)
![[lookdev-v3-goldenstorm-wide.jpg]]
![[lookdev-v3-goldenstorm-fight.jpg]]
![[lookdev-v3-goldenstorm-compare.jpg]]
![[starshard-v3-fight-rubblefist-m1.png]]
![[starshard-v3-fight-rubblefist-m1-lowangle.png]]
Also: [[lookdev-v3-goldenstorm-wide-v2angle.jpg]], which uses the same camera as the v2 wide shots.

**Read:**
- The sky is a heavy plum and slate storm deck over an orange-gold horizon glow, with warm dust haze. The ground is readable warm grey, with long shadows.
- The sun disc itself sits behind the storm deck at 17.6, so the "breaking through" comes from the glow, the Beam shafts and the warm key light, not a visible disc.
- The thin cyan outlines in some frames are Studio's mouse-hover outline, not part of the scene.

## Next polish needs Lead Dev
See the Codex Roblox Developer addition in [[Owner Art Direction - Polish Pass 2026-10-22]].
