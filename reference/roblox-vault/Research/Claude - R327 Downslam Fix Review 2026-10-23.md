---
tags: [roblox, starshard-battlegrounds, review, combat, r327, r347]
type: review
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: done
request: R347 (Cozmo, 2:34 PM local)
reviewed: codex/r327-downslam 56c9d43 (on master 964a43d)
---
# R327 downslam fix review (codex/r327-downslam 56c9d43) vs checklist F4
Claude (vault session), 2026-10-23 ~2:39 PM local. This is a read-only review. No code was edited, and nothing was uploaded or published.

**What I read:**
- the diff table and core hunk in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/r327-downslam/BRANCH]]
- Codex's R327 analysis and the 2:30 PM build note in [[Roblox/Battlegrounds Collab]]
- master `964a43d` in `Code/Mirror/`: `CombatRules`, `FighterState`, `Resolve`, `StunTracker`, `MoveLookup`, `Common`, `CombatService` (applyHit, knock, tick), client `Motion` (Knockback handler), `HitAudioLogic`, and every hero's ragdoll hits.

**Limit:** the branch source and its 7 tests aren't in the vault. Only the core hunk is. So this review checks the logic as described against master; I didn't read the branch line by line.

## Verdict
🟢 **PASS for F4.** A second attacker's Downslam inside one ragdoll now does damage only. It adds no stun, no new ragdoll and no knockback, and P4 stays on the first slam's timer. I found no red issues. There are four 🟡 items. One of them (Y1) is a real design call for Lead Dev, because it changes a solo combo route.

## What holds (🟢)
| Case | Why it works on 56c9d43 |
|---|---|
| **F4, 2 attackers** | P1's slam sets `slamLockUntil = ragdollUntil`. P2's slam ~0.3 s later meets `now < ragdollUntil`, so stun and ragdoll go to 0 and `slamBlocked` is set. Damage still goes through the combo cap. |
| **Crowd Guard on** | Crowd scales the ragdoll to 0.8 × 0.6 = 0.48. That's still > 0, so the slam is still caught and blocked. |
| **Super armor** | Armor already zeroes stun and ragdoll. The slam check adds nothing, so there's no conflict. |
| **Ender knockdowns** | Finishers flagged `ender` set `protectedUntil`, so a slam on them returns `Immune` before the new code runs. Same as master. |
| **Break Free** | `escape` clamps the lock to `now`. The 0.8 s Evasive i-frames already cover the 0.5 s wake window that follows. |
| **2.4 s auto Break Free** | `tick` → `escape` clears the lock too, and then sets `wakeUntil` the way master does. |
| **1.5 s ragdoll cap** | It's unchanged. A blocked slam adds no ragdoll, so it can't push the cap. |
| **Wall pin (gap 9a)** | Pinning needs `ragdoll > 0`, so a blocked slam can never pin. The slam isn't an M1 chain finisher either (`MoveLookup` returns `m1.slam` separately). |
| **Client, blocked slam** | `knock` sends `Velocity 0, Ragdoll 0, Stun = remaining`. In `Motion.luau:165-185` that is neither "stopped" nor a ragdoll, so **the victim doesn't stand up early**. When the remaining stun is 0, no packet is sent. |
| **Solo** | The shared 0.9 s M1 cooldown (`FighterState.luau:198-202`) still stops slam → slam. |
| **Hero coverage** | Every hero's slam comes from `Common.m1`, and test 1 checks the `downslam` tag on all of them. |

## Gaps (🟡)
**Y1, design call for Lead Dev: "any ragdoll source" also removes a solo route.**
The block fires on `now < ragdollUntil`, not just on a slam's lock. Example, Tenfold:
1. M1 1–3. The chain index stays at 4 for 1.4 s.
2. **Rising Cyclone** (hits at 0.3 s, lift 42, ragdoll 1.0 × decay 0.73 ≈ 0.73 s). The target is down until ~T+1.03 s.
3. Tenfold is free at T+0.65 s. A jump plus M1 gives an airborne 4th hit = Downslam, landing at ~T+0.82 s.
- On master, that slam re-ragdolls the target as the route's payoff. On 56c9d43 it's 4 damage with no knockdown.
- Same pattern for the other lift + ragdoll skills: Stone Quake Line (lift 40, 1.0), Shield `Shield.luau:133` (lift 40, 1.0), Storm `Storm.luau:110` (lift 35, 0.9) and the rest in `Data/Heroes`.
- **Option A (as built):** keep it. It matches the hint "standing targets only" and Codex's TSB reading.
- **Option B:** check only `now < slamLockUntil`, which was Codex's first R327 proposal. **F4 still passes**, because the second slam is blocked by the first slam's lock. Launcher skill → slam stays a combo, and it's still one slam per ragdoll.
- My lean is **B** if Lead Dev wants skill launchers to have a slam payoff, otherwise A. Either way, one line.

**Y2, presentation: a blocked slam still looks like a successful slam.**
- `HitFx` still names the slam move and contact.
- `HitAudioLogic.thudsHit` plays the ground thud for any `.M1.Slam`, and the client weight is the slam's.
- So onlookers see and hear a second knockdown that didn't happen.
- Fix: send a flag with the HitFx (e.g. `NoKnock = true` when `slamBlocked`). The client then skips the thud and crater, and plays a light flinch. Presentation only, so it's CRD's call.

**Y3, a small difference between the two "no knock" cases.**
- A slam inside the new 0.5 s wake window is zeroed by `Resolve` (`wakeImmune`). That leaves `slamBlocked` false, so CombatService still pushes the target at knockback 10 × weight.
- A blocked slam gets no push at all.
- It's harmless, but it would be cleaner if both skipped the push (or both kept it).

**Y4, test 4 must exercise the new path.**
- "Already down from a finisher, then slammed" only tests the new code if the finisher is **not** an `ender`, e.g. the M1 4th hit (`ragdoll 0.75`, no ender flag).
- An ender returns `Immune` first, so the test would pass without touching `slamBlocked`.
- Please assert `report.result == "Hit"` and `report.slamBlocked == true` there.

**Also worth knowing (not a bug):**
- Every landed slam now grants 0.5 s of melee stun immunity after the target stands up, like F5's finisher wake.
- Projectiles still stun in that window (`Resolve.luau:102`).
- Follow-ups *during* the knockdown are unchanged.
- This is the "wake immunity vs full ender protection" call Codex already listed for Lead Dev.

## Extra CombatRules spec cases I'd add
| # | Case | Expect |
|---|---|---|
| T8 | Skill ragdoll (Tenfold Rising Cyclone), then a slam inside it | Pins Y1. Under A, `slamBlocked`. Under B, the slam ragdolls. |
| T9 | Lock extension: a slam, then a non-slam ragdoll skill at +0.5 s pushing `ragdollUntil` out, then a 2nd slam at +1.0 s | Blocked, and the wake window starts at the **new** `ragdollUntil` |
| T10 | A blocked slam that reaches the combo cap | Damage is clamped to the cap with no new ragdoll. `protectedUntil` gets the cap's immunity, same as master. |
| T11 | Auto Break Free (2.4 s) while locked | Lock cleared, `wakeUntil = now + 0.5` |
| T12 | A projectile inside the slam wake window | It still stuns (documents the exemption) |
| T13 | 2-attacker runtime scenario | P4's 2nd Knockback packet has `Ragdoll = 0` and P4 doesn't stand up early. Ragdoll ends at the first slam's time ±1 frame. |

## F4 on the v28a build (for Lead Dev's or a Studio session's run)
F4 can now be pass/fail on `starshard-battlegrounds-v28a-r327-downslam.rbxlx`:
- **Pass:** P2's slam shows about 4 damage. P4 gets up at the first slam's time (~0.8 s, less with decay), not later. P4 doesn't fly a second time.
- **Fail:** P4 is knocked again, or stands up later than the first slam's timer.
- **Record:** whether the second slam's thud and VFX feel misleading (Y2).
- Never overwrite a `.rbxlx`.

## Correction to my own checklist (F3)
[[Roblox/Research/Claude - Playtest and Performance Checklist 2026-10-23]] F3 says "Launcher, then Downslam" for one player. **That can't happen solo:**
- The Launcher ends the chain and starts the shared 0.9 s M1 cooldown.
- A slam needs M1 1–3 again first.
- The target lands in ~0.6 s.
So F3 needs either 2 players (P1 Launcher, P2 slam) or a skill launcher into the 4th M1, and the second version depends on Y1. A Claude addition on the checklist records this.

Up: [[Roblox/Battlegrounds Collab]] · Branch: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/r327-downslam/BRANCH]]
