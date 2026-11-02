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
  - "https://create.roblox.com/docs/characters"
  - "https://create.roblox.com/docs/physics/assemblies"
---
# Source - Roblox Creator Docs Characters and physics assemblies Oct 2026
**Publisher:** Roblox Creator Docs (create.roblox.com; Roblox/creator-docs commit of 2026-10-22) · **Published:** Live pages (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/characters · https://create.roblox.com/docs/physics/assemblies

## What it is
Characters: standard R15 = 15 joints, advanced R15 adds up to 37; `StarterPlayer.AvatarJointUpgrade` swaps Motor6Ds for force/torque-limited AnimationConstraints for physics-driven limbs and **powered ragdolls**; Avatar Settings toggle animation packs and the Character Controller Library; Animation Graph Editor builds blend trees and state machines; Adaptive Animation retargets; SLIM for rendering. Assemblies: `ApplyImpulse()` acts on the whole assembly at its center of mass; setting AssemblyLinearVelocity directly "may lead to unrealistic motion" — prefer LinearVelocity/VectorForce constraints or ApplyImpulse for an instant change.

## What the Knowledge Base uses it for
[[Knockback uses impulses and ragdolls can use AvatarJointUpgrade]] · [[Marketplace Animation Packs change locomotion, not combat moves]] · [[Animation priority and weight decide which move wins per joint]]

## Reliability
Primary Roblox documentation.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
