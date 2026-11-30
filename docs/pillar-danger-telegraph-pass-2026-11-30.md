# Pillar danger telegraph pass — v1412 onward

## Goal

Make rising-water danger readable on a phone or low-attention screen. The existing client effect jitters pillars, but movement alone can be missed; a restrained outline/fill signal gives a child an immediate visual answer: this pillar is becoming unsafe.

## Scoped change

Only `StarterGui.SOPClientScripts.PillarCrumbling` changes:

- Create one client-only `Highlight` per outer pillar.
- Use the existing `WaterLevel` value to fade the orange/red fill and outline in as danger rises.
- Hide the highlights whenever water is not actively rising or the round resets.
- Retain the existing local jitter and all existing event cadence.

No `PillarCollapse`, `RoundSystem`, water level calculation, physics, damage, server positions, remotes, rewards, economy, or save logic changes.

## Product rationale

Motion communicates instability; color communicates urgency. Together they create a readable danger gradient without adding another text tutorial or changing the game’s rules. The effect is intentionally bounded to the twelve outer pillars and remains visible through ordinary geometry with `HighlightDepthMode.Occluded`.

## Validation

The guarded workflow requires exact live v1412, full-place integrity, exactly one changed script, protected-path checks, candidate size bound, postpublish byte identity, and `PRIVATE` visibility. No real Roblox client playtest is claimed.
