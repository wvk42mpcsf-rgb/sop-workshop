---
tags: [roblox-dev, knowledge-base]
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
  - "[[Source - Roblox Creator Docs Parallel Luau Oct 2026]]"
---
# Parallel Luau uses Actors and serial write phases
> **Takeaway:** To use multiple cores, put scripts under several Actors and run work in task.desynchronize or ConnectParallel; write to instances only in serial phases.

- Scripts in the same Actor run serially, so split work across many Actors.
- In the parallel phase you can't require() modules or change most instances; call task.synchronize to write.

## What to do with it
- Use for heavy math (pathfinding, raycasts for many NPCs); most small games don't need it.

## When this stops being true
Roblox loosens parallel restrictions.

(confidence: high; Primary Roblox documentation)

See also: [[Server memory budget is 6.25 GiB plus 100 MiB per player]]

Sources: [[Source - Roblox Creator Docs Parallel Luau Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
