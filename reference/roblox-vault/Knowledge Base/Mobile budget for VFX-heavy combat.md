---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: benchmark
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Primary Roblox documentation; the 1,000 draw call / 1M triangle figure is Roblox's own worked example, not a hard limit"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-04-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Creator Docs Improve and design for performance Oct 2026]]"
  - "[[Source - Roblox Creator Docs Particle emitters Oct 2026]]"
  - "[[Source - Roblox Creator Docs Highlighting Oct 2026]]"
---
# Mobile budget for VFX-heavy combat
> **Takeaway:** Phones lose shadows below graphics quality 4, cap emitters at 100 particles a second, switch flipbooks off when short on memory, and pay extra for Highlights. Budget VFX for a baseline phone, create effects on clients, and test on real hardware.

| Item | Roblox guidance |
|---|---|
| Frame budget | 16.67 ms at 60 FPS |
| Example baseline budget | below **1,000 draw calls and 1,000,000 triangles** on the chosen baseline device (Roblox's worked example) |
| Shadows | degrade with quality; **off below quality level 4**; disable CastShadow on small/moving parts and unneeded Light.Shadows |
| Particles | 100/s per emitter on mobile; don't batch; runtime property changes are expensive; flipbooks drop when low on memory |
| Transparency | values other than 0 and 1 cost overdraw |
| Highlights | 255 cap; first one up to 1 ms GPU on mobile |
| Textures | ≤512×512 for most, ≤256×256 for minor; reuse textures and meshes (instancing) |
| Where VFX run | create explosion/spell visuals **on clients**; the server only needs the location |
| Ragdolls | limit self-collision between ragdoll limbs |
| Testing | Studio's device emulator is **not** accurate for memory; pick a baseline phone and test on it |

## What to do with it
- Give each hero's ultimate a "mobile" variant: fewer emitters, no flipbook dependence, shorter lifetimes.
- Debris: pool a fixed set of chunk parts on clients, with box collision or none, and fade them out quickly.

## When this stops being true
Roblox changes quality tiers or device limits.

(confidence: high; Primary Roblox documentation; the 1,000 draw call / 1M triangle figure is Roblox's own worked example, not a hard limit)

See also: [[ParticleEmitter limits - 400 particles per second, 100 on mobile]] · [[Highlight is capped at 255 per client and costs most on mobile]] · [[Future lighting is now LightingStyle Realistic]] · [[Server memory budget is 6.25 GiB plus 100 MiB per player]]

Sources: [[Source - Roblox Creator Docs Improve and design for performance Oct 2026]] · [[Source - Roblox Creator Docs Particle emitters Oct 2026]] · [[Source - Roblox Creator Docs Highlighting Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]

## Claude addition (2026-10-22)
Applied to Starshard's presentation layer in [[Reference Breakdown - Presentation and Impact 2026-10-22]]: Highlight pool 8/10/12 (under the 255 cap), reuse instead of create/destroy, DepthMode Occluded, emitters ≤100/s with bursts scaled by quality, and no readability resting on SunRays or DepthOfField (Roblox says some post effects "work differently or not at all" at low quality).
