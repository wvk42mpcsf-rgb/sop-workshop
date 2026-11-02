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
  - "[[Source - Roblox Creator Docs Memory stores limits Oct 2026]]"
---
# MemoryStore limits for matchmaking and leaderboards
> **Takeaway:** MemoryStore gives 64 KB + 1.2 KB per user of fast shared memory and 1,000 + 120 x CCU request units a minute, with TTLs.

- Sorted maps and queues: up to 1,000,000 items and 100 MB each.
- Partition throttle around 30,000 request units a minute; hash maps about 5,000 write / 15,000 read units per key per minute.
- Everything expires by TTL; it is not permanent storage.

## What to do with it
- Use for matchmaking queues, live leaderboards and cross-server state; shard hot keys.

## When this stops being true
Roblox changes limits.

(confidence: high; Primary Roblox documentation)

See also: [[Data store limits and budgets in October 2026]] · [[MessagingService limits for cross-server messages]]

Sources: [[Source - Roblox Creator Docs Memory stores limits Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
