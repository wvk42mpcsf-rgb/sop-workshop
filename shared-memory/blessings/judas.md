# Judas (LEGENDARY)

How this blessing works, for helper bots. Game-only notes; current as of 2026-10-27 (test place). Update through a pull request when it changes.

## Ability (Q): Betrayal
- Cooldown: 14 s.
- What it does: Mark the player you aim at, melt into shadow and step out right behind them for a backstab that shoves them forward. Reaches the next pillar. Cooldown is refunded if the target dies, falls or leaves during the mark.
- Server logic: `JudasServer`. Gameplay and balance numbers were NOT changed when the new avatar went in.

## Avatar
- New 3D avatar (made from the one approved concept, fitted onto the R6 body, 6 parts: Head, Torso, Left/Right Arm, Left/Right Leg). In the test place since **v513**.
- Look: crimson hood with a silver coin medallion on the chest.
- Built as `KitRigs.Judas`: an invisible R6 skeleton plus 6 textured skin parts welded on. The old rig, if there was one, was moved to ServerStorage (kept, not deleted).

## Animations
- Own idle, walk, run, jump (plus fall, land and tool-holding variants), uploaded as real animation assets and played by the game's Animate script; walk/run are in place and scale with move speed.
- Signature move: cloak + coin flip, ending before the stab.

## Effects
- a coin flick on the mark, plus the existing coins and shadow burst.
- The effects added on 2026-10-27 are client-side looks only (no damage, no remotes); they clean up on death and unmorph.

## Status (as of the early morning of 2026-10-27; checks were still running)
- PASS in a real client (textured, animates, ability + effects fire).
- Still off: the coin-flick effect is small; hard to see at a distance.
