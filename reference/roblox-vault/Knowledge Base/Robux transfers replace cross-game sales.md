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
review_by: 2027-01-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Creator Docs Robux transfers Oct 2026]]"
  - "[[Source - Roblox Creator Docs Roblox Plus Oct 2026]]"
---
# Robux transfers replace cross-game sales
> **Takeaway:** Players can send Robux through a game with PromptRobuxTransferAsync; the game's cut is DevEx-eligible and Roblox takes no fee.

- Prompt with PromptRobuxTransferAsync; confirm with BindReceiptHandler before rewarding anything.
- Creators don't see transfer details beyond the receipt.
- Roblox Plus subscribers get free transfers, and the game earns 10% of Plus transfers made in it (DevEx-eligible).
- Age limits and parental consent apply; under the Alabama settlement Roblox restricts transfers from non-trusted adults.

## What to do with it
- Never ask kids to send Robux to other players or to the creator; that is exactly what regulators target.
- If you use transfers, reward only after the receipt.

## When this stops being true
Roblox changes transfer rules.

(confidence: high; Primary Roblox documentation)

See also: [[BindReceiptHandler is the newer way to handle purchases]] · [[Parental controls creators must respect]]

Sources: [[Source - Roblox Creator Docs Robux transfers Oct 2026]] · [[Source - Roblox Creator Docs Roblox Plus Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
