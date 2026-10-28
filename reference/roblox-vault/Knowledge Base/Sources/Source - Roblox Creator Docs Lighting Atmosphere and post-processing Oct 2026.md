---
tags: [roblox-dev, knowledge-base, source, animation-vfx]
type: source
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Primary Roblox documentation"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-04-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "https://create.roblox.com/docs/environment/lighting"
  - "https://create.roblox.com/docs/reference/engine/classes/Lighting"
  - "https://create.roblox.com/docs/environment/atmosphere"
  - "https://create.roblox.com/docs/environment/clouds"
  - "https://create.roblox.com/docs/environment/post-processing-effects"
---
# Source - Roblox Creator Docs Lighting Atmosphere and post-processing Oct 2026
**Publisher:** Roblox Creator Docs and Engine API (create.roblox.com; Roblox/creator-docs commit of 2026-10-22) · **Published:** Live pages (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/environment/lighting · https://create.roblox.com/docs/reference/engine/classes/Lighting · https://create.roblox.com/docs/environment/atmosphere · https://create.roblox.com/docs/environment/clouds · https://create.roblox.com/docs/environment/post-processing-effects

## What it is
Lighting: Ambient, OutdoorAmbient (warm pink/orange suggested for morning/late afternoon), ColorShift_Top/Bottom, Brightness, ExposureCompensation, GlobalShadows, ShadowSoftness (Realistic only), LightingStyle, PrioritizeLightingQuality ("set to true if lighting and shadows are very important"), ClockTime/TimeOfDay, GeographicLatitude; `Technology` marked Deprecated in the API reference. Atmosphere: Density, Offset, Haze, Color, Glare and Decay (Glare/Decay need Haze > 0). Clouds render only when parented under Terrain; Cover and Density (higher = darker, stormier). Post-processing: Bloom, Blur, ColorCorrection, DepthOfField, SunRays, ColorGrading (TonemapperPreset Default or Retro); effects in Lighting show to everyone, effects in Camera only to that player.

## What the Knowledge Base uses it for
[[Future lighting is now LightingStyle Realistic]] · [[Daytime wrecked-city lighting recipe with Atmosphere, Clouds and post-processing]] · [[Hit feel comes from impact markers, hit-stop, flashes and shake]]

## Reliability
Primary Roblox documentation.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
