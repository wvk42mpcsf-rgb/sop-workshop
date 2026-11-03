# Builderman

| | |
|---|---|
| Rarity | **EPIC** (4 % per roll) |
| Ability (Q) | **Bridge Builder** |
| Cooldown | 16 s |
| Walk / jump bonus, mass | +1 / +7, 0.95 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | BuildermanServer, BuildermanClient |
| Avatar rig | `ServerStorage.KitRigs["Builderman"]` |
| Roll cutscene | None (Epic). |

**Catalog text (players see this):** Hammers a bridge across the gap to the pillar you look at. Catches you with a platform when you fall.

**Ability text (from `KitAbilities`):** Hammer a wooden bridge to the pillar you look at. In the air, a platform pops up under you.

## How it works

Look at a pillar and press Q for **Bridge Builder**: hammers a bridge across the gap to it. Also catches you with a platform when you fall.

## Avatar status (v567)

Locked-method avatar (Oct 28, v538). Fixes: white teeth, neck strip removed, idle wave no longer clips the head (v546); eyes, smile and the see-through gap under the jaw (v547); torso re-baked (v553) and black gaps filled (v557).

## Known issues

Not yet checked in a real client since the v553–v557 re-bakes (they were checked in renders only); check at full and lowest graphics.

## What the owner approved

Avatar fixes he asked for on Oct 29.

## What the owner rejected (do not bring back)

—

## Open work

**His ability waits on the owner.** Do not change Bridge Builder until the owner says what he wants. Real-client check of the re-bake.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
