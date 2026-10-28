---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: tool
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: medium
confidence_reason: "Primary Roblox docs for each API; how to combine them for battlegrounds knockback is synthesis"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-01-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Creator Docs Characters and physics assemblies Oct 2026]]"
  - "[[Source - Roblox Creator Docs Improve and design for performance Oct 2026]]"
  - "[[Source - Roblox Creator Docs Scripting security guides Oct 2026]]"
---
# Knockback uses impulses and ragdolls can use AvatarJointUpgrade
> **Takeaway:** Roblox recommends ApplyImpulse or a LinearVelocity constraint over setting velocity directly. StarterPlayer.AvatarJointUpgrade swaps character joints for force-limited AnimationConstraints that support powered ragdolls, and since each client simulates its own character, knockback has to account for who owns the physics.

- `BasePart:ApplyImpulse()` acts on the whole assembly at its center of mass. Setting `AssemblyLinearVelocity` directly "may lead to unrealistic motion"; prefer `LinearVelocity`/`VectorForce` or an impulse.
- `StarterPlayer.AvatarJointUpgrade` replaces Motor6Ds with force/torque-limited `AnimationConstraint`s for physics-driven limbs and **powered ragdolls**. It's a game-wide setting, so test it in a separate place first.
- The Character Controller Library (opt-in, Avatar Settings) replaces the Humanoid state machine with abilities and controllers. Animation Graph Editor builds blend trees and state machines without controller scripts.
- Ragdolls cost physics time: limit self-collision between limbs.
- Each client owns its character's physics ([[Client network ownership is an exploit risk]]), so knockback applied only on the server may be overridden or feel delayed. Starshard's current design already models rise as ballistic and gates knock distance by time (Collab R120/R123). Keep server checks on the final positions.

## What to do with it
- Treat AvatarJointUpgrade as an optional experiment for nicer ragdolls. It's a code/settings change, so it waits until the anti-cheat freeze lifts.

## When this stops being true
AvatarJointUpgrade or CCL leave beta-like status or change behaviour.

(confidence: medium; Primary Roblox docs for each API; how to combine them for battlegrounds knockback is synthesis)

See also: [[Battlegrounds games share one combat grammar from M1 combos to awakenings]] · [[Mobile budget for VFX-heavy combat]] · [[Never trust the client and validate every remote]]

Sources: [[Source - Roblox Creator Docs Characters and physics assemblies Oct 2026]] · [[Source - Roblox Creator Docs Improve and design for performance Oct 2026]] · [[Source - Roblox Creator Docs Scripting security guides Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
