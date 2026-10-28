---
tags: [roblox-dev, knowledge-base]
type: playbook
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Built from primary Roblox pages"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-01-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Engine API MarketplaceService reference Oct 2026]]"
  - "[[Source - Roblox Creator Docs Regional pricing Oct 2026]]"
  - "[[Source - Roblox Creator Docs Paid random items policy Oct 2026]]"
  - "[[Source - Roblox Creator Docs Subscriptions Oct 2026]]"
  - "[[Source - Roblox Creator Docs Private servers Oct 2026]]"
---
# Common Roblox monetization mistakes
> **Takeaway:** The costly mistakes are hard-coded prices, unsafe receipt code, random items without odds, price changes that cancel subscriptions, and gated "paid" benefits.

| Mistake | Why it hurts | Note |
|---|---|---|
| Hard-coded prices in UI | Wrong price under regional pricing and Plus | [[Show prices from Roblox instead of hard-coding them]] |
| Granting in PromptProductPurchaseFinished | Duplicates or lost purchases | [[ProcessReceipt must be idempotent and survive retries]] |
| No ProcessReceipt set | Receipts auto-acknowledged, player gets nothing | same |
| Crates without odds | Policy breach, moderation | [[Paid random items must show odds before purchase]] |
| Changing private server price | Cancels all subscriptions | [[Private servers rules and the price-change trap]] |
| Benefits gated behind social posts | Breaks subscription rules | [[Subscription rules for Roblox games]] |
| R6 option in an 18+-rate game | Loses the higher DevEx rate | [[The US 18+ DevEx rate needs R15 or custom human-form avatars]] |

## What to do with it
- Run this table as a pre-launch review.

## When this stops being true
Any linked rule changes.

(confidence: high; Built from primary Roblox pages)

See also: [[Show prices from Roblox instead of hard-coding them]] · [[Paid random items must show odds before purchase]]

Sources: [[Source - Roblox Engine API MarketplaceService reference Oct 2026]] · [[Source - Roblox Creator Docs Regional pricing Oct 2026]] · [[Source - Roblox Creator Docs Paid random items policy Oct 2026]] · [[Source - Roblox Creator Docs Subscriptions Oct 2026]] · [[Source - Roblox Creator Docs Private servers Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
