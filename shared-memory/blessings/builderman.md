# Builderman (EPIC)

How this blessing works, for helper bots. Game-only notes; current as of 2026-10-27 (test place). Update through a pull request when it changes.

## Ability (Q): Bridge Builder
- Cooldown: 16 s.
- What it does: Hammer a wooden bridge to the pillar you look at. In the air, a platform pops up under you.
- Server logic: `BuildermanServer`. Gameplay and balance numbers were NOT changed when the new avatar went in.

## Avatar
- New 3D avatar (made from the one approved concept, fitted onto the R6 body, 6 parts: Head, Torso, Left/Right Arm, Left/Right Leg). In the test place since **v514**.
- Look: yellow hard hat with headlamp, navy work shirt, tan suspenders, a stack of toy blocks on the chest, tool belt.
- Built as `KitRigs.Builderman`: an invisible R6 skeleton plus 6 textured skin parts welded on. The old rig, if there was one, was moved to ServerStorage (kept, not deleted).

## Animations
- Own idle, walk, run, jump (plus fall, land and tool-holding variants), uploaded as real animation assets and played by the game's Animate script; walk/run are in place and scale with move speed.
- Signature move: hammer build.

## Effects
- hammer/build effect on the cast.
- The effects added on 2026-10-27 are client-side looks only (no damage, no remotes); they clean up on death and unmorph.

## Status (as of the early morning of 2026-10-27; checks were still running)
- Real-client check still pending (published, static checks passed).
- Still off: back belt pouches repeated; one chest block reads greenish.
