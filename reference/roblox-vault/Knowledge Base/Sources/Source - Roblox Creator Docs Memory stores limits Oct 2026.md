---
tags: [roblox-dev, knowledge-base, source]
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
  - "https://create.roblox.com/docs/cloud-services/memory-stores"
---
# Source - Roblox Creator Docs Memory stores limits Oct 2026
**Publisher:** Roblox Creator Docs (create.roblox.com; text read from the official Roblox/creator-docs GitHub repo, commit of 2026-10-22) · **Published:** Live page (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/cloud-services/memory-stores

## What it is
MemoryStore: TTL eviction; memory quota 64 KB + 1.2 KB x users (game-level); request units 1000 + 120 x concurrent users per minute; sorted map/queue max 1,000,000 items and 100 MB; partition throttling around 30,000 units/min; hash map per key ~5,000 write / 15,000 read units/min; shard hot structures.

## What the Knowledge Base uses it for
[[MemoryStore limits for matchmaking and leaderboards]]

## Reliability
Official creator documentation.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
