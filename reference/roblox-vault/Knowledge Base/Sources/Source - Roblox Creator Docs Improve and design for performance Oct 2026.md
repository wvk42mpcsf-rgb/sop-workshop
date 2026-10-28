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
  - "https://create.roblox.com/docs/performance-optimization/improve"
  - "https://create.roblox.com/docs/performance-optimization/design"
---
# Source - Roblox Creator Docs Improve and design for performance Oct 2026
**Publisher:** Roblox Creator Docs (create.roblox.com; Roblox/creator-docs commit of 2026-10-22) · **Published:** Live pages (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/performance-optimization/improve · https://create.roblox.com/docs/performance-optimization/design

## What it is
Shadows degrade with graphics quality and turn off **below quality level 4**; disable CastShadow on small/moving parts and Light.Shadows where unneeded. Particles, decals and textures don't batch; **ParticleEmitter property changes can hit performance hard**. Partial transparency causes overdraw. Spell/explosion VFX should be created on clients; the server only needs the location. Clean animation metadata from rigs. Ragdolls: limit self-collision. 60 FPS = 16.67 ms per frame. Example baseline budget: under 1,000 draw calls and 1,000,000 triangles. Studio's emulator is not accurate for memory. Textures: usually ≤512×512, minor ones ≤256×256. Custom procedural animation should write Motor6D.Transform, not C0/C1.

## What the Knowledge Base uses it for
[[Mobile budget for VFX-heavy combat]] · [[ParticleEmitter limits - 400 particles per second, 100 on mobile]] · [[Play player animations on the owning client and reuse tracks]] · [[Knockback uses impulses and ragdolls can use AvatarJointUpgrade]]

## Reliability
Primary Roblox documentation.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
