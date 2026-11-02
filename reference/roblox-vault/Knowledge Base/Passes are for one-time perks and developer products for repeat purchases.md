---
tags: [roblox-dev, knowledge-base]
type: concept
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
  - "[[Source - Roblox Creator Docs Developer products Oct 2026]]"
  - "[[Source - Roblox Creator Docs Passes Oct 2026]]"
---
# Passes are for one-time perks and developer products for repeat purchases
> **Takeaway:** Use a pass for something bought once and kept forever; use a developer product for anything bought again (currency, boosts, consumables).

- **Passes:** one-time purchase, permanent privilege, ownership is checked with UserOwnsGamePassAsync. Icon up to 512x512.
- **Developer products:** can be bought many times; you must record what the player got (ProcessReceipt or BindReceiptHandler).
- Price range for developer products: 1 to 1,000,000,000 Robux.
- Both can be **Listed** so they can be bought outside the game (store page) — the grant code must handle a buyer who isn't in a server.

Selling a permanent item (e.g. a skin) as a developer product works, but then *you* must store ownership safely; a pass stores it for you.

## What to do with it
- Default: permanent cosmetics and perks = passes; consumables = developer products.
- If a design sells permanent items as developer products, save ownership in the player's data in the same step as the purchase record.

## When this stops being true
Roblox changes product types.

(confidence: high; Primary Roblox documentation)

See also: [[ProcessReceipt must be idempotent and survive retries]] · [[Cross-game pass and product sales ended in May 2026]] · [[Roblox/Battlegrounds/Starshard Battlegrounds/Monetization Plan]]

Sources: [[Source - Roblox Creator Docs Developer products Oct 2026]] · [[Source - Roblox Creator Docs Passes Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
