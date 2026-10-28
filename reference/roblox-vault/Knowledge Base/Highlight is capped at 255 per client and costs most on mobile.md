---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: benchmark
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
  - "[[Source - Roblox Creator Docs Highlighting Oct 2026]]"
---
# Highlight is capped at 255 per client and costs most on mobile
> **Takeaway:** Highlight outlines are ideal for wind-up telegraphs and awakening glows. A client shows at most 255 of them, and the first one on screen can cost up to 1 ms of GPU time on mobile, so keep a reusable one on each character and change its properties instead of creating new ones.

- 255 simultaneous Highlights per client; extras are **silently ignored**; disabled ones still take a slot (delete if permanent).
- Adding/removing a Highlight can trigger a geometry rebuild (spikes, extra draw calls); **changing properties is lightweight**.
- First visible Highlight carries most of the cost (up to 1 ms GPU on mobile); on mobile cost grows with screen coverage; invisible/fully transparent ones cost nothing.
- DepthMode: AlwaysOnTop (seen through walls) vs Occluded.
- Don't nest highlighted objects inside other highlighted objects.

## What to do with it
- Telegraph heavy/unblockable attacks with a short OutlineColor pulse (like UBG's attack "highlights" in [[Roblox/Battlegrounds/Starshard Battlegrounds/Research - Battlegrounds Genre]]). It's readable on phones and for younger players.
- Use **Occluded** for combat telegraphs so players can't see enemies through walls; reserve AlwaysOnTop for teammates/UI cues.

## When this stops being true
Roblox changes the 255 cap.

(confidence: high; Primary Roblox documentation)

See also: [[Mobile budget for VFX-heavy combat]] · [[Beams and Trails between Attachments make slashes, beams and speed lines]] · [[Hit feel comes from impact markers, hit-stop, flashes and shake]]

Sources: [[Source - Roblox Creator Docs Highlighting Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
