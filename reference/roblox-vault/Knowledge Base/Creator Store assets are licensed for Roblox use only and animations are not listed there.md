---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: regulation
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Roblox's Creator Store docs and terms"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-04-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Creator Docs Creator Store Oct 2026]]"
  - "[[Source - Roblox Support Creator Store Terms Oct 2026]]"
  - "[[Source - Roblox Creator Docs Asset privacy Oct 2026]]"
  - "[[Source - Roblox DevForum Sharing animation assets with connections and groups Aug 2025]]"
---
# Creator Store assets are licensed for Roblox use only and animations are not listed there
> **Takeaway:** Taking or buying a Creator Store asset licenses it for Roblox Studio and Roblox experiences only; the Store distributes models, plugins, meshes, decals, audio, video and fonts, but not standalone animation assets.

- **License (Creator Store Terms §5):** buyers get "a license to use the asset in Roblox Studio and in Experiences on the Services consistent with the Roblox User and Creator Terms." Not for use outside Roblox, and you can't resell it.
- **What can be distributed:** free Models, Plugins, MeshParts, Decals and audio; Models ($2.99–$49.99) and Plugins ($4.99–$249.99) can be sold in USD. The Toolbox's Creator Store tab lists models, decals, meshes, audio, plugins, videos and fonts. **Animations show only under your own Inventory, Recent and Creations.**
- **Repackaging:** you can't list composites with someone else's Restricted dependencies; you can only sell assets you uploaded from an individual account.
- **The Store bans** obfuscated code, `require(assetId)`, `loadstring()`, `InsertService:LoadAsset()` and `getfenv/setfenv`. A "free VFX/animation kit" that does these things is a red flag. Right-click > **Disable Scripts** to inspect a model safely.
- **Every asset must follow** the Community Rules, Terms of Use and IP guidelines. A free model with a Marvel logo or a ripped game asset is no safer just because it's on the Store.
- **Paid purchases are final** and use real money (USD via Stripe). They need Lead Dev's or Owner's OK.

## What to do with it
- VFX kits (particles, beams, textures) from the Store are fair game inside Starshard once you've checked them. Keep a list of each asset's ID and creator in the game folder.
- For movesets, the realistic path is original animations (Animation Editor, Blender, or Live Animation Creator on our own footage) uploaded by the game owner.

## When this stops being true
Roblox adds animations to the Creator Store or changes the Creator Store Terms.

(confidence: high; Roblox's Creator Store docs and terms)

See also: [[Animations are Restricted assets that each game must be granted]] · [[Copying other games or TikTok clips is infringement even with credit]] · [[ParticleEmitter limits - 400 particles per second, 100 on mobile]]

Sources: [[Source - Roblox Creator Docs Creator Store Oct 2026]] · [[Source - Roblox Support Creator Store Terms Oct 2026]] · [[Source - Roblox Creator Docs Asset privacy Oct 2026]] · [[Source - Roblox DevForum Sharing animation assets with connections and groups Aug 2025]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
