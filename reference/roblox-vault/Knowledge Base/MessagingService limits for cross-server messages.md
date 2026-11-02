---
tags: [roblox-dev, knowledge-base]
type: benchmark
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Primary API reference"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-04-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Engine API MessagingService reference Oct 2026]]"
---
# MessagingService limits for cross-server messages
> **Takeaway:** Cross-server messages are 1 kB max, arrive in about 1-2 seconds, and each server can send 600 + 240 x players a minute.

- Received per topic: 40 + 80 x servers per minute; per game 400 + 200 x servers per minute.
- Delivery is best-effort, not guaranteed.

## What to do with it
- Use for announcements and shutdown notices, not for anything that must arrive (use DataStore or MemoryStore).

## When this stops being true
Roblox changes limits.

(confidence: high; Primary API reference)

See also: [[MemoryStore limits for matchmaking and leaderboards]]

Sources: [[Source - Roblox Engine API MessagingService reference Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
