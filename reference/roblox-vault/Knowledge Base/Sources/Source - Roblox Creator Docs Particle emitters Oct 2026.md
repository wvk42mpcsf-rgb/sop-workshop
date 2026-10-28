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
  - "https://create.roblox.com/docs/effects/particle-emitters"
  - "https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter"
---
# Source - Roblox Creator Docs Particle emitters Oct 2026
**Publisher:** Roblox Creator Docs (create.roblox.com; Roblox/creator-docs commit of 2026-10-22) · **Published:** Live page (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/effects/particle-emitters · https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter

## What it is
ParticleEmitter on a part (spawns in its volume) or an Attachment (spawns at a point). **Rate up to 400 particles/s per emitter (100/s on mobile)**; lifetime capped at 20 s; size costs fill-rate and overlapping particles cost overdraw; LightEmission 1 = additive glow; flipbooks 2×2/4×4/8×8/custom at max 30 fps, OneShot mode for explosions, and clients **turn flipbooks off when low on memory** (likely on older phones); reuse textures. Fade Transparency at start/end to avoid popping. WindAffectsDrag follows global wind. Sphere/Cylinder shapes misbehave when parented to an Attachment. Check effects at lowest and highest Editor Quality Level. API reference: `ParticleEmitter:Emit(count)` instantly emits the given number of particles.

## What the Knowledge Base uses it for
[[ParticleEmitter limits - 400 particles per second, 100 on mobile]] · [[Mobile budget for VFX-heavy combat]] · [[Daytime wrecked-city lighting recipe with Atmosphere, Clouds and post-processing]]

## Reliability
Primary Roblox documentation.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
