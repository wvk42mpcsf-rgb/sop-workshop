# Infinity

| | |
|---|---|
| Rarity | **MYTHICAL** (0.3 % per roll) |
| Ability (Q) | **Hollow Singularity** |
| Cooldown | 18 s |
| Walk / jump bonus, mass | +2 / +12, 0.7 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | InfinitySingularityServer, InfinitySingularityConfig, InfinitySingularity (client) |
| Avatar rig | `ServerStorage.KitRigs["Infinity"]` |
| Roll cutscene | Yes, the original (in the locked `SOPRollCutscene` scripts). Approved. |

**Catalog text (players see this):** Boundless energy. Power that never runs out.

**Ability text (from `KitAbilities`):** Hold to hover and charge an orb, let go to fire it. Getting hit cancels it.

## How it works

Hold Q to hover and charge an orb, let go to fire it (**Hollow Singularity**, built to the owner's spec in v389). Getting hit cancels it. Server `InfinitySingularityServer`, numbers in `InfinitySingularityConfig`.

## Avatar status (v567)

Older avatar, **one of the owner's two favourites** (with Sloth): layered bevelled armour, galaxy texture, custom animations. Leave the look alone.

## Known issues

None open that the owner has asked to fix.

**Word check:** the catalog text players see says "Power that never runs out", which breaks the owner's "never power" rule. Report it to the owner with a suggested replacement line and fix it only after his yes (`ReplicatedStorage.BlessingCatalog`).

## What the owner approved

The avatar, the ability, and the **Infinity roll cutscene** (the first one built; a reference the owner points to).

## What the owner rejected (do not bring back)

—

## Open work

Every-blessing bug sweep.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
