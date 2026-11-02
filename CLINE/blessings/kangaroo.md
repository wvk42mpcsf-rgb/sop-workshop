# Kangaroo

| | |
|---|---|
| Rarity | **COMMON** (20 % per roll) |
| Ability (Q) | **Kangaroo Bound** |
| Cooldown | 10 s |
| Walk / jump bonus, mass | +2 / +25, 0.7 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | KangarooServer, KangarooClient, KangarooLookPreload |
| Avatar rig | `ServerStorage.KitRigs["Kangaroo"]` |
| Roll cutscene | None (Common). |

**Catalog text (players see this):** Bounds across the gap to the pillar you look at and lands with a stomp that knocks everyone nearby away.

**Ability text (from `KitAbilities`):** Bound across the gap to the pillar you look at and land with a stomp that knocks everyone nearby away. Works in the air too.

## How it works

Look at a pillar and press Q: she bounds across the gap to it and lands with a stomp that knocks nearby players away. Since v539 she can reach the middle pillar and jump back from it.

## Avatar status (v567)

Older avatar (made before the locked method), one of the owner's quality-bar models ("Kangaroo is good"). Leave the look alone.

## Known issues

None open that the owner has asked to fix.

## What the owner approved

The avatar; Kangaroo Bound reaching to/from the middle pillar (v539).

## What the owner rejected (do not bring back)

—

## Open work

Part of the every-blessing bug sweep (priority 3): bound near pillar edges, onto collapsing pillars, during Chronos's freeze, on phone.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
