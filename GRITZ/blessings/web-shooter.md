# Web Shooter

| | |
|---|---|
| Rarity | **EPIC** (4 % per roll) |
| Ability (Q) | **Web Swing** |
| Cooldown | 6 s |
| Walk / jump bonus, mass | +4 / +16, 0.7 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | WebShooterServer, WebShooterClient |
| Avatar rig | `ServerStorage.KitRigs["Web Shooter"]` |
| Roll cutscene | None (Epic). |

**Catalog text (players see this):** Swings across the gaps on white webs and saves you when you fall. Swing too much and the web snaps!

**Ability text (from `KitAbilities`):** Press: shoot a web and SWING toward the pillar you look at. Press again (or jump) to let go. Falling? The web reels you up. Swing too much and the web SNAPS (6 s to regrow).

## How it works

Press Q for **Web Swing**: swings across a gap on a white web; also catches you when you fall. Swing too much and the web snaps. Short 6 s cooldown. Since v542 the swing end and the lifesaver move his body server-side (a server cannot move a client-owned body with physics alone).

## Avatar status (v567)

Locked-method avatar (v532). Hood texture fixed (v546), forehead smudge removed (v547). **Not re-baked** (the re-bake was not better).

## Known issues

Check at lowest graphics.

## What the owner approved

Web Swing rework (Oct 28) and the v542 server-carry fix.

## What the owner rejected (do not bring back)

—

## Open work

Low-graphics real-client check. Every-blessing bug sweep.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
