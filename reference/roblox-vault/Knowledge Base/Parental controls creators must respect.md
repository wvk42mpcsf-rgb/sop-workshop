---
tags: [roblox-dev, knowledge-base]
type: regulation
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Primary Roblox pages"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-01-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Creator Docs Roblox Kids and Select publishing requirements Oct 2026]]"
  - "[[Source - Roblox Creator Docs Private servers Oct 2026]]"
  - "[[Source - Roblox Creator Docs Roblox Plus Oct 2026]]"
  - "[[Source - Alabama Attorney General Roblox settlement Apr 2026]]"
---
# Parental controls creators must respect
> **Takeaway:** Parents can approve single games, block private servers, and limit Robux transfers, so features must fail gracefully when a control is on.

Controls that affect game design (Oct 2026):
- **Approved Experience:** a parent can approve a game outside the child's catalog (not 16+-only categories).
- **Private servers:** under-13 players may be blocked from joining or buying them by privacy or parental settings.
- **Robux transfers:** age restrictions and parental consent apply; the Alabama settlement adds limits on transfers from non-trusted adults.
- Spending limits and notifications are set by parents in account settings.

## What to do with it
- Test every purchase and social flow with a restricted under-13 test account.
- Show a friendly message, not an error, when a purchase or invite is blocked.

## When this stops being true
Roblox changes parental controls.

(confidence: high; Primary Roblox pages)

See also: [[Private servers rules and the price-change trap]] · [[Robux transfers replace cross-game sales]] · [[Trusted Friends rules for chat between users]]

Sources: [[Source - Roblox Creator Docs Roblox Kids and Select publishing requirements Oct 2026]] · [[Source - Roblox Creator Docs Private servers Oct 2026]] · [[Source - Roblox Creator Docs Roblox Plus Oct 2026]] · [[Source - Alabama Attorney General Roblox settlement Apr 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
