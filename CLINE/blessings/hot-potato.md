# Hot Potato

| | |
|---|---|
| Rarity | **RARE** (8 % per roll) |
| Ability (Q) | **Bomb Pass** |
| Cooldown | 16 s |
| Walk / jump bonus, mass | +1 / +4, 1.3 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | HotPotatoServer, HotPotatoClient, HotPotatoFX, HotPotatoHUD |
| Avatar rig | `ServerStorage.KitRigs["Hot Potato"]` |
| Roll cutscene | None (Rare). |

**Catalog text (players see this):** Tick tock... pass the heat or get burned. Explosive chaos.

**Ability text (from `KitAbilities`):** Throw a ticking bomb at the nearest player within 15 studs. They pass it on by running into someone, and whoever holds it when the 8 s fuse runs out gets blasted away!

## How it works

Press Q for **Bomb Pass**: throws a ticking bomb at the nearest player within 15 studs. They pass it on by running into someone; whoever holds it when the 8 s fuse runs out is blasted away. Kill credit to the passer. No one in range → "No one in range!" toast and the cooldown is refunded. Works on bots, pauses during Chronos's freeze.

## Avatar status (v567)

Locked-method avatar (v515) with hyper idle/walk/run/jump animations and a 3x self-bonk signature on his throw (v517); back flames refined.

## Known issues

**The throw, the self-bonk and the fire burst have never been seen in a real game**, because every test had nobody within 15 studs. Earlier sweeps noted a returned bomb could not be re-thrown while on cooldown.

## What the owner approved

Bomb Pass design (one press, 15 studs, 8 s fuse).

## What the owner rejected (do not bring back)

—

## Open work

**Needs a second player to test** (a second test account or a real player standing within 15 studs). Ask the owner to join, or test with two clients. "No one in range!" is not a bug.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
