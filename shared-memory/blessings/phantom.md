# Phantom (EPIC)

How this blessing works, for helper bots. Game-only notes; current as of 2026-10-27 (test place). Update through a pull request when it changes.

## Ability (Q): Phase Walk
- Cooldown: 16 s.
- What it does: Turn invisible and weightless for 4 s, walk across thin air to the next pillar, then BOO! everyone near you away. Press again to BOO early.
- Server logic: `PhantomServer`. Gameplay and balance numbers were NOT changed when the new avatar went in.

## Avatar
- New 3D avatar (made from the one approved concept, fitted onto the R6 body, 6 parts: Head, Torso, Left/Right Arm, Left/Right Leg). In the test place since **v512**.
- Look: girl ghost in a pale cloak with a moon emblem at the neck; clean back (the busy back emblem was rejected).
- Built as `KitRigs.Phantom`: an invisible R6 skeleton plus 6 textured skin parts welded on. The old rig, if there was one, was moved to ServerStorage (kept, not deleted).

## Animations
- Own idle, walk, run, jump (plus fall, land and tool-holding variants), uploaded as real animation assets and played by the game's Animate script; walk/run are in place and scale with move speed.
- Signature move: cloak swirl as she vanishes, then a sneaky crouch + shush when she reappears.

## Effects
- a ghost afterimage of her body where she vanishes, pale wisps, a violet wisp burst on reappear; the existing violet cloud, rings and BOO dome are kept.
- The effects added on 2026-10-27 are client-side looks only (no damage, no remotes); they clean up on death and unmorph.

## Status (as of the early morning of 2026-10-27; checks were still running)
- PASS in a real client (textured, animates, ability + effects fire).
- Still off: other players' view of the afterimage not checked yet (one client).
