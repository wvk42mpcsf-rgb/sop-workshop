---
tags: [roblox-dev, knowledge-base]
type: tool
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
  - "[[Source - Roblox Engine API MarketplaceService reference Oct 2026]]"
  - "[[Source - Roblox Creator Docs Robux transfers Oct 2026]]"
---
# BindReceiptHandler is the newer way to handle purchases
> **Takeaway:** MarketplaceService:BindReceiptHandler lets you register per-type purchase handlers (including Robux transfers) that take priority over ProcessReceipt.

The reference describes BindReceiptHandler as the newer API: handlers can filter by receipt type (developer products, Robux transfer receipts) or catch everything, and return an Enum.ReceiptDecision. Robux transfers must use it. Bound handlers take precedence over ProcessReceipt.

## What to do with it
- New code: use BindReceiptHandler; keep the same idempotency rules as [[ProcessReceipt must be idempotent and survive retries]].
- Existing ProcessReceipt code that is idempotent doesn't need an urgent rewrite.

## When this stops being true
Roblox changes or deprecates either API.

(confidence: high; Primary Roblox documentation)

See also: [[ProcessReceipt must be idempotent and survive retries]] · [[Robux transfers replace cross-game sales]]

Sources: [[Source - Roblox Engine API MarketplaceService reference Oct 2026]] · [[Source - Roblox Creator Docs Robux transfers Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
