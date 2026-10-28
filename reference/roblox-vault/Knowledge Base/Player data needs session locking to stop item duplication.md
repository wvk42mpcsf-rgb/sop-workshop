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
  - "[[Source - Roblox Creator Docs Player data and purchasing systems Oct 2026]]"
  - "[[Source - Roblox Creator Docs Data store error codes and limits Oct 2026]]"
---
# Player data needs session locking to stop item duplication
> **Takeaway:** Lock each player's data to one server while they play, and never let default data overwrite real data after a failed load.

Roblox's player data guide recommends: one in-memory table per player, periodic and final saves, retries, session locking (so two servers can't load and save the same player at once, which duplicates items), and handling purchases atomically with the data save. ProfileStore-style libraries implement this pattern.

## What to do with it
- If a load fails, kick or block saving; don't save the default table.
- Record purchase IDs in the same save (see [[ProcessReceipt must be idempotent and survive retries]]).

## When this stops being true
Roblox ships a built-in lock.

(confidence: high; Primary Roblox documentation)

See also: [[ProcessReceipt must be idempotent and survive retries]] · [[Data store limits and budgets in October 2026]]

Sources: [[Source - Roblox Creator Docs Player data and purchasing systems Oct 2026]] · [[Source - Roblox Creator Docs Data store error codes and limits Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
