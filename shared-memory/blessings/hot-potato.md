# Hot Potato (RARE)

How this blessing works, for helper bots. Game-only notes; current as of 2026-10-27 (test place). Update through a pull request when it changes.

## Ability (Q): Bomb Pass
- Cooldown: 16 s.
- What it does: Throw a ticking bomb at the nearest player within 15 studs. They pass it on by running into someone; whoever holds it when the 8 s fuse runs out gets blasted away.
- Server logic: `HotPotatoServer`. Gameplay and balance numbers were NOT changed when the new avatar went in.

## Avatar
- New 3D avatar (made from the one approved concept, fitted onto the R6 body, 6 parts: Head, Torso, Left/Right Arm, Left/Right Leg). In the test place since **v515**.
- Look: orange hoodie with a cheeky lit potato-bomb on the chest, flame sleeves (and flames on the back after the refine), red oven mitts, cargo shorts, ginger hair.
- Built as `KitRigs.Hot Potato`: an invisible R6 skeleton plus 6 textured skin parts welded on. The old rig, if there was one, was moved to ServerStorage (kept, not deleted).

## Animations
- Own idle, walk, run, jump (plus fall, land and tool-holding variants), uploaded as real animation assets and played by the game's Animate script; walk/run are in place and scale with move speed.
- Signature move: the throw (on his own avatar).

## Effects
- bomb/flame effects on the throw.
- The effects added on 2026-10-27 are client-side looks only (no damage, no remotes); they clean up on death and unmorph.

## Status (as of the early morning of 2026-10-27; checks were still running)
- Real-client check still pending (published, static checks passed).
- Still off: other blessings still use the old throw animation if they ever get the bomb throw.
