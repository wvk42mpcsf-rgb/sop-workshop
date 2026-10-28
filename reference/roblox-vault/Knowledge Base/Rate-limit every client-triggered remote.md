---
tags: [roblox-dev, knowledge-base]
type: playbook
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
  - "[[Source - Roblox Creator Docs Scripting security guides Oct 2026]]"
---
# Rate-limit every client-triggered remote
> **Takeaway:** Each remote needs a per-player rate limit on the server, or exploiters can spam it to crash servers or farm rewards.

The security guide lists rate limiting as a standard check. Track timestamps per player per remote, drop extra calls, and log repeat offenders for the detection system.

## What to do with it
- Default: allow a small burst, then refill (token bucket); tune per remote.

## When this stops being true
Never.

(confidence: high; Primary Roblox documentation)

See also: [[Never trust the client and validate every remote]]

Sources: [[Source - Roblox Creator Docs Scripting security guides Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
