---
tags: [roblox-dev, knowledge-base]
type: regulation
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Primary Roblox documentation"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-01-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Creator Docs Regional pricing Oct 2026]]"
---
# Regional pricing is on by default for passes
> **Takeaway:** Managed (regional) pricing lowers pass prices for players in lower-income regions by up to 70%, and it is on by default for all passes.

- On by default for **all new and existing passes**; opt-in for developer products; can be turned off per pass.
- Prices are never higher than the default and never more than 70% below it.
- A player's economic location uses signals such as billing and account information (VPN use is accounted for).

Result: the price a player sees can differ from the number in your code.

## What to do with it
- Never show a hard-coded price in UI. Read the player's price from Roblox (see [[Show prices from Roblox instead of hard-coding them]]).

## When this stops being true
Roblox changes the default or the discount ceiling.

(confidence: high; Primary Roblox documentation)

See also: [[Show prices from Roblox instead of hard-coding them]] · [[Roblox Plus discounts are paid by Roblox, not creators]]

Sources: [[Source - Roblox Creator Docs Regional pricing Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
