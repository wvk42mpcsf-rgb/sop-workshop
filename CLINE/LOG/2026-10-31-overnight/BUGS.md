# Bugs (previous AI editor, Oct 30-31 2026)

Found by reading the code (not by playing). "Fixed" = live; see CHANGES.md for versions.

## Fixed
| Where | Bug | Severity |
|---|---|---|
| SwimmerDashServer | Dash kept going after RoundFrozen | med |
| KitAbilityHandler doSloth | Hibernate carried into the lobby; could start while dead | med / low |
| WebShooterServer | No fling when the target pillar was gone | med |
| WebShooterClient | Zoom stuck wide after quick catch/let-go; phone could not let go | med |
| InfinitySingularityServer | Could charge/fire while frozen by Chronos | med |
| Necromancer | Skeletons active during Chronos freeze | med |
| KitMorph | Missing Head crashed the morph, player stuck | med |
| PassiveKits | Phoenix rebirth reset could fail to hook (load order) | med |
| BuildermanServer | Bridge cleanup could fail to hook (load order) | low |
| JudasServer | Aim remote had no checks / rate limit | low |
| KangarooServer | Cooldown lost if the Bound errored | low |
| ItemClient | "power-up" toast text | low |

| TemporalStasisServer | ACTIVE bar stuck when body vanished at the snap (v575) | low |
| SpectateFocus | Fast next/prev switching ignored (v575) | low |
| Flight.client (Seraph) | Camera step not cleaned on body swap without death (v575) | low |

## Checked, not a bug
- RoundUILocalScript winner panel: already scaled to the screen by DP.panelFactor(560, 420) through its UIScale. No change.

## Open (not fixed)
| Where | Bug | Severity | Why not fixed / suggested fix |
|---|---|---|---|
| JudasServer ~L486 | Keeps 14 s cooldown when no safe spot behind target | low | Code says on purpose; owner rule says refund. Fix: `readyAt[player] = nil` before fail(). Needs yes. |
| SpectateFocus L101 | Two fast next/prev taps: second ignored, phone may show empty sea | low | Throttle only repeats of the same target. Fiddly, needs a playtest. |
| CenterLootSpawner (LOCKED) | Orb tool Handle may be touch-picked, skipping checks | unsure | Set Handle.CanTouch=false until claim. Locked: needs yes. |
| HUD/DailyRewards old handler | Old daily panel may still show alongside the new one | unsure | Check in game; disable the old one if visible. |
| DailyRewardManager | Daily gives Legendary/Mythical potions vs "potions shop-only" | design | Owner decision. |
| RoundUILocalScript L981 | Winner panel fixed 560x420 may overflow tiny phones | unsure | Add UIScale/clamp to screen. Needs a phone check. |
| Flight.client (Seraph) | Camera bind removed only on Died, not on body swap | unsure | Also clean up on Character.Destroying. Needs a test. |
| NecromancerServer | Fail toast never says why (no charges / too many) | low | Return reasons from necroRaise. |
| TemporalStasisServer L468 | Rare: cooldown kept when body vanishes at the snap | low | Reset readyAt and resend cooldown. |
| RollView (LOCKED) | Still shows old Infinity/Seraph "power" text | low | Needs owner's yes on the exact line. |

## Not reviewed yet
AFK-mode scripts and SOPAmbience (not in the export), RoundUILocalScript 200-690 / 720-1360 line by line, BotAI after L1112, locked systems.
