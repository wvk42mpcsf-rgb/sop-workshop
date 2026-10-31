# Berserker

| | |
|---|---|
| Rarity | **MYTHICAL** (0.3 % per roll) |
| Ability (Q) | **Rage** |
| Cooldown | 30 s |
| Walk / jump bonus, mass | +3 / +6, 1.15 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | BerserkerRageServer |
| Avatar rig | `ServerStorage.KitRigs["Berserker"]` |
| Roll cutscene | An older version is in game. New cutscene work waits on a reference/plot from the owner. |

**Catalog text (players see this):** A furious brawler. Rages for 10 s: twice as fast, twice the jump, half the knockback.

**Ability text (from `KitAbilities`):** Roar and RAGE for 10 s: twice as fast, jump twice as high and take half the knockback. The 30 s cooldown counts down while you rage.

## How it works

Press Q for **Rage**: roar and rage for 10 s: twice as fast, twice the jump, half the knockback. The 30 s cooldown counts down while raging. Rebuilt to the owner's spec on Oct 27 (v527; it used to be roar + leap + slam). Server: `BerserkerRageServer`.

## Avatar status (v567)

Locked-method avatar (v515, redone Oct 28). Body texture chips filled (v550); head re-baked (v553).

## Known issues

Not yet checked in a real client since the v553–v557 re-bakes (they were checked in renders only); check at full and lowest graphics.

## What the owner approved

Rage rework (Oct 28). The Berserker v2 video's lighting and camera work ("I love the quality and lighting and the camerawork").

## What the owner rejected (do not bring back)

The old hand-built Berserker (in `ServerStorage.SOPv515_Removed`).

## Open work

Real-client check of the head re-bake. Every-blessing bug sweep.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
