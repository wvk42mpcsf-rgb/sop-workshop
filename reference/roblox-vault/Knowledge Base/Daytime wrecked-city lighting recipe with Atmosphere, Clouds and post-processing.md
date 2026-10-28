---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: playbook
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: medium
confidence_reason: "Every property is from primary Roblox docs; the combination and starting values are obsidian pro's synthesis, so tune them in Studio"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-01-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Creator Docs Lighting Atmosphere and post-processing Oct 2026]]"
  - "[[Source - Roblox DevForum Unified Lighting fully live Jul 2025]]"
  - "[[Source - Roblox Creator Docs Particle emitters Oct 2026]]"
---
# Daytime wrecked-city lighting recipe with Atmosphere, Clouds and post-processing
> **Takeaway:** A bright, cinematic battle-in-a-ruined-city look comes from golden-hour sun with warm OutdoorAmbient, Atmosphere haze and glare for dust, stormy Clouds, and light SunRays, Bloom and ColorCorrection, instead of a dark sky with neon parts.

Each piece below and what the docs say it does:
| Layer | Property (doc behaviour) | Starting idea for Starshard |
|---|---|---|
| Lighting style | LightingStyle Realistic + PrioritizeLightingQuality true (best shadows) | Long building shadows across the arena |
| Time of day | ClockTime / TimeOfDay; GeographicLatitude moves the sun | Late afternoon (~16.5–17.5) for low, warm sun; or ~9 for a harsher "morning after" |
| Ambient | OutdoorAmbient: docs say morning/late-afternoon light is warmer (pink/orange) | Warm orange outdoor ambient; keep Ambient low so interiors of ruins stay darker |
| Sun colour | ColorShift_Top (sun-facing surfaces) / ColorShift_Bottom | Warm top, cool bottom for contrast |
| Dust and smoke in the air | Atmosphere Density, Haze + Color, Glare and Decay (both need Haze > 0), Offset for horizon silhouette | Moderate haze tinted dusty tan; some Glare so the sun blooms through smoke; Offset up for a skyline silhouette |
| Sky | Clouds under **Terrain** only; Cover 0–1; higher Density = darker, stormier | Partial cover with darker density for a storm rolling in |
| Post | SunRaysEffect (shaped by buildings), BloomEffect, ColorCorrectionEffect, ColorGradingEffect (TonemapperPreset Default = vivid) | Light SunRays through broken towers; low Bloom; slight saturation/contrast lift |
| Ambient VFX | ParticleEmitter with WindAffectsDrag for drifting dust; smoke columns as large slow particles | A few big, slow, long-lived smoke columns rather than many small emitters |

## What to do with it
- Build this first in Claude's separate look-dev scene, screenshot it at low and high quality, and get Lead Dev's pick before it goes near the build.
- Avoid neon: keep emissive/LightEmission for **combat VFX only** so hits pop against a sunlit scene.

## When this stops being true
Roblox changes the lighting model again.

(confidence: medium; Every property is from primary Roblox docs; the combination and starting values are obsidian pro's synthesis, so tune them in Studio)

See also: [[Future lighting is now LightingStyle Realistic]] · [[ParticleEmitter limits - 400 particles per second, 100 on mobile]] · [[Mobile budget for VFX-heavy combat]]

Sources: [[Source - Roblox Creator Docs Lighting Atmosphere and post-processing Oct 2026]] · [[Source - Roblox DevForum Unified Lighting fully live Jul 2025]] · [[Source - Roblox Creator Docs Particle emitters Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
