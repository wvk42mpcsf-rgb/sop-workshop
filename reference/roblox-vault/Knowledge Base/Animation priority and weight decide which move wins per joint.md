---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: tool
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
  - "[[Source - Roblox Creator Docs Animation Editor and AnimationPriority Oct 2026]]"
  - "[[Source - Roblox Engine API AnimationTrack and Animator reference Oct 2026]]"
---
# Animation priority and weight decide which move wins per joint
> **Takeaway:** Roblox blends tracks per joint from highest priority down until the weight reaches 1.0, so attacks must sit above locomotion (Action or higher) or a walk cycle will bleed into the punch.

- Order, highest first: **Action4 > Action3 > Action2 > Action > Movement > Idle > Core**.
- Roblox's default and catalog animations (including player-chosen animation packs) play at **Core**; Idle to Action4 are for developers.
- Per joint, tracks are evaluated high to low while the summed weight is under 1.0; once it reaches 1.0, lower tracks are ignored for that joint. Same-priority tracks blend by weight.
- `Play(fadeTime, weight, speed)` defaults to 0.1 s / 1 / 1; `AdjustWeight(weight, fadeTime)` fades.
- Set priority in the Animation Editor (⋯ > Set Animation Priority) or on the track in code.

Suggested ladder for a battlegrounds kit: Movement = run/dash loops; Action = M1s and skills; Action2 = hit reactions and stuns; Action3 = ultimate/awakening cutscene poses; Action4 = rare overrides (grabs, cinematic locks).

## What to do with it
- Give hit reactions a higher priority than attacks so getting hit visibly interrupts the attacker's own swing.
- Use short fade times (0.05–0.1 s) for snappy M1s; long fades make hits feel mushy.

## When this stops being true
Roblox changes the enum or moves blending to the Animation Graph (it can already drive blend trees; see [[Knockback uses impulses and ragdolls can use AvatarJointUpgrade]] for the character tools list).

(confidence: high; Primary Roblox documentation)

See also: [[Play player animations on the owning client and reuse tracks]] · [[Hit feel comes from impact markers, hit-stop, flashes and shake]] · [[Marketplace Animation Packs change locomotion, not combat moves]]

Sources: [[Source - Roblox Creator Docs Animation Editor and AnimationPriority Oct 2026]] · [[Source - Roblox Engine API AnimationTrack and Animator reference Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
