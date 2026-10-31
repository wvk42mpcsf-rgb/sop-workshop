# Judas

| | |
|---|---|
| Rarity | **LEGENDARY** (1 % per roll) |
| Ability (Q) | **Thirty Pieces** |
| Cooldown | 14 s |
| Walk / jump bonus, mass | +4 / +8, 0.7 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | JudasServer, JudasClient |
| Avatar rig | `ServerStorage.KitRigs["Judas"]` |
| Roll cutscene | An older version is in game. A new one waits on the owner's reference. |

**Catalog text (players see this):** Flicks a gold 30 coin that never misses, then steps out right behind them.

**Ability text (from `KitAbilities`):** Flick your gold 30 coin: it auto-aims and never misses anyone in range. When it lands you vanish, leaving a pile of gold, and step out right behind them for a backstab.

## How it works

Press Q for **Thirty Pieces**: flicks a gold 30 coin that never misses, then steps out right behind the target. No valid target → no fire, cooldown refunded. Coin props in `ServerStorage.SOPJudasAssets`.

## Avatar status (v567)

Locked-method avatar (v531). Gold smears around the eye and mouth removed (v547); head, torso and right leg re-baked (v553), black gaps filled (v557).

## Known issues

Not yet checked in a real client since the v553–v557 re-bakes (they were checked in renders only); check at full and lowest graphics. An early note flagged his scarf shape as looking like a dagger.

## What the owner approved

Thirty Pieces rework (Oct 28).

## What the owner rejected (do not bring back)

The motion-graphics Judas v3 cutscene ("rlly bad") and the older Judas cutscene series.

## Open work

**The owner was going to send a reference picture for Judas; it never arrived.** Ask for it before changing Judas's look or his cutscene. Real-client check of the re-bake.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
