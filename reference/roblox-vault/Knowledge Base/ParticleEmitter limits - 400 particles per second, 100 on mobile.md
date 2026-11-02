---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: benchmark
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
  - "[[Source - Roblox Creator Docs Particle emitters Oct 2026]]"
  - "[[Source - Roblox Creator Docs Improve and design for performance Oct 2026]]"
---
# ParticleEmitter limits - 400 particles per second, 100 on mobile
> **Takeaway:** One ParticleEmitter tops out at 400 particles a second, or 100 on mobile. Particles live at most 20 seconds, flipbooks run at most 30 fps, and phones short on memory switch flipbooks off, so big impacts need a few large, short, reused-texture bursts rather than many emitters.

| Limit or cost | Value / note |
|---|---|
| Rate per emitter | up to 400/s (100/s on mobile) |
| Lifetime | capped at 20 s |
| Flipbook | 2×2, 4×4, 8×8 or custom; max 30 fps; OneShot mode suits explosions |
| Low memory | clients **deactivate flipbooks**, likely on older phones |
| Size | larger particles cost fill-rate |
| Overlap | layered transparency costs overdraw |
| Batching | particles don't batch well; **changing emitter properties at runtime can hit performance hard** |
| LightEmission 1 | additive glow; reads in bright daylight |

Placement: parent to an Attachment to emit from a point (fists, feet, impact point); parent to a part to fill a volume (dust cloud). Sphere/Cylinder shapes don't display correctly on Attachments. Fade Transparency in and out to avoid popping. With global wind on, `WindAffectsDrag` + Drag > 0 makes dust and smoke drift.

## What to do with it
- For bursts, call `ParticleEmitter:Emit(n)` on pre-built emitters rather than cloning new ones or toggling many properties.
- Spawn VFX on clients; the server only sends the position ([[Mobile budget for VFX-heavy combat]]).
- Preview every effect at the lowest and highest Editor Quality Level.

## When this stops being true
Roblox raises particle limits or changes the mobile cap.

(confidence: high; Primary Roblox documentation)

See also: [[Beams and Trails between Attachments make slashes, beams and speed lines]] · [[Mobile budget for VFX-heavy combat]] · [[Hit feel comes from impact markers, hit-stop, flashes and shake]]

Sources: [[Source - Roblox Creator Docs Particle emitters Oct 2026]] · [[Source - Roblox Creator Docs Improve and design for performance Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
