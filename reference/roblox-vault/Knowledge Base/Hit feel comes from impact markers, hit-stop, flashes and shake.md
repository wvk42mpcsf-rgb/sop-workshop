---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: playbook
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: medium
confidence_reason: "Official API behaviour (high) plus a third-party technique guide for the numbers (medium)"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-01-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Engine API AnimationTrack and Animator reference Oct 2026]]"
  - "[[Source - RoClicks hit feel guide Oct 2026]]"
  - "[[Source - Roblox Creator Docs Lighting Atmosphere and post-processing Oct 2026]]"
---
# Hit feel comes from impact markers, hit-stop, flashes and shake
> **Takeaway:** Heavy-feeling hits are timed from an animation event marker, freeze the attacker's track for a few frames with AdjustSpeed(0), flash the screen only on big moments, and shake the camera by rotation that is removed again each frame.

**Official building blocks (Roblox API):**
- `AnimationTrack:GetMarkerReachedSignal("Impact")` fires on an event marker placed in the Animation Editor. Time hitbox, VFX, sound and shake from it, not from `task.wait`.
- `AnimationTrack:AdjustSpeed(0)` pauses a track; the reference shows freezing at a frame with `AdjustSpeed(0)` + `TimePosition`. Restore with `AdjustSpeed(1)`.
- `ColorCorrectionEffect` (Brightness, Contrast, Saturation, TintColor) under `Camera` affects only that player; under `Lighting` it affects everyone.

**Technique numbers (third-party guide, medium confidence):**
| Element | Suggested value |
|---|---|
| Anticipation glow before contact | 0.1–0.15 s |
| Impact flash | 1–3 frames; black frame Contrast 2–3 / Saturation −1, white frame Brightness 1 / Saturation −1; big moments only |
| Flash lifetime | 0.03–0.15 s |
| Slash / crescent | 0.15–0.4 s |
| Explosion body | 0.35–1.2 s |
| Rings and debris | 0.4–1.4 s |
| Camera shake | Rotation only, fade out between ~150 and 350 studs from the hit, remove each frame's offset (writing `camera.CFrame *= offset` every frame drifts), always stop sustained shakes |

## What to do with it
- Hit-stop is visual and per client; the **server still owns damage, stun and cooldowns** ([[Never trust the client and validate every remote]]).
- Put flashes and shakes on the camera of the players involved, not in Lighting.
- Freeze particles, trails and the attacker on one clock so slow-mo moments stay in sync.

## When this stops being true
Roblox adds a built-in time-scale or camera-shake API.

(confidence: medium; Official API behaviour (high) plus a third-party technique guide for the numbers (medium))

See also: [[Animation priority and weight decide which move wins per joint]] · [[Battlegrounds games share one combat grammar from M1 combos to awakenings]] · [[Mobile budget for VFX-heavy combat]]

Sources: [[Source - Roblox Engine API AnimationTrack and Animator reference Oct 2026]] · [[Source - RoClicks hit feel guide Oct 2026]] · [[Source - Roblox Creator Docs Lighting Atmosphere and post-processing Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
