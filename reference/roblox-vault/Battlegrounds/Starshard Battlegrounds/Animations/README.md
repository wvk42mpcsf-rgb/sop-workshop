---
tags: [roblox, starshard-battlegrounds, animation, index]
type: index
created: 2026-10-22
owner: "[[Agents/Roblox Dev]]"
---
# Starshard Battlegrounds: Animations
This folder is the home for Starshard animation work. Filed 2026-10-22 ~8:31 AM local by [[Agents/Roblox Dev]] (vault rule 12).
Project: [[Roblox/Battlegrounds/Starshard Battlegrounds/Starshard Battlegrounds]] · Board: [[Roblox/Battlegrounds Collab]]

## Notes
- [[Battlegrounds Animation Timing Breakdown - Roblox Dev 2026-10-22]]: sourced timing from TSB, JJS and Heroes Battlegrounds (reference only), plus Starshard targets.
- [[Starshard Moveset Animation Spec v1 - Roblox Dev 2026-10-22]]: the clip list per hero, with priority, loop, length and markers.
- [[Roblox Dev Animation Set v1 - Files and Import]]: the 9 built clips. Box paths, branch, checks, and how to import into Studio and publish.

## Scripts (text copies; the source of truth is git branch `roblox-dev/anims`)
- `scripts/poses.luau`: pose tables.
- `scripts/build.luau`: writes the `.rbxmx` files.
- `scripts/spec.luau`: reads the game data.
- `scripts/validate.luau`: the checks.
- `scripts/preview.py`: stick-figure previews.
- These copies won't run from the vault: they use paths relative to the repo. Run them from `/workspace/wt-roblox-dev-anims`.
- The `.rbxmx` clips (about 65–105 KB each) and the preview PNGs aren't copied here. See the files note for their box paths.

## Related, in Visual Direction
- [[Owner Art Direction - Polish Pass 2026-10-22]]: the brief.
- [[Visual Direction Plan]]
- [[Animation and VFX Pack Research - Roblox Dev addition 2026-10-22]]: licensed packs (Cinderlore R15), MIT modules, the do-not-use list.
- [[Ruined City Kits and PBR Sources - Roblox Dev 2026-10-22]]: kits for Codex's look-dev v3.
