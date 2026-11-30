# Survive On Pillars — In-Round HUD Cleanup Plan

Status: design/audit only; no Roblox publish from this pass.

## Problem observed

The in-round experience currently has several overlapping client surfaces: RoundUI, action HUD, backpack/hotbar, kit ability UI, swimmer dash controls, crosshair, and contextual effect layers. Text-heavy cards and duplicated status surfaces compete with the play space. The live RoundUI source is also ahead of the repository export, so patches must target exact live anchors and fail closed when they differ.

## Direction

Use a single visual hierarchy during gameplay:

1. **World first:** pillars, water, player silhouettes, and danger motion must remain unobstructed.
2. **One compact round-state signal:** a small icon-led state marker, not a paragraph banner.
3. **One hazard signal:** water/danger uses color, pulse, edge motion, and one large readable symbol; text is optional and short.
4. **Action controls only when actionable:** touch buttons and ability UI appear only when the player can use them.
5. **Elimination feedback is a short visual beat:** use one image/icon plus placement/time only if necessary; never add a persistent card.
6. **Lobby surfaces stay lobby-only:** do not let daily rewards, inventory, battle pass, shop, or other menu surfaces occupy the round view.

## Candidate cleanup targets (not yet changed)

- Reduce or suppress nonessential RoundUI elements during active movement.
- Consolidate timer/alive/water information into one compact visual cluster.
- Replace repeated center text popups with icon-led animation and color-coded motion.
- Audit contextual HUD layers for duplicate controls on touch devices.
- Keep Shop GUI untouched and preserve all locked systems.

## Visual assets prepared

The `assets/ui/` folder contains four transparent cue illustrations for future Roblox image upload/integration:

- `visual-cue-water-rise.png`
- `visual-cue-danger.png`
- `visual-cue-safe-pillar.png`
- `visual-cue-victory.png`

These are source assets only. They are not yet Roblox asset IDs and are not yet referenced by live code.

## Safety boundary

Do not change economy, purchases, saves, rewards, odds, pity, server gameplay rules, movement, collision, respawns, damage, water pacing, outcome resolution, or locked scripts. Every implementation pass must remain one active client surface at a time, exact-scope guarded, reversible, and privately published only after validation.
