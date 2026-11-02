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
# Never trust the client and validate every remote
> **Takeaway:** The server owns game state; every RemoteEvent and RemoteFunction must check permission, type and value, and reject NaN and infinity.

Roblox's client-server boundary guide:
1. **Context/permission:** is this player allowed to do this now (alive, in range, has the item)?
2. **Type and structure:** check typeof() on every argument; reject unexpected tables or instances.
3. **Value:** ranges, lengths, and math.isfinite for numbers (NaN and inf break comparisons).
4. **Rate-limit** every client trigger.
The client should send intent ("use ability 2 at this target"), not results ("deal 50 damage").

## What to do with it
- Write one shared validator module per game and use it in every remote handler.

## When this stops being true
Never; this is a permanent rule.

(confidence: high; Primary Roblox documentation)

See also: [[Client network ownership is an exploit risk]] · [[Server-side exploit detection should be proportional and reversible]] · [[Rate-limit every client-triggered remote]]

Sources: [[Source - Roblox Creator Docs Scripting security guides Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
