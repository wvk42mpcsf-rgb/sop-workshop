---
tags: [roblox-dev, knowledge-base, source, animation-vfx]
type: source
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Primary Roblox API reference"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-04-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "https://create.roblox.com/docs/reference/engine/classes/AnimationTrack"
  - "https://create.roblox.com/docs/reference/engine/classes/Animator"
---
# Source - Roblox Engine API AnimationTrack and Animator reference Oct 2026
**Publisher:** Roblox Engine API reference (create.roblox.com; YAML in Roblox/creator-docs, commit of 2026-10-22) · **Published:** Live pages (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/reference/engine/classes/AnimationTrack · https://create.roblox.com/docs/reference/engine/classes/Animator

## What it is
AnimationTrack: `AdjustSpeed(0)` pauses a track (negative plays backwards); `TimePosition` plus `AdjustSpeed(0)` freezes on a frame; `Play(fadeTime, weight, speed)` defaults 0.1 / 1 / 1; `AdjustWeight` fades weight; `GetMarkerReachedSignal(name)` fires on Animation Editor event markers; `KeyframeReached` is deprecated. Animator: `LoadAnimation()` always creates a **new** track (use `GetTrackByAnimationId()` to find an existing one); animations started on a player's own client replicate when the Animator is under that player's character; Animators on non-player rigs must load and play on the server to replicate; an Animator created locally does not replicate.

## What the Knowledge Base uses it for
[[Animation priority and weight decide which move wins per joint]] · [[Play player animations on the owning client and reuse tracks]] · [[Hit feel comes from impact markers, hit-stop, flashes and shake]]

## Reliability
Primary Roblox API reference.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
