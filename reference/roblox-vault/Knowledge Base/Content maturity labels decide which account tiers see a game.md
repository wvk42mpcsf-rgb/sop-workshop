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
  - "[[Source - Roblox Creator Docs Content maturity and compliance Oct 2026]]"
  - "[[Source - Roblox Creator Docs Roblox Kids and Select publishing requirements Oct 2026]]"
---
# Content maturity labels decide which account tiers see a game
> **Takeaway:** Your questionnaire answers give one label (Minimal, Mild, Moderate, Restricted or Content May Vary), and the label decides who can play.

| Label | Who can play (Oct 2026) |
|---|---|
| Minimal | Kids, Select, 16+ |
| Mild | Kids, Select, 16+ |
| Moderate | Select (9-15) and 16+ |
| Restricted | ID-verified 18+ only; unplayable in South Korea, Saudi Arabia and Turkiye |
| Content May Vary | Age-checked 16+ only |
| No maturity info | Restricted for **all** players |

Kids/Select also require passing the evaluation ([[Reaching under-16 players requires verification, a full questionnaire and a fee or subscription]]). The label shows on the game page, and parents can filter by it.

## What to do with it
- Write down the target label in the design doc and check every new feature against the category thresholds.
- Re-submit the questionnaire whenever an update changes an answer.

## When this stops being true
Roblox changes label names, thresholds or tier mapping.

(confidence: high; Primary Roblox documentation)

See also: [[Content maturity violence, blood and fear thresholds]] · [[Social hangouts, free-form creation and sensitive issues are 16+ only]] · [[Games without full questionnaire answers default to Content May Vary or are blocked]] · [[Misstating the maturity questionnaire leads to moderation]]

Sources: [[Source - Roblox Creator Docs Content maturity and compliance Oct 2026]] · [[Source - Roblox Creator Docs Roblox Kids and Select publishing requirements Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
