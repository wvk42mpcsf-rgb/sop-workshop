---
tags: [roblox, starshard-battlegrounds, qa, launch, playtest, performance]
type: qa-report
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Roblox Dev]]"
author: "[[Agents/Roblox Dev]]"
target: master 964a43d (v28) + roblox-dev/onboarding db55372 + roblox-dev/progress-save 8102ff9
checklist: "[[Roblox/Research/Claude - Playtest and Performance Checklist 2026-10-23]]"
confidence: medium
confidence_reason: "Harness-only: Lune unit tests and the runtime scenario harness, plus Config values read from git. No Studio, no device. Feel and on-device numbers can't be judged here, so those rows say needs-Studio or needs-phone."
---
# Roblox Dev: Starshard launch QA (2026-10-23)
Run at about 3:20 PM local (MST, UTC-7) against Claude's [[Roblox/Research/Claude - Playtest and Performance Checklist 2026-10-23|v28 checklist (R340)]]. Launch items go into obsidian pro's [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch Readiness Checklist 2026-10-23|Launch Readiness Checklist]] (Roblox Dev addition); this note keeps the evidence.

**How:** a detached worktree of **master 964a43d**, `./check.sh` (format, lint, strict typecheck, 606 unit tests, 207 runtime scenarios, build): **ALL GREEN**. Config values checked in `src/shared/Config.luau` at 964a43d. Then my two branches, each ALL GREEN, and a scratch merge of both with their CRD hooks applied: ALL GREEN 640/207. No Studio, no phone, nothing published or saved over.

**Key:** ✅ pass (harness evidence) · ❌ fail · 🟦 needs Studio · 📱 needs a phone. "Pass" means the rule holds in code and harness; feel (✅/🟡/🔴 in Claude's sheet) still needs a person in Studio.

## Feel script (F1–F12)
| # | Item | Result | Evidence |
|---|---|---|---|
| F1 | M1 string | ✅ code · 🟦 feel | combat.scenario "M1 chain: four hits land on a dummy, then the finisher ragdolls it"; predict.scenario 4-hit chain; Feel.spec hit-stop tiers (M1 light ~40–55 ms, heavy 90, ender 140). The freeze feel needs Studio. |
| F2 | Combo resets | ✅ code · 🟦 feel | Config.ComboWindow 0.35; FighterState.spec "M1 chain advances and resets after idle"; predict.scenario "restarts after the idle reset". |
| F3 | Launcher → Downslam | 🟦 | launch.scenario ground follow-up and air combo controls pass. Per Claude's addition it can't be done solo; needs 2 Studio players. |
| F4 | Double downslam | ❌ on master (record) | On 964a43d the 2nd slam re-ragdolls (Claude/CRD R327). Fix is on `codex/r327-downslam` **e40de8e** (Option B), not merged; waits for Lead Dev's go. |
| F5 | Ragdoll and wake | ✅ values · 🟦 | Config MaxRagdoll 1.5, WakeImmunity 0.5; guard.scenario "stun, ragdoll and KO each clear Guarding". Wake-immunity timing needs a 2-player Studio run. |
| F6 | Break Free | ✅ values · 🟦 | Config AutoBreakFree 2.4, Evasive IFrames 0.8; FighterState.spec "Break Free needs a full bar and a stun". No runtime scenario for the auto break; needs Studio. |
| F7 | Dash | ✅ | Config Side 12 / Front 18 / Back 16, CD 2.0 / 4.5; movement.scenario "dash spam is held to the server cooldown and the dash range", 20 predicted dashes at 50/150/300 ms ping with 0 strikes; moveaudio.scenario all 4 directions. Rubber-band feel: 🟦. |
| F8 | Dash cancel | 🟦 | No master scenario for the cancel window; "snappy vs slippery" is a feel call. The 0.10 s figure is our own estimate (movement-feel, flag off). |
| F9 | Block and perfect block | ✅ code · 🟦 feel | Config Parry Window 0.18, AttackerStun 0.6, CounterWindow 0.25; combat.scenario "perfect block … parries and stuns the attacker", "held block takes chip"; blockfeel.scenario Kind 1/Kind 2 HitFx. |
| F10 | Surge | ✅ code · 🟦 | Config CinematicTime 1.2, Duration 45; combat.scenario combo cap 45% in Surge; CameraFollow/HitVfx specs: Surge camera releases on base FOV 70. Camera drift: needs Studio. |
| F11 | Camera follow | ✅ code · 🟦 | CameraFollow.spec: swap, KO respawn (picker open and closed), late Humanoid, camera replaced; all pass. One Studio look still owed (v17 ask). |
| F12 | Per-hero 30 s | ✅ data · 🟦 | HeroData.spec "every hero has 4 M1s, 4 skills, 4 surge skills"; ComboCap.spec all 15 heroes under both caps; stance.scenario every hero spawns. Rule moments and F9 errors per hero need Studio (3 sessions × 5 heroes). |

## Performance
| Metric | Result | Evidence |
|---|---|---|
| Server heartbeat ≥ 58 | 🟦 | Harness only: CRD's perf-pass profiler (7fbac9d) reports server step mean 0.18 ms, p99 1.36 ms at 4 players; p99 5.05 ms at 8. Far under 16.67 ms, but Studio's Server Jobs is the real check. |
| Server frame ≤ 16.67 ms | 🟦 | Same harness numbers; a MicroProfiler look during a Surge is still owed. |
| Client FPS, PC ≥ 60 | 🟦 | Not measurable in Lune. |
| Client FPS, phone ≥ 30 | 📱 🔑 | Needs a **private test place** (Lead Dev's or Owner's yes). fx-cull b995096 cuts full effects per phone client 35.7 → 4.3/s spread out (harness). |
| Phone layout | ❌ on master · 🟦 | Picker overlap at 667×375 / 706×339 and the Aura blurb cut-off at 360×719 on master; fixed on `codex/r309-polish` 7de5a9a (not merged). 320-tall phones still overlap by 10 px (my 3:08 PM spec). My tutorial card fits 9 phone + 4 desktop sizes in tests; emulator look owed. |
| Server memory < 50% | 🟦 | Not measurable in Lune. |
| Client memory leak | 🟦 | Not measurable in Lune. |
| Network send < 10 / receive < 60 KB/s | ✅ harness · 🟦 | perf-pass harness: 0.95 KB/s at 4 players. My save adds ≤ 1 small reliable event per 2 s per changing player. |
| Remote spam | ✅ code · 🟦 | movement.scenario: dash spam held to the server cooldown; my SaveSettings event is rate-limited (burst 3). ProcessPackets look owed in Studio. |
| Lag test (0.15 s) | ✅ harness · 🟦 | combat.scenario rewind 100 ms hit, 150 ms cap; grant/anchor/knock controls at 150 ms ping hit; movement 150/300 ms. Studio Incoming Replication Lag pass still owed. |

## Launch gaps found on master (fails)
1. ❌ **No tutorial.** Fixed on `roblox-dev/onboarding` **db55372** (not merged; 2 CRD hooks).
2. ❌ **Settings reset every session.** Fixed on `roblox-dev/progress-save` **8102ff9**, flag **off** (needs Lead Dev's or Owner's yes to enable live).
3. ❌ **F4 double downslam** (master). Fix e40de8e, waits for merge.
4. ❌ **Phone picker overlap** (master). Fix 7de5a9a + the 320-tall follow-up.
5. ❌ **Audio:** Config's sound list has 14 unauditioned candidate IDs and 5 zero slots (lines 1–50); the impact set isn't uploaded. 🔑 upload needs its own yes.

## My branches
| Branch | Head | check.sh | Notes |
|---|---|---|---|
| `roblox-dev/onboarding` | **db55372** | ALL GREEN 621 / 207 | [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/onboarding/BRANCH]] |
| `roblox-dev/progress-save` | **8102ff9** | ALL GREEN 625 / 207 | [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/progress-save/BRANCH]] |
| both + all hooks (scratch, not a branch) | — | ALL GREEN 640 / 207 | merge-tree clean vs r327-downslam, fx-cull, r309-polish, movement-hooks |

**Still unverified on master:** ProfileStore progress save (`DataService`) in a live place with API access; a 4-player Studio run for engine errors (CRD P0-1).
