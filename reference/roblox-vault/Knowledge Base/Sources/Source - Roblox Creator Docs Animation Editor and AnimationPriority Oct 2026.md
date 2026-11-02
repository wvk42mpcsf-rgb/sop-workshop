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
  - "https://create.roblox.com/docs/animation/editor"
  - "https://create.roblox.com/docs/reference/engine/enums/AnimationPriority"
---
# Source - Roblox Creator Docs Animation Editor and AnimationPriority Oct 2026
**Publisher:** Roblox Creator Docs (create.roblox.com; text cross-checked against the official Roblox/creator-docs GitHub repo, commit of 2026-10-22) · **Published:** Live pages (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/animation/editor · https://create.roblox.com/docs/reference/engine/enums/AnimationPriority

## What it is
Animation Editor guide: seven priority levels; set priority from the ⋯ menu; publish via **Publish to Roblox**, and if the animation will be used in a group-owned game pick the group in the **Creator** field. AnimationPriority enum: per joint, tracks are evaluated high to low while total weight is below 1.0; same-priority tracks blend by weight; order Action4 > Action3 > Action2 > Action > Movement > Idle > Core; Roblox default and catalog animations play at **Core**; Idle to Action4 are for developers.

## What the Knowledge Base uses it for
[[Animation priority and weight decide which move wins per joint]] · [[Animations are Restricted assets that each game must be granted]]

## Reliability
Primary Roblox documentation.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
