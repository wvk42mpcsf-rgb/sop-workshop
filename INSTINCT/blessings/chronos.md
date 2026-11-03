# Chronos

| | |
|---|---|
| Rarity | **CELESTIAL** (0.05 % per roll) |
| Ability (Q) | **Temporal Stasis** |
| Cooldown | 25 s |
| Walk / jump bonus, mass | +6 / +18, 0.55 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | TemporalStasisServer, TemporalStasisConfig, TemporalStasis (client), SOPWorldClock |
| Avatar rig | `ServerStorage.KitRigs["Chronos"]` |
| Roll cutscene | Part 1 approved and live. Part 2 waiting on the owner. |

**Catalog text (players see this):** Master of time itself. Bends moments to his will.

**Ability text (from `KitAbilities`):** Launch your hourglass into the sky: time freezes for everyone else for 7 s while you keep moving.

## How it works

Press Q for **Temporal Stasis**: he launches his hourglass into the sky and time freezes for everyone else for **7 s** while he keeps moving; the round clock freezes too. Built to the owner's spec (v391–v400), single hourglass since Oct 28. Server `TemporalStasisServer`, numbers in `TemporalStasisConfig`, the clock in `SOPWorldClock`. Other abilities (Hot Potato's fuse, Seraph's flight) pause during the freeze.

## Avatar status (v567)

Locked-method avatar: a **wizard/mage**, less armour, cyan/blue hourglass theme, **hourglass on his back** (`HourglassBackBling`). Halo disc removed (v516), leg slivers removed (v546), iris smear and head slivers fixed (v547). Torso + head re-baked (v552) and **checked in the real client at full and lowest quality**.

## Known issues

None open that the owner has asked to fix. The hourglass position is approved (not a bug).

## What the owner approved

**Cutscene Part 1** ("this is cool asf"), the owner's favourite: eye, clock-dial burst, hourglass vortex, serif text, built in game (v485–v486). Cyan/hourglass VFX theme.

## What the owner rejected (do not bring back)

A gold / red-gold Chronos; heavy armour; one lone hourglass at the end of a cutscene; glass hourglasses (sand on the screen instead).

## Open work

**Cutscene Part 2 waits on the owner's plot.** Do not invent it. Every-blessing bug sweep (freeze interactions with every other ability).

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
