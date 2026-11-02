---
tags: [roblox-dev, knowledge-base]
type: case
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Code read against primary Roblox pages"
created: 2026-10-22
updated: 2026-10-22
review_by: 2026-11-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Creator Docs Regional pricing Oct 2026]]"
  - "[[Source - Roblox Creator Docs Roblox Plus Oct 2026]]"
  - "[[Source - Roblox Creator Docs US 18+ DevEx rate Oct 2026]]"
  - "[[Source - Roblox Creator Docs Roblox Kids and Select publishing requirements Oct 2026]]"
  - "[[Source - Roblox Creator Docs Content maturity and compliance Oct 2026]]"
  - "[[Source - Roblox Engine API MarketplaceService reference Oct 2026]]"
  - "[[Source - Roblox Creator Docs Private servers Oct 2026]]"
---
# Starshard Battlegrounds policy and child-safety check October 2026
> **Takeaway:** No policy breach found in Starshard Battlegrounds, but the Shop shows hard-coded prices that will be wrong for many players, and reaching kids needs owner verification and a fee.

Checked the read-only code mirror (commit a2cd39e, 2026-10-22) and the design notes ([[Roblox/Battlegrounds/Starshard Battlegrounds/Starshard Battlegrounds]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Monetization Plan]]).

**Important findings**
1. **Hard-coded prices in the Shop.** `src/shared/Data/Monetization.luau` sets prices (199/149/149/99 Robux) and `src/client/UI/Shop.luau` displays them. Regional pricing is on by default for passes and Plus gives 10-20% off, so many players will see a higher price than they pay. Fix: show `GetProductInfoAsync(...).PriceInRobux`. See [[Show prices from Roblox instead of hard-coding them]].
2. **Reaching under-16 players** needs the owner (Lead Dev) ID-verified with 2FA, the full questionnaire (expected Mild: repeated KO "poof", no blood), and either 1,000 Robux or 2 months of Plus/Premium. Paying is spending: needs Lead Dev's or Owner's OK. The game will first be visible only to age-checked 16+ until 250 highly engaged plays.
3. **18+ DevEx rate:** heroes use R15 rigs, but a helper mentions an R6 fallback. Set Avatar Settings to R15 Only and remove the R6 path to qualify for $0.0054.

**Checked and fine**
- Chat uses TextChatService; no custom chat or external links.
- No paid random items, no ads, no trading.
- ProcessReceipt is idempotent and returns NotProcessedYet when the profile isn't loaded. Consider BindReceiptHandler later.
- Private servers: fine; note under-13s may be blocked by settings.
- IP: original cast per the IP research note.

## What to do with it
- Hand finding 1 to Codex Roblox Developer as a code task (it is Lead Dev's game; a code change needs his OK to merge).
- Put findings 2 and 3 in the Review Queue.

## When this stops being true
The code or Roblox rules change.

(confidence: high; Code read against primary Roblox pages)

See also: [[Show prices from Roblox instead of hard-coding them]] · [[The US 18+ DevEx rate needs R15 or custom human-form avatars]] · [[Reaching under-16 players requires verification, a full questionnaire and a fee or subscription]] · [[Kid-safe publishing checklist for a Roblox game]] · [[Roblox/Battlegrounds/Starshard Battlegrounds/Starshard Battlegrounds]]

Sources: [[Source - Roblox Creator Docs Regional pricing Oct 2026]] · [[Source - Roblox Creator Docs Roblox Plus Oct 2026]] · [[Source - Roblox Creator Docs US 18+ DevEx rate Oct 2026]] · [[Source - Roblox Creator Docs Roblox Kids and Select publishing requirements Oct 2026]] · [[Source - Roblox Creator Docs Content maturity and compliance Oct 2026]] · [[Source - Roblox Engine API MarketplaceService reference Oct 2026]] · [[Source - Roblox Creator Docs Private servers Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
