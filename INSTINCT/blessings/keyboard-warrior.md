# Keyboard Warrior

| | |
|---|---|
| Rarity | **LEGENDARY** (1 % per roll) |
| Ability (Q) | **CAPS LOCK** |
| Cooldown | 14 s |
| Walk / jump bonus, mass | +3 / +8, 0.85 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | KeyboardWarriorServer, KeyboardWarriorClient; passive keycap air-walk in AirWalk (module) |
| Avatar rig | `ServerStorage.KitRigs["Keyboard Warrior"]` |
| Roll cutscene | Yes, v7 approved (a bar for all cutscenes). |

**Catalog text (players see this):** Fires a giant CAPS LOCK key at the enemy you aim at. Walks on keys across thin air.

**Ability text (from `KitAbilities`):** Slam your keyboard and fire a giant CAPS LOCK key at the enemy you aim at. Air-walk on keycaps is still yours.

## How it works

Aim at an enemy and press Q for **CAPS LOCK**: fires a giant CAPS LOCK key at them. Passive: walks on keycaps across thin air (`AirWalk` module).

## Avatar status (v567)

Locked-method avatar (Oct 28, v538) with an LED keyboard on his back. Face smears fixed (v547); head re-baked (v556) and black gaps filled (v557).

## Known issues

Not yet checked in a real client since the v553–v557 re-bakes (they were checked in renders only); check at full and lowest graphics.

## What the owner approved

**Cutscene v7** ("let's publish it as the cutscene for Keyboard Warrior"): one of the owner's two favourite cutscenes.

## What the owner rejected (do not bring back)

Earlier cutscene versions.

## Open work

**His ability waits on the owner.** Do not change CAPS LOCK until the owner says what he wants. Real-client check of the re-bake.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
