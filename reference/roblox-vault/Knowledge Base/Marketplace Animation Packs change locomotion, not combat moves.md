---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: concept
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Official Roblox staff announcement and docs"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-01-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox DevForum Animation Packs on Marketplace full release Sep 2026]]"
  - "[[Source - Roblox Creator Docs Characters and physics assemblies Oct 2026]]"
  - "[[Source - Roblox Creator Docs Animation Editor and AnimationPriority Oct 2026]]"
---
# Marketplace Animation Packs change locomotion, not combat moves
> **Takeaway:** On Roblox, an "Animation Pack" is a Marketplace avatar bundle of 7 locomotion clips (idle, walk, run, jump, fall, climb, swim). Since 2026-09-09 any eligible creator can sell one, but it never contains attacks, and a game can turn player packs off.

- Contents: Idle (up to 2), Walk, Run, Jump, Fall, Climb, Swim (+ Swim Idle), 8–9 CurveAnimation clips, max 10 s each, body parts within 1.5 studs of start.
- Economics (at launch): 80 Robux upload fee, 300 Robux price floor, 1 pack per day, ID verification to upload, Roblox Plus to publish. All clips must be originally authored.
- Packs play only where the game uses the default **Player Choice** animation setting (Avatar Settings); developers can force standard animations.
- Catalog/default animations run at **Core** priority, so any Action-priority combat animation overrides them anyway.

**Terminology gotcha:** when players say "battlegrounds animation packs", they usually mean movesets and VFX kits from other games, or community "animation pack" models. That isn't this Marketplace product, and those kits are covered by the copying and licensing rules ([[Copying other games or TikTok clips is infringement even with credit]] · [[Creator Store assets are licensed for Roblox use only and animations are not listed there]]).

## What to do with it
- Decide whether Starshard allows player animation packs (Player Choice) or forces its own run/dash cycles for readability. Forcing our own makes heroes feel more distinct.
- Selling a Starshard-branded pack would be a Marketplace upload with fees, so it needs Lead Dev's OK. It isn't needed for the game.

## When this stops being true
Roblox expands packs to new movement types or joints (it said more is coming).

(confidence: high; Official Roblox staff announcement and docs)

See also: [[Animation priority and weight decide which move wins per joint]] · [[Animations are Restricted assets that each game must be granted]]

Sources: [[Source - Roblox DevForum Animation Packs on Marketplace full release Sep 2026]] · [[Source - Roblox Creator Docs Characters and physics assemblies Oct 2026]] · [[Source - Roblox Creator Docs Animation Editor and AnimationPriority Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
