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
  - "[[Source - Roblox Creator Docs Price optimization Oct 2026]]"
---
# Price optimization needs about 60,000 transactions a month
> **Takeaway:** Roblox's automatic price testing is only offered to games with about 60,000 transactions in the last 30 days.

- Eligibility about 60,000 transactions in the previous 30 days; re-run at least every 90 days.
- Can't touch hard-coded prices.
- The dynamic price check tool (up to 5 test accounts) shows what prices players see, which reveals hard-coded ones.

## What to do with it
- Small games: skip it; fix price display and test prices manually with Experiments instead.

## When this stops being true
Roblox changes the threshold.

(confidence: high; Primary Roblox documentation)

See also: [[Show prices from Roblox instead of hard-coding them]] · [[In-game experiments run 14 to 60 days]]

Sources: [[Source - Roblox Creator Docs Price optimization Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
