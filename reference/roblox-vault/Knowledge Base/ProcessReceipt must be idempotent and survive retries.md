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
  - "[[Source - Roblox Engine API MarketplaceService reference Oct 2026]]"
  - "[[Source - Roblox Creator Docs Developer products Oct 2026]]"
  - "[[Source - Roblox Creator Docs Player data and purchasing systems Oct 2026]]"
---
# ProcessReceipt must be idempotent and survive retries
> **Takeaway:** ProcessReceipt can run more than once, on two servers at once, and long after the purchase, so grant each purchase exactly once using a saved purchase ID.

Facts from the MarketplaceService reference (read 2026-10-22):
- Called on purchase, when a prompt is shown for an unfinished product, and when the player joins.
- **No time-based retry:** NotProcessedYet is retried only when the player buys again or rejoins.
- **No timeout**, and it can be running on two servers at once.
- It can fail to record even after you return PurchaseGranted.
- If no callback is set, receipts are acknowledged automatically (the player pays and gets nothing).
- Grant products only here, never from PromptProductPurchaseFinished.

Pattern (Roblox's purchase guide): load data, check whether the PurchaseId is already recorded, grant, save the PurchaseId *in the same write*, then return PurchaseGranted. If data isn't loaded or the save fails, return NotProcessedYet.

## What to do with it
- Every game: one handler, set once, on the server.
- Keep a list of recent PurchaseIds per player (or per purchase key) and check it first.
- Roblox audits ProcessReceipt for Listed products and flags broken ones.

## When this stops being true
Roblox retires ProcessReceipt in favour of BindReceiptHandler.

(confidence: high; Primary Roblox documentation)

See also: [[BindReceiptHandler is the newer way to handle purchases]] · [[Player data needs session locking to stop item duplication]] · [[Passes are for one-time perks and developer products for repeat purchases]]

Sources: [[Source - Roblox Engine API MarketplaceService reference Oct 2026]] · [[Source - Roblox Creator Docs Developer products Oct 2026]] · [[Source - Roblox Creator Docs Player data and purchasing systems Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
