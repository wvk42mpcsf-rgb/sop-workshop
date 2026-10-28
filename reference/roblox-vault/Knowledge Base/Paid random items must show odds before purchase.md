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
  - "[[Source - Roblox Creator Docs Paid random items policy Oct 2026]]"
---
# Paid random items must show odds before purchase
> **Takeaway:** Any item bought with Robux (directly or via Robux-bought currency) that gives a random result must show every outcome and its numeric odds before purchase.

From the paid random items policy (read 2026-10-22):
- Show **all** possible outcomes and their odds as numbers (e.g., 0.5%) that add up to 100%.
- Show them **before** the purchase, behind a clearly labelled word such as "Info" or "Details"; a bare (i) icon is not enough.
- If odds change (boosts, unique/limited items), the shown odds must update.
- Applies through indirect currency too: if gems can be bought with Robux, a gem crate is a paid random item.
- Free random rewards (no Robux path) don't need odds.

## What to do with it
- Default for kid-targeted games: no paid randomness at all; sell items directly.
- If a game must have crates, build the odds panel first and gate with PolicyService.

## When this stops being true
Roblox changes the policy.

(confidence: high; Primary Roblox documentation)

See also: [[Luck boosts and pity systems count as paid random items]] · [[PolicyService checks gate random items, trading and ads]] · [[Audit of existing Roblox notes October 2026]]

Sources: [[Source - Roblox Creator Docs Paid random items policy Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
