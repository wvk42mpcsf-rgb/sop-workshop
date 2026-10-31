# Tank

| | |
|---|---|
| Rarity | **COMMON** (20 % per roll) |
| Ability (Q) | **Belly Flop** |
| Cooldown | 16 s |
| Walk / jump bonus, mass | -3 / -4, 2.2 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | KitAbilityHandler (doBellyFlop), TankAim, BellyFlopFeel; remotes BellyFlopCast / BellyFlopImpact |
| Avatar rig | `ServerStorage.KitRigs["Tank"]` |
| Roll cutscene | None (Common). |

**Catalog text (players see this):** Hold to aim a huge Belly Flop across the gap! Takes 50% less knockback.

**Ability text (from `KitAbilities`):** Hold to aim, let go to belly flop up to 100 studs, right across the gap: knocks everyone where you land back.

## How it works

Hold Q to aim a huge Belly Flop across the gap, release to launch; the impact shoves players. Passive: takes 50 % less knockback (mass 2.2).

## Avatar status (v567)

Older avatar, an owner favourite: "very simple but great" (belly, rope belt, topknot). Proof that simple and clean wins. Leave the look alone.

## Known issues

None open that the owner has asked to fix.

## What the owner approved

The avatar; Belly Flop (Oct 20).

## What the owner rejected (do not bring back)

—

## Open work

Every-blessing bug sweep.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
