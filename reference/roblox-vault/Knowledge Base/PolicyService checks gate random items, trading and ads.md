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
  - "[[Source - Roblox Engine API PolicyService reference Oct 2026]]"
  - "[[Source - Roblox Creator Docs Paid random items policy Oct 2026]]"
  - "[[Source - Roblox Creator Docs Advertising standards Oct 2026]]"
---
# PolicyService checks gate random items, trading and ads
> **Takeaway:** Call PolicyService:GetPolicyInfoForPlayerAsync and obey ArePaidRandomItemsRestricted, IsPaidItemTradingAllowed and AreAdsAllowed for each player.

Key flags (reference read 2026-10-22): AreAdsAllowed, ArePaidRandomItemsRestricted, IsPaidItemTradingAllowed, IsContentSharingAllowed, IsEligibleToPurchaseSubscription, IsSubjectToChinaPolicies, AllowedExternalLinkReferences.

When **ArePaidRandomItemsRestricted** is true, the policy lists six options: give an earnable path, use a fixed order, sell the item directly, remove the item, block purchase, or teleport the user to a place without it. When **IsPaidItemTradingAllowed** is false, don't let that user trade paid items. When **AreAdsAllowed** is false, hide or replace ads.

## What to do with it
- Fetch policy once on join (pcall, retry), cache it, and default to the strictest setting if the call fails.

## When this stops being true
Roblox adds or renames flags.

(confidence: high; Primary Roblox documentation)

See also: [[Paid random items must show odds before purchase]] · [[Advertising standards ban third-party ad calls]]

Sources: [[Source - Roblox Engine API PolicyService reference Oct 2026]] · [[Source - Roblox Creator Docs Paid random items policy Oct 2026]] · [[Source - Roblox Creator Docs Advertising standards Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
