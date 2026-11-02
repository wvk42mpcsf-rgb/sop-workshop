---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: tool
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Primary Roblox API reference and performance docs"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-04-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Engine API AnimationTrack and Animator reference Oct 2026]]"
  - "[[Source - Roblox Creator Docs Improve and design for performance Oct 2026]]"
---
# Play player animations on the owning client and reuse tracks
> **Takeaway:** Animations a player's own client plays on its character replicate to everyone, NPC/rig animations must be played on the server to replicate, and LoadAnimation always makes a new track, so load once and reuse.

- Animator under a **player character** (Humanoid or AnimationController): tracks started on that player's client replicate to the server and other clients.
- Animator **not** under a player character: load and play on the server, or it won't replicate.
- The Animator must be created on the server; a locally created Animator never replicates.
- `Animator:LoadAnimation()` always creates a new `AnimationTrack`. Cache tracks per character, or look one up with `GetTrackByAnimationId()`.
- Performance docs: many server-played NPC animations cost server time and bandwidth; for crowds, play NPC animations on clients. Strip Animation Editor save data (AnimSaves / RBX_ANIMSAVES) from rigs before publishing — it replicates. For procedural poses, write `Motor6D.Transform`, not `C0`/`C1`.

## What to do with it
- Client plays the attack animation instantly on input (feels responsive); the server validates the hit and broadcasts the result. That matches the hybrid most battlegrounds use ([[Roblox/Battlegrounds/Starshard Battlegrounds/Research - Battlegrounds Genre]]).
- Training dummies are not player characters: play their reactions from the server or from every client locally.

## When this stops being true
Roblox changes animation replication.

(confidence: high; Primary Roblox API reference and performance docs)

See also: [[Animation priority and weight decide which move wins per joint]] · [[Client network ownership is an exploit risk]] · [[Mobile budget for VFX-heavy combat]]

Sources: [[Source - Roblox Engine API AnimationTrack and Animator reference Oct 2026]] · [[Source - Roblox Creator Docs Improve and design for performance Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
