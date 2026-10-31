# Seraph

| | |
|---|---|
| Rarity | **CELESTIAL** (0.05 % per roll) |
| Ability (Q) | **Glide** |
| Cooldown | 15 s |
| Walk / jump bonus, mass | +7 / +26, 0.5 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | KitAbilityHandler (doGlide), Flight + R6FlightPose (character scripts), SeraphSkirtSway, SeraphWingFlap |
| Avatar rig | `ServerStorage.KitRigs["Seraph"]` |
| Roll cutscene | An older version is in game. New cutscene work waits on a reference/plot from the owner. |

**Catalog text (players see this):** Angelic radiance. The rarest blessing — blessed with divine power.

**Ability text (from `KitAbilities`):** Slow your fall for a while.

## How it works

Press Q for **Glide**: slows her fall for 4 s so she can float across gaps (`KitAbilityHandler` doGlide, plus character scripts `Flight`, `R6FlightPose`, `SeraphSkirtSway`, `SeraphWingFlap`). Being frozen (Chronos) stops her flight.

## Avatar status (v567)

Locked-method avatar (v514): **tan skin, gold hair**, white angelic wings, halo as an in-game effect. Dark-grey patches cleaned (v548). **Not re-baked.** Real-client check of the latest fixes was not completed.

## Known issues

Real-client look not confirmed since v546–v548 (renders only).

**Word check:** the catalog text players see says "blessed with divine power", which breaks the owner's "never power" rule. Report it to the owner with a suggested replacement line and fix it only after his yes (`ReplicatedStorage.BlessingCatalog`).

## What the owner approved

Tan skin + gold hair (checked in the real client v518).

## What the owner rejected (do not bring back)

**White skin or silver hair.** A halo baked into the concept (became a flat disc).

## Open work

Real-client check at full and lowest graphics. Every-blessing bug sweep.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
