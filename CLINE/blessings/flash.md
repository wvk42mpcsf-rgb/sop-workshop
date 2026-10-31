# Flash

| | |
|---|---|
| Rarity | **COMMON** (20 % per roll) |
| Ability (Q) | **Lightning Cloak** |
| Cooldown | 16 s |
| Walk / jump bonus, mass | +9 / +0, 0.55 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | FlashServer, FlashClient |
| Avatar rig | `ServerStorage.KitRigs["Flash"]` |
| Roll cutscene | None (Common). |

**Catalog text (players see this):** A lightning bolt strikes and she vanishes, leaving only a black outline afterglow.

**Ability text (from `KitAbilities`):** A lightning bolt strikes you and you vanish for 5 s, running 1.5x faster. Only a black outline afterglow gives you away.

## How it works

Press Q: a lightning bolt strikes and she vanishes for a moment, leaving a black outline afterglow (Lightning Cloak, reworked Oct 28).

## Avatar status (v567)

Locked-method avatar (v529). Sole textures fixed to gold (v546); black chips at hair-strand tips filled (v549). **Not re-baked**: re-sampling her sharp face lost detail, so the original texture layout stays.

## Known issues

Her original texture layout is fragmented, so check her at lowest graphics for colour bleeding.

## What the owner approved

Avatar fixes the owner asked for on Oct 29 (black soles → gold).

## What the owner rejected (do not bring back)

Re-baking her face (it lost detail; kept the original).

## Open work

Low-graphics real-client check. Every-blessing bug sweep.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
