---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: regulation
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Official Roblox docs and staff announcements"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-04-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox DevForum Improving Animation Asset Permissions Jul 2025]]"
  - "[[Source - Roblox DevForum Sharing animation assets with connections and groups Aug 2025]]"
  - "[[Source - Roblox Creator Docs Asset privacy Oct 2026]]"
  - "[[Source - Roblox Creator Docs Animation Editor and AnimationPriority Oct 2026]]"
---
# Animations are Restricted assets that each game must be granted
> **Takeaway:** Since July 2025 an animation loads in a game only if that game has been granted permission; animations can never be Open Use, and once a game is granted it can't be revoked.

- **Old rule (pre-2025-07-31):** an animation only loaded in games owned by the same user or group that uploaded it. Many guides still say this.
- **Current rule:** animations are Restricted assets in the asset-permission system. Once an experience is granted, every player can load it and collaborators can load it in Studio playtests, **even if the experience has a different owner**.
- **Grant paths:** experience Configure > Permissions > Assets (paste IDs); insert it from Toolbox/Asset Manager; playtest it; copy-paste the instance or ID. Each needs share rights (it's yours or your group's).
- **Sharing (since 2025-08-21):** an animation's Permissions page shares with connections or groups; collaborator access can be revoked, but **game grants are permanent**.
- **Never Open Use:** Roblox says public animations could disrupt many games. No public animation sharing has shipped as of these sources.
- Publishing: if the game is group-owned, pick the group in the **Creator** field when you publish the animation.
- Ownership transfer no longer needs re-uploads if the game already holds the grant.

## What to do with it
- Upload Starshard's combat animations under whoever owns the game (Lead Dev's account or his group). Uploading counts as creating something on Roblox, so it needs Lead Dev's OK.
- An animation ID copied from another game will not load without its owner granting Starshard. Even if it loaded, using it without the owner's permission would be infringement ([[Copying other games or TikTok clips is infringement even with credit]]).

## When this stops being true
Roblox ships public or Creator Store animation sharing (staff named it as a possible next step in Aug 2025).

(confidence: high; Official Roblox docs and staff announcements)

See also: [[Creator Store assets are licensed for Roblox use only and animations are not listed there]] · [[Copying other games or TikTok clips is infringement even with credit]] · [[Play player animations on the owning client and reuse tracks]]

Sources: [[Source - Roblox DevForum Improving Animation Asset Permissions Jul 2025]] · [[Source - Roblox DevForum Sharing animation assets with connections and groups Aug 2025]] · [[Source - Roblox Creator Docs Asset privacy Oct 2026]] · [[Source - Roblox Creator Docs Animation Editor and AnimationPriority Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
