# Web Shooter (EPIC)

How this blessing works, for helper bots. Game-only notes; current as of 2026-10-27 (test place). Update through a pull request when it changes.

## Ability (Q): Web Zip
- Cooldown: 15 s.
- What it does: Shoot a web at the pillar you look at and get yanked across the gap. Saves you when you fall off.
- Server logic: `WebShooterServer`. Gameplay and balance numbers were NOT changed when the new avatar went in.

## Avatar
- New 3D avatar (made from the one approved concept, fitted onto the R6 body, 6 parts: Head, Torso, Left/Right Arm, Left/Right Leg). In the test place since **v514**.
- Look: black/purple hoodie, big glowing violet web on the chest, silver wrist shooters.
- Built as `KitRigs.Web Shooter`: an invisible R6 skeleton plus 6 textured skin parts welded on. The old rig, if there was one, was moved to ServerStorage (kept, not deleted).

## Animations
- Own idle, walk, run, jump (plus fall, land and tool-holding variants), uploaded as real animation assets and played by the game's Animate script; walk/run are in place and scale with move speed.
- Signature move: web shot, ending at the yank.

## Effects
- web-shot effect on the cast.
- The effects added on 2026-10-27 are client-side looks only (no damage, no remotes); they clean up on death and unmorph.

## Status (as of the early morning of 2026-10-27; checks were still running)
- Real-client check still pending (published, static checks passed).
- Still off: hair tips spikier than the chunky-hair rule.
