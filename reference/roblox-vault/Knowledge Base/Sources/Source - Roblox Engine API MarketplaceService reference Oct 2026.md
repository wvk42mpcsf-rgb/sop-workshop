---
tags: [roblox-dev, knowledge-base, source]
type: source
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
  - "https://create.roblox.com/docs/reference/engine/classes/MarketplaceService"
---
# Source - Roblox Engine API MarketplaceService reference Oct 2026
**Publisher:** Roblox Engine API reference (creator-docs repo) · **Published:** Live reference (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/reference/engine/classes/MarketplaceService

## What it is
ProcessReceipt guarantees and limits: called on purchase, prompt and join; no time-based retry (only on another purchase or rejoin); no timeout; can run on two servers at once; may fail to record even after PurchaseGranted; unset callback auto-acknowledges receipts. BindReceiptHandler: newer per-type handlers (developer products, Robux transfer receipts) that take precedence over ProcessReceipt.

## What the Knowledge Base uses it for
[[ProcessReceipt must be idempotent and survive retries]] · [[BindReceiptHandler is the newer way to handle purchases]] · [[Common Roblox monetization mistakes]] · [[Roblox development glossary]] · [[Starshard Battlegrounds policy and child-safety check October 2026]]

## Reliability
Official API reference.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
