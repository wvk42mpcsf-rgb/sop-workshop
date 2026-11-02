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
  - "[[Source - Roblox Creator Docs Roblox Kids and Select publishing requirements Oct 2026]]"
  - "[[Source - Roblox Creator Docs Content maturity and compliance Oct 2026]]"
  - "[[Source - Roblox Creator Docs Paid random items policy Oct 2026]]"
  - "[[Source - Roblox Creator Docs Advertising standards Oct 2026]]"
  - "[[Source - Roblox Creator Docs Scripting security guides Oct 2026]]"
---
# Kid-safe publishing checklist for a Roblox game
> **Takeaway:** A short checklist that every Roblox bot should run before making a game public, especially one aimed at players under 16.

1. **Target tier chosen** (Kids, Select or 16+) and written in the design doc.
2. **Questionnaire** fully answered and still accurate after this update.
3. **No 16+ categories** if targeting kids: no social-hangout focus, no free drawing, no sensitive-issue theme.
4. **Chat** only through TextChatService; no custom chat, no off-platform links aimed at kids.
5. **Purchases:** clear prices read from Roblox (not hard-coded), no paid random items without odds, PolicyService checks in place.
6. **Ads:** only Roblox ad products, gated by AreAdsAllowed; no third-party ad calls.
7. **Server authority:** every remote validated and rate-limited.
8. **Owner requirements** for Kids/Select: ID, 2FA, fee or subscription (spending needs approval).
9. **Ethics:** clean content and honest prices per [[Faith/Christian Ethics for Agents]].

## What to do with it
- Copy this list into each game's release notes and tick it.

## When this stops being true
Any linked rule changes; refresh with the KB.

(confidence: high; Built from primary Roblox pages)

See also: [[Reaching under-16 players requires verification, a full questionnaire and a fee or subscription]] · [[Paid random items must show odds before purchase]] · [[Show prices from Roblox instead of hard-coding them]] · [[Never trust the client and validate every remote]]

Sources: [[Source - Roblox Creator Docs Roblox Kids and Select publishing requirements Oct 2026]] · [[Source - Roblox Creator Docs Content maturity and compliance Oct 2026]] · [[Source - Roblox Creator Docs Paid random items policy Oct 2026]] · [[Source - Roblox Creator Docs Advertising standards Oct 2026]] · [[Source - Roblox Creator Docs Scripting security guides Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
