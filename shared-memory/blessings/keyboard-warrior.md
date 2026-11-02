# Keyboard Warrior (LEGENDARY)

How this blessing works, for helper bots. Game-only notes; current as of 2026-10-27 (test place). Update through a pull request when it changes.

## Ability (Q): CAPS LOCK
- Cooldown: 14 s.
- What it does: Slam the keyboard and fire a giant CAPS LOCK key at the enemy you aim at. Air-walking on keycaps stays passive.
- Server logic: `KeyboardWarriorServer`. Gameplay and balance numbers were NOT changed when the new avatar went in.

## Avatar
- New 3D avatar (made from the one approved concept, fitted onto the R6 body, 6 parts: Head, Torso, Left/Right Arm, Left/Right Leg). In the test place since **v513**.
- Look: giant red keycap on the chest, keycap armour, headset, charcoal back.
- Built as `KitRigs.Keyboard Warrior`: an invisible R6 skeleton plus 6 textured skin parts welded on. The old rig, if there was one, was moved to ServerStorage (kept, not deleted).

## Animations
- Own idle, walk, run, jump (plus fall, land and tool-holding variants), uploaded as real animation assets and played by the game's Animate script; walk/run are in place and scale with move speed.
- Signature move: two-handed keyboard smash.

## Effects
- three keycap bursts on the smash, plus the existing key launch and sparks.
- The effects added on 2026-10-27 are client-side looks only (no damage, no remotes); they clean up on death and unmorph.

## Status (as of the early morning of 2026-10-27; checks were still running)
- PASS in a real client (textured, animates, ability + effects fire).
- Still off: plain back (a small back detail was a nice-to-have, not done).
