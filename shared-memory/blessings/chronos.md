# Chronos (CELESTIAL)

How this blessing works, for helper bots. Game-only notes; current as of 2026-10-27 (test place). Update through a pull request when it changes.

## Ability (Q): Temporal Stasis
- Cooldown: 25 s.
- What it does: Launch the hourglass into the sky: time freezes for everyone else for 7 s while you keep moving.
- Server logic: `TemporalStasisServer + TemporalStasisConfig`. Gameplay and balance numbers were NOT changed when the new avatar went in.

## Avatar
- New 3D avatar (made from the one approved concept, fitted onto the R6 body, 6 parts: Head, Torso, Left/Right Arm, Left/Right Leg). In the test place since **v516**.
- Look: midnight-blue and gold robe, big glowing gold clock on the chest, gold circlet, silver hair, hourglass charm at the hip; gold clock ring behind the head (the flat pale disc was deleted).
- Built as `KitRigs.Chronos`: an invisible R6 skeleton plus 6 textured skin parts welded on. The old rig, if there was one, was moved to ServerStorage (kept, not deleted).

## Animations
- Own idle, walk, run, jump (plus fall, land and tool-holding variants), uploaded as real animation assets and played by the game's Animate script; walk/run are in place and scale with move speed.
- Signature move: time-stop hand raise; the freeze hold lines up with the dial.

## Effects
- cyan clock rings off his palm; the giant sky hourglass now rises from his hip charm (the new model has no back hourglass). Stasis code untouched.
- The effects added on 2026-10-27 are client-side looks only (no damage, no remotes); they clean up on death and unmorph.

## Status (as of the early morning of 2026-10-27; checks were still running)
- Real-client check still pending (published, static checks passed).
- Still off: a few small white shards on the inner edge of the head ring; small slit at the hip.
