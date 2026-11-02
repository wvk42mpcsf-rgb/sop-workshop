---
tags: [roblox-dev, knowledge-base, source, animation-vfx]
type: source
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
  - "https://create.roblox.com/docs/effects/highlighting"
---
# Source - Roblox Creator Docs Highlighting Oct 2026
**Publisher:** Roblox Creator Docs (create.roblox.com; Roblox/creator-docs commit of 2026-10-22) · **Published:** Live page (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/effects/highlighting

## What it is
Highlight = outline + fill on a Model or BasePart (parent or Adornee). **255 simultaneous Highlights per client**, extras silently ignored; disabled ones still take a slot. Adding/removing a Highlight can trigger a geometry rebuild (spikes, extra draw calls); changing its properties is cheap. The first visible Highlight costs most (up to 1 ms GPU on mobile); on mobile cost grows with screen coverage; invisible ones cost nothing. DepthMode AlwaysOnTop vs Occluded. Avoid nesting highlighted objects.

## What the Knowledge Base uses it for
[[Highlight is capped at 255 per client and costs most on mobile]] · [[Mobile budget for VFX-heavy combat]]

## Reliability
Primary Roblox documentation.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
