---
tags: [roblox-dev, knowledge-base]
type: regulation
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Primary company announcement and help center"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-01-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Newsroom age checks required to chat Jan 2026]]"
  - "[[Source - Roblox Help Understanding age checks 2026]]"
---
# Roblox age checks and age groups since January 2026
> **Takeaway:** Chat needs an age check worldwide since January 2026, and users are sorted into six age groups that mostly chat only with their own and nearby groups.

- Age checks for chat started in Australia, New Zealand and the Netherlands in early December 2025 and went global from **2026-01-07**.
- Methods: facial age estimation (vendor Persona; Roblox says images are deleted after processing) or government ID (13+ only).
- Groups: under 9, 9-12, 13-15, 16-17, 18-20, 21+. By default users chat with their own and adjacent groups.
- Under 9: chat off unless a parent consents. Under 16: direct chat needs parental consent (help center).
- Roblox may re-check users whose behaviour doesn't fit their age.
- Age checks also gate Team Create, early testing, Content May Vary games and games outside the Kids/Select catalog.

## What to do with it
- Never build a custom chat that bypasses TextChatService; it would bypass these age rules.
- Expect some players (especially unchecked ones) to have chat off; the game must be fun without chat.

## When this stops being true
Roblox changes groups, methods or the vendor.

(confidence: high; Primary company announcement and help center)

See also: [[Age checks reshaped Roblox chat and growth in 2026]] · [[Trusted Friends rules for chat between users]] · [[Parental controls creators must respect]]

Sources: [[Source - Roblox Newsroom age checks required to chat Jan 2026]] · [[Source - Roblox Help Understanding age checks 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
