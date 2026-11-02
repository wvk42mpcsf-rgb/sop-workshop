# Necromancer (MYTHICAL)

How this blessing works, for helper bots. Game-only notes; current as of 2026-10-27 (test place). Update through a pull request when it changes.

## Ability (Q): Raise Dead
- Cooldown: 16 s.
- What it does: Raise a skeleton from the ground; it leaps across the gaps to hunt the nearest enemy. One more rises for every death.
- Server logic: `Necromancer (server script)`. Gameplay and balance numbers were NOT changed when the new avatar went in.

## Avatar
- New 3D avatar (made from the one approved concept, fitted onto the R6 body, 6 parts: Head, Torso, Left/Right Arm, Left/Right Leg). In the test place since **v513**.
- Look: crown, purple hood, bone ribcage with a skull clasp, fur shoulders with skulls, skeleton face; plain purple cape back.
- Built as `KitRigs.Necromancer`: an invisible R6 skeleton plus 6 textured skin parts welded on. The old rig, if there was one, was moved to ServerStorage (kept, not deleted).

## Animations
- Own idle, walk, run, jump (plus fall, land and tool-holding variants), uploaded as real animation assets and played by the game's Animate script; walk/run are in place and scale with move speed.
- Signature move: summon arm-raise.

## Effects
- a green summoning circle with a purple ring and wisps under the rising skeleton.
- The effects added on 2026-10-27 are client-side looks only (no damage, no remotes); they clean up on death and unmorph.

## Status (as of the early morning of 2026-10-27; checks were still running)
- PASS in a real client (textured, animates, ability + effects fire).
- Still off: none known.
