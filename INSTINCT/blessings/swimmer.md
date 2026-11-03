# Swimmer

| | |
|---|---|
| Rarity | **RARE** (8 % per roll) |
| Ability (Q) | **Water Dash** |
| Cooldown | 24 s |
| Walk / jump bonus, mass | +3 / +6, 0.9 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | SwimmerDashServer, SwimmerDashClient, SwimmerDashGui, SwimmerSwimFX; water meter in WaterImmune + WaterDeath |
| Avatar rig | `ServerStorage.KitRigs["Swimmer"]` |
| Roll cutscene | None (Rare). |

**Catalog text (players see this):** Born in the deep. Survives 5 s in water, swims fast.

**Ability text (from `KitAbilities`):** In the water: dash forward through the sea, then burst out in a geyser and launch high into the air. Steer onto a pillar!

## How it works

Passive: survives 5 s in the water and swims fast (water meter in `WaterImmune` / `WaterDeath`). In the water, Q (an on-screen button that only appears while she is in the water, on every device) does **Water Dash**: a corkscrew dash that launches her up out of the sea in a physics arc, high enough to land back on a pillar. Cooldown 24 s (the owner set it; the number lives in one place in `KitAbilities`).

## Avatar status (v567)

Older avatar, part of the quality bar (her compact bun is the hair example). Headless bug fixed v520.

## Known issues

None open that the owner has asked to fix.

## What the owner approved

Water Dash as a physics launch (v522, he hated the earlier teleport-to-pillar), see-through tube fix (v525), cooldown 24 s (v526). **Launch height stays as it is** ("don't fix the height").

## What the owner rejected (do not bring back)

Turning the dash into surfing; changing the launch height; a pillar teleport.

## Open work

Every-blessing bug sweep. **Not bugs (never report):** no countdown on her water time, her hair and back print, holding an item while swimming.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
