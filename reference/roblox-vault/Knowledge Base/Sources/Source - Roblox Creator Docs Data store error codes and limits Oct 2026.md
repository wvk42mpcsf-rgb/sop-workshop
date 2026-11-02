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
  - "https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits"
---
# Source - Roblox Creator Docs Data store error codes and limits Oct 2026
**Publisher:** Roblox Creator Docs (create.roblox.com; text read from the official Roblox/creator-docs GitHub repo, commit of 2026-10-22) · **Published:** Live page (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits

## What it is
Data store limits: names/keys/scopes 50 characters; value 4,194,304 characters per key; metadata 300 characters; per-key throughput 25 MB/min read, 4 MB/min write (rounded up per KB); request queues of 30; experience-wide request budgets (e.g., standard read 300 + 40 x concurrent users per minute, write 300 + 20 x CCU, list 300 + 2 x CCU, shared with Open Cloud); configurable server budgets (e.g., 60 + 40 x players); storage 500 MB + 1 MB per lifetime user (compressed latest versions).

## What the Knowledge Base uses it for
[[Data store limits and budgets in October 2026]] · [[Player data needs session locking to stop item duplication]]

## Reliability
Official creator documentation.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
