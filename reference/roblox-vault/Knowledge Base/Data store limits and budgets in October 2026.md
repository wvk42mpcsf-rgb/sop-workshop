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
  - "[[Source - Roblox Creator Docs Data store error codes and limits Oct 2026]]"
---
# Data store limits and budgets in October 2026
> **Takeaway:** Data store values can hold about 4 MB per key, and each experience gets read/write budgets that grow with concurrent users.

Limits (subject to change; read 2026-10-22):
- Names, keys, scopes: 50 characters. Value: 4,194,304 characters per key. Metadata: 300 characters.
- Per key: 25 MB/min read, 4 MB/min write.
- Experience-wide per minute (shared with Open Cloud): standard reads about 300 + 40 x CCU, writes 300 + 20 x CCU, lists 300 + 2 x CCU.
- Server budgets are configurable (e.g., 60 + 40 x players).
- Request queues hold 30 requests; overflow errors.
- Storage: 500 MB + 1 MB per lifetime user (compressed latest versions).

## What to do with it
- One key per player; save on interval and on leave; batch, don't save per action.
- Handle throttling errors with backoff, never with tight retry loops.

## When this stops being true
Roblox changes the limits.

(confidence: high; Primary Roblox documentation)

See also: [[Player data needs session locking to stop item duplication]] · [[MemoryStore limits for matchmaking and leaderboards]]

Sources: [[Source - Roblox Creator Docs Data store error codes and limits Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
