# Berserker (MYTHICAL)

How this blessing works, for helper bots. Game-only notes; current as of 2026-10-27 (test place). Update through a pull request when it changes.

## Ability (Q): Rage
- Cooldown: 18 s.
- What it does: Roar, leap at the nearest enemy and slam them away, then rage for 4 s: faster, and anyone you charge into gets knocked flying.
- Server logic: `BerserkerRageServer`. Gameplay and balance numbers were NOT changed when the new avatar went in.

## Avatar
- New 3D avatar (made from the one approved concept, fitted onto the R6 body, 6 parts: Head, Torso, Left/Right Arm, Left/Right Leg). In the test place since **v515**.
- Look: horned iron helmet, wild red hair, a glowing heart-monitor heart on the chest (ties to his cutscene), fur trim, rune bracers, fur boots.
- Built as `KitRigs.Berserker`: an invisible R6 skeleton plus 6 textured skin parts welded on. The old rig, if there was one, was moved to ServerStorage (kept, not deleted).

## Animations
- Own idle, walk, run, jump (plus fall, land and tool-holding variants), uploaded as real animation assets and played by the game's Animate script; walk/run are in place and scale with move speed.
- Signature move: heavy rage roar.

## Effects
- rage effects on the roar.
- The effects added on 2026-10-27 are client-side looks only (no damage, no remotes); they clean up on death and unmorph.

## Status (as of the early morning of 2026-10-27; checks were still running)
- Real-client check still pending (published, static checks passed).
- Still off: none known.
