# Flash (COMMON)

How this blessing works, for helper bots. Game-only notes; current as of 2026-10-27 (test place). Update through a pull request when it changes.

## Ability (Q): Lightning Dash
- Cooldown: 12 s.
- What it does: Dash in a lightning blur to the pillar you look at, right across the gap. Anyone you blur past or land next to gets blasted aside.
- Server logic: `FlashServer`. Gameplay and balance numbers were NOT changed when the new avatar went in.

## Avatar
- New 3D avatar (made from the one approved concept, fitted onto the R6 body, 6 parts: Head, Torso, Left/Right Arm, Left/Right Leg). In the test place since **v513**.
- Look: navy track jacket with a big yellow bolt, yellow scarf, platinum ponytail.
- Built as `KitRigs.Flash`: an invisible R6 skeleton plus 6 textured skin parts welded on. The old rig, if there was one, was moved to ServerStorage (kept, not deleted).

## Animations
- Own idle, walk, run, jump (plus fall, land and tool-holding variants), uploaded as real animation assets and played by the game's Animate script; walk/run are in place and scale with move speed.
- Signature move: springy dash pose, then a skid on arrival.

## Effects
- yellow/cyan lightning afterimages along the dash.
- The effects added on 2026-10-27 are client-side looks only (no damage, no remotes); they clean up on death and unmorph.

## Status (as of the early morning of 2026-10-27; checks were still running)
- PASS in a real client (textured, animates, ability + effects fire).
- Still off: plain back (a small back bolt was a nice-to-have, not done).
