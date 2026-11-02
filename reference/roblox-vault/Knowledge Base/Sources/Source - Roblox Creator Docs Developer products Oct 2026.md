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
  - "https://create.roblox.com/docs/production/monetization/developer-products"
---
# Source - Roblox Creator Docs Developer products Oct 2026
**Publisher:** Roblox Creator Docs (create.roblox.com; text read from the official Roblox/creator-docs GitHub repo, commit of 2026-10-22) · **Published:** Live page (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/production/monetization/developer-products

## What it is
Developer products are for repeat purchases (passes for once-only). Price 1 to 1 billion Robux. Cross-game developer product sales disabled from 2026-05-30 (use Robux transfers). Must use ProcessReceipt, never PromptProductPurchaseFinished, to grant. Listed products can sell outside the game; Roblox checks ProcessReceipt and flags broken ones. RankProductsAsync / RecommendTopProductsAsync personalization APIs.

## What the Knowledge Base uses it for
[[Passes are for one-time perks and developer products for repeat purchases]] · [[ProcessReceipt must be idempotent and survive retries]] · [[Cross-game pass and product sales ended in May 2026]]

## Reliability
Official creator documentation.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
