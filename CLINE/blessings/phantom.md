# Phantom

| | |
|---|---|
| Rarity | **EPIC** (4 % per roll) |
| Ability (Q) | **Phase Walk** |
| Cooldown | 16 s |
| Walk / jump bonus, mass | +5 / +8, 0.6 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | PhantomServer, PhantomClient |
| Avatar rig | `ServerStorage.KitRigs["Phantom"]` |
| Roll cutscene | None (Epic). |

**Catalog text (players see this):** Phase Walk: go invisible and float across the gap, then BOO! everyone near you away.

**Ability text (from `KitAbilities`):** Turn invisible and weightless for 4 s and walk across thin air to the next pillar, then BOO! everyone near you away. Press again to BOO early.

## How it works

Press Q for **Phase Walk**: goes invisible and floats across the gap, then BOO! knocks everyone near her away. Ghost afterimage effect.

## Avatar status (v567)

**The first avatar made by the locked method** (v512), approved, with her own 12 animations and a signature move in Phase Walk. Part of the quality bar. Cape emblem moved to a neck moon (small texture fix).

## Known issues

None open that the owner has asked to fix.

## What the owner approved

The avatar and the method that made it (now locked for all avatars).

## What the owner rejected (do not bring back)

The older hand-built Phantom (kept in `ServerStorage.SOPv512_Removed`).

## Open work

Every-blessing bug sweep.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
