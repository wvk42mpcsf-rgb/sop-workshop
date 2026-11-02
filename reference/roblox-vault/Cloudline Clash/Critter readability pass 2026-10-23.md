---
created: 2026-10-23
tags: [roblox, cloudline-clash, sky-critters, polish]
---
# Cloudline Clash: Sky Critter readability pass (2026-10-23)

Follow-up to [[Roblox/Cloudline Clash/Sky Critters 2026-10-22]]. Visual only, no gameplay change.

![[critters_before_after.jpg]]

## Problem
Most critters were pale blue, lilac or white (Nimbus, Gustling, Mossy's shell, Glimmer, Drift), so against the
Kitehaven sky (blue zenith, Atmosphere haze 205/225/255, white cloud sea) they washed out.

## What changed (merged to master as a05a763, branch `roblox-dev/critter-readability`, commit bb4a160)
- New pure module `src/shared/Logic/Critters/Palette.luau`: one saturated **main**, **accent**, **trim** and dark
  **outline** per species, plus shared eye / blush / cloud / cream / gold; four sky bands; WCAG luminance / contrast and
  HSV saturation helpers; an outline budget; an allocation-free `pickOutlines`.
- New mains: Nimbus violet, Zephyr teal + orange sails, Pip amber, Gustling coral pink, Solenne orange, Mossy green
  with a brown shell, Glimmer fawn brown, Prism koi red, Comet deep navy with a gold chest, Drift magenta.
- Comet's title changed from "the Star Fox Kit" to "the Starfall Fox Kit" so it doesn't echo a trademarked name.
- Client (`Controllers/Critters.luau`): one outline-only Highlight per critter (fill transparency 1, Occluded,
  outline transparency 0.15). Only the 12 nearest within 260 studs are on (Roblox caps active Highlights at 31).
  They're re-ranked every 0.5 s using preallocated tables. Each showcase critter also gets a soft contact-shadow disc.

## Rules the tests enforce (`tests/Critters.spec.luau`, 9 new tests)
- Every species has a palette (no spare ones), and every main has saturation of at least 0.45.
- Every main is at least ΔE00 25 from every sky band (worst case is Nimbus vs the zenith, about 27).
- Every outline has at least 3:1 contrast against every sky band and 1.8:1 against its own main, and is darker.
- Mains are at least ΔE00 15 apart (closest pair is Gustling vs Prism, about 15.3), and no two outlines are the same.
- Each Roster body is its main colour, and every non-glowing part uses its palette or a shared colour.
- Sky-like colours make up no more than 30% of any critter's volume.
- There are checks on the Highlight budget and on how `pickOutlines` picks rims (cap, range, ties, reused table).

## Results
- Tests went from 398 to 407, and `./check.sh` was ALL GREEN on the branch and again on master after the merge.
- Previews (Blender renders of the spec; they show colours only, not the rims or shadows) are in `docs/screens/`:
  `critters_before.png`, `critters_after.png` and `critters_before_after.png`. Codex sheets and renders are in `docs/critters/`.
- The lite zip at `/workspace/roblox/cloudline-clash-lite.zip` was refreshed from master. It leaves out `marketing/`, about 18 MB.
- Nothing was published or uploaded.

## Open / next
- Not checked in Studio yet. There's a checklist in CLAUDE_PROMPT.md: rim weight, no flicker, at most 12 rims, MicroProfiler.
- If rims look heavy, tune `Palette.OUTLINE.transparency`.
