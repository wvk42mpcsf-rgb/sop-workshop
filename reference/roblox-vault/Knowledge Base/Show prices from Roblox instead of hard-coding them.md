---
tags: [roblox-dev, knowledge-base]
type: playbook
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Several primary Roblox pages agree"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-01-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Creator Docs Regional pricing Oct 2026]]"
  - "[[Source - Roblox Creator Docs Roblox Plus Oct 2026]]"
  - "[[Source - Roblox Creator Docs Price optimization Oct 2026]]"
---
# Show prices from Roblox instead of hard-coding them
> **Takeaway:** Read each player's price with GetProductInfoAsync on the client; hard-coded numbers are wrong under regional pricing, Plus discounts and price tests.

Three Roblox features change the price a player pays:
1. Regional pricing (on by default for passes).
2. Roblox Plus discounts.
3. Price optimization tests.

The price optimization page says tests can't adjust hard-coded prices, and its dynamic price check tool exists to catch them. The Plus page says hard-coded prices display wrongly to subscribers.

Fix: on the client, call MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.GamePass or Product) and show PriceInRobux. Cache per session; fall back to "View price" if the call fails.

## What to do with it
- Search every UI script for literal Robux numbers or a price field in a config table and replace with a live lookup.
- Keep the config price only as a reference for analytics, not display.

## When this stops being true
Roblox stops personalizing prices.

(confidence: high; Several primary Roblox pages agree)

See also: [[Regional pricing is on by default for passes]] · [[Starshard Battlegrounds policy and child-safety check October 2026]] · [[Price optimization needs about 60,000 transactions a month]]

Sources: [[Source - Roblox Creator Docs Regional pricing Oct 2026]] · [[Source - Roblox Creator Docs Roblox Plus Oct 2026]] · [[Source - Roblox Creator Docs Price optimization Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
