---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: tool
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Official Roblox docs and staff announcement"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-04-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox DevForum Unified Lighting fully live Jul 2025]]"
  - "[[Source - Roblox Creator Docs Lighting Atmosphere and post-processing Oct 2026]]"
---
# Future lighting is now LightingStyle Realistic
> **Takeaway:** Lighting.Technology (Future, ShadowMap, Voxel) is deprecated. Since 2025-07-23 you set LightingStyle (Realistic or Soft) and PrioritizeLightingQuality instead, and the old Future setting maps to Realistic with PrioritizeLightingQuality on.

| Old Technology | New settings |
|---|---|
| Future | LightingStyle = Realistic, PrioritizeLightingQuality = true |
| ShadowMap | Soft, true |
| Voxel | Soft, false |

- **Realistic:** detailed shadows and shading. **Soft:** flatter, classic Roblox look.
- **PrioritizeLightingQuality = true** keeps shadows and shader quality while lowering view distance first. Docs: set true "if lighting and shadows are very important to the artistic feel."
- Neither property is scriptable; set them in Studio. `ShadowSoftness` only applies in Realistic.
- Realistic + false = Future-style lighting with a shorter shading distance.

## What to do with it
- When a guide says "use Future lighting", set Realistic + PrioritizeLightingQuality true.
- For the daytime wrecked city, Realistic + true gives strong building shadows. Mobile below quality level 4 loses shadows anyway, so don't make gameplay depend on them ([[Mobile budget for VFX-heavy combat]]).

## When this stops being true
Roblox adds more LightingStyle options (staff said it might).

(confidence: high; Official Roblox docs and staff announcement)

See also: [[Daytime wrecked-city lighting recipe with Atmosphere, Clouds and post-processing]] · [[Mobile budget for VFX-heavy combat]]

Sources: [[Source - Roblox DevForum Unified Lighting fully live Jul 2025]] · [[Source - Roblox Creator Docs Lighting Atmosphere and post-processing Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
