---
tags: [roblox-dev, knowledge-base]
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
  - "[[Source - Roblox Creator Docs Identify performance issues Oct 2026]]"
---
# Server memory budget is 6.25 GiB plus 100 MiB per player
> **Takeaway:** A server gets 6.25 GiB plus 100 MiB per peak player; keep usage under half, and investigate client crash rates above 2-3%.

- Mobile devices crash when out of memory, which also hurts RFY bounce signals.
- Instance streaming lowers client memory.

## What to do with it
- Watch the Creator Hub performance page after each update; roll back if crash rate jumps.

## When this stops being true
Roblox changes server sizes.

(confidence: high; Primary Roblox documentation)

See also: [[Recommended for You ranks games by play-through, bounce, return days and playtime]]

Sources: [[Source - Roblox Creator Docs Identify performance issues Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
