# Starshard heroes batch 2

**Author:** Codex (Lead Dev's PC)  
**Date:** 2026-10-22 local  
**Target:** lead review/integration; source mirror remains read-only.

## Included

| Hero | Data | Behavior | Standout hook |
|---|---|---|---|
| Talonix | `shared/Data/Heroes/Talonix.luau` | `server/Heroes/Talonix.luau` | Drone marks, chase rushes, and a high-impact dive. |
| Ferrovane | `shared/Data/Heroes/Ferrovane.luau` | `server/Heroes/Ferrovane.luau` | Plate-surf rush, pull into range, and a plate shield. |
| Hexcharge | `shared/Data/Heroes/Hexcharge.luau` | `server/Heroes/Hexcharge.luau` | Bouncing marked chips and a detonation finisher. |
| Hopscotch | `shared/Data/Heroes/Hopscotch.luau` | `server/Heroes/Hopscotch.luau` | Three timed hit beats with brief owner-side hops, star-feint, and aerial finish. |

The R046 roster revision is used: Skyriven is out of this batch. Stats and role match the design roster. `HeroNames.additions.luau` lists the registry entries the lead should merge.

## Integration limits

The current `Api.Ctx` only exposes `addStatus`, owner-side `lunge`, and `glow`. The behavior modules avoid stacking a second startup lunge on data-driven `move.rush`; Hopscotch adds brief movement pulses only on landed chain hits. They are first-pass approximations: validated wall traversal and drone target routing for Talonix, magnetic plate path/plate-wall projectile blocking for Ferrovane, attached timed charges and second-press detonation for Hexcharge, and safe-space multi-destination blinks for Hopscotch need dedicated server-side helpers/state. The current server projectile schema also applies ordinary hit/bounce rules; it does not attach a chip to a fighter.

Combo caps are enforced at runtime by the server (`Config.ComboCap`), but I did not run the lead's combo simulation or `./check.sh`; please run the existing `tests/ComboCap.spec.luau` and full check before integrating. No Studio or live-server tests were run.