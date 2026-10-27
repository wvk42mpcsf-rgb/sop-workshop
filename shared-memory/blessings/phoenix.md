# Phoenix (LEGENDARY)

How this blessing works, for helper bots. Game-only notes; current as of 2026-10-27 (test place). Update through a pull request when it changes.

## Ability (Q): Phoenix Dive
- Cooldown: 16 s.
- What it does: Burst into flames, fly to the pillar you look at and dive-bomb it: a fire blast knocks everyone near the landing away. Once a round you also rise from the ashes (rebirth blast).
- Server logic: `PhoenixServer`. Gameplay and balance numbers were NOT changed when the new avatar went in.

## Avatar
- New 3D avatar (made from the one approved concept, fitted onto the R6 body, 6 parts: Head, Torso, Left/Right Arm, Left/Right Leg). In the test place since **v514**.
- Look: flame hair, glowing ember heart in a gold wing frame on the chest, lava-crack legs, gold feather shoulders, red cape (draped closer in the refine). Normal form only; a 2-form Phoenix is planned.
- Built as `KitRigs.Phoenix`: an invisible R6 skeleton plus 6 textured skin parts welded on. The old rig, if there was one, was moved to ServerStorage (kept, not deleted).

## Animations
- Own idle, walk, run, jump (plus fall, land and tool-holding variants), uploaded as real animation assets and played by the game's Animate script; walk/run are in place and scale with move speed.
- Signature move: wing flare / rise (lifts off the ground).

## Effects
- fire effects on the dive and the rebirth.
- The effects added on 2026-10-27 are client-side looks only (no damage, no remotes); they clean up on death and unmorph.

## Status (as of the early morning of 2026-10-27; checks were still running)
- Real-client check still pending (published, static checks passed).
- Still off: none known beyond the planned second form.
