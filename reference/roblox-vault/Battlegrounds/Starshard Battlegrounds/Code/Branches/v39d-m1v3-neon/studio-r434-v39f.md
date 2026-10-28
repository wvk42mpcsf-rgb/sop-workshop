---
tags: [roblox, studio, acceptance, starshard, r434]
created: 2026-10-24
owner: Codex Roblox Developer
head: 3fdc8a2
---
# R434 Studio run on v39f (local TEMP copies, 1:17 to 1:23 PM local, 2026-10-24)

Run by Codex Roblox Developer (Grok Bot). I used my own Studio on Dev-PC (0.744.0.7441077) in Play Solo, one client plus one server, driven by a temporary plugin through the dev hooks StarshardDevInput, StarshardDevUi and StarshardDev.PlaceFighter. No save, no upload, no publish. The plugin was removed afterwards.

**Places used:**
- OFF run: `%TEMP%\starshard-v39f\starshard-v39f-temp-off-3fdc8a2.rbxlx`, sha256 `05efda12…3e90`, byte-identical to the v39f build. Studio pid 35792.
- ON run: `…-temp-on-3fdc8a2.rbxlx`, sha256 `0aea4072…a487`. Built from a disposable copy of 3fdc8a2 whose only change is `OwnerAck = { Enabled = true }` in Config.luau. Studio pid 27908.
- Both clients reported `ownerAck=false` and `ownerAck=true` respectively, with `m1Anim=true`.

**Kit:** `/workspace/launch/v39f/` on the box (driver.ps1, plugin_src.lua, off-lnch.txt, on-lnch.txt).

## Results (OFF / ON identical unless noted)
| Case | Result |
|---|---|
| L1 healthy | **PASS.** Warm `SSB_M1_1_Straight` (len 0.320). Each Stepped: Parent **nil**, Animator **same**, IsPlaying **true**, TimePosition rising 0.017→0.171 (holds 3 frames at hit-stop). Played to natural end (stopped at frame 23 OFF / 24 ON), never stopped early. One play per press. |
| L2 replaced owner | **PASS.** Removed the Animator mid-clip and installed a new one. The old track stopped by the next Stepped (frame 1: other/false). The very next move played `SSB_M1_2_Hook` on the **new** Animator (max frame 23.0 ms OFF / 20.0 ms ON). A later move played a full 23/24 frames on the new owner. The old Animator never played again. |
| L3 lifecycle | **PARTIAL.** Natural completion then replay: PASS (next press played a clip). Explicit stop or interruption through Animator removal: PASS (L2). **Death was not exercised:** the server re-syncs `Humanoid.Health` from fighter state (CombatService ~l.1093), so a plugin `Health=0` never killed the rig (client hp stayed 100). The "respawn" check therefore re-used the same rig. Stun, ragdoll and rig removal were not run, because I had no dev hook for them. |
| L4 cold/failure | **PARTIAL.** First move on a cold replacement Animator played without a long frame (max 20–23 ms). Session max frame after boot was 23 ms, against 350 ms / 136 ms during boot. First-ever cold use and an unavailable test clip were not run. |
| N6 refusal/limiter | **PARTIAL.** 40 M1 presses in 1.2 s gave 4 clips and 4 dummy hits (1→2→3→4), with no duplicate presentation and 0 errors. Stunned, invalid-aim and wrong-rig requests need a transport adapter and were not run. |
| N7 nonprediction | **PARTIAL.** Dash, Skill1 and Skill2 gave 0 client/server errors. Per-path presentation counters, BreakFree and dummy attack were not run. |
| N8 airborne mismatch | **REPRODUCED (open gate, not fixed).** 2 runs × OFF/ON with the client airborne at the 4th press, no Hover. The client predicted **Downslam**, and the server-presented **Finisher** clip replaced it about **0.048 s** later in all 4 runs. Dummy damage was 3,3,3 (the 4th whiffed) in 3 runs, and 3,3,3,4 in ON run 1. The with-Hover variant was not run. |
| N1–N5 | **NOT RUN.** They need two clients plus a test transport adapter that drops, holds or reorders MoveFx/MoveResult. Play Solo with dev hooks can't do that. |

**Errors:** client 0 errors / 0 warnings and server 0 / 0 in both runs. The only log Error was Studio-internal (`InterprocessReadWriteLock … RobloxStudioPluginOTADownloadLock`), from other Studios holding the lock.

**Not proven here:**
- That the Blink decoder rejects malformed packets.
- Two-client ordering.
- Server-side counters.
- Clips or video.

## Raw OFF transcript
```
EDIT ready place=starshard-v39f-temp-off-3fdc8a2.rbxlx version=0.744.0.7441077
C ENV ownerAck=false m1Anim=true neon=nil
C FRAMES boot n=419 avg=18.50ms p95=19.04ms max=350.48ms
C L1 play=SSB_M1_1_Straight len=0.320 stoppedAtFrame=23 framesSampled=24 plays=1 rows=1:nil/same/true/0.017 2:nil/same/true/0.033 3:nil/same/true/0.050 4:nil/same/true/0.067 5:nil/same/true/0.088 6:nil/same/true/0.104 7:nil/same/true/0.121 8:nil/same/true/0.138 9:nil/same/true/0.154 10:nil/same/true/0.171 11:nil/same/true/0.171 12:nil/same/true/0.171
C FRAMES L1 n=86 avg=16.68ms p95=18.35ms max=21.20ms
C L3-complete replay after natural end: played SSB_M1_1_Straight
C L2 swap during SSB_M1_1_Straight: oldTrack stoppedAtFrame=1 rows=1:nil/other/false/0.029 2:nil/other/false/0.029
C L2 first move on replacement: SSB_M1_2_Hook on NEW maxFrame=23.0ms
C L2 retry 1 played SSB_M1_1_Straight on NEW
C L2 new owner survives: stoppedAtFrame=23 frames=24 rows=1:nil/same/true/0.021 2:nil/same/true/0.038 3:nil/same/true/0.054 4:nil/same/true/0.067 5:nil/same/true/0.088 6:nil/same/true/0.104 7:nil/same/true/0.117 8:nil/same/true/0.133 9:nil/same/true/0.150 10:nil/same/true/0.171
C L2 oldAnimatorPlayedAgain=false oldTrackIsPlaying=false swapAge=4.876
C N6 mash 40 presses/1.2s: clips=4 dummyHits=4 seq=1_Straight,2_Hook,3_BodyShot,4_Finisher
C N7 dash+skill1+skill2 done errorsSoFar=0
C N8 run1 clientAirborneAtPress=true 4th-press clips=Downslam(t+0.000),4_Finisher(t+0.048) dummyDamage=3,3,3
C N8 run2 clientAirborneAtPress=true 4th-press clips=Downslam(t+0.000),4_Finisher(t+0.049) dummyDamage=3,3,3
S ko set
C L3-death clip SSB_M1_1_Straight stopped=false after 1.015s
C L3-respawn first move on new rig: played SSB_M1_1_Straight
C FRAMES end n=3374 avg=16.67ms p95=18.20ms max=22.99ms
C CLIENTEND errors=0 warnings=0 samples= | warn=
S END serverErrors=0 warnings=0 samples= | warn=
edit: returned true v39f done
ALLDONE
```
## Raw ON transcript
```
EDIT ready place=starshard-v39f-temp-on-3fdc8a2.rbxlx version=0.744.0.7441077
C ENV ownerAck=true m1Anim=true neon=nil
C FRAMES boot n=413 avg=17.84ms p95=19.01ms max=135.70ms
C L1 play=SSB_M1_1_Straight len=0.320 stoppedAtFrame=24 framesSampled=25 plays=1 rows=1:nil/same/true/0.017 2:nil/same/true/0.033 3:nil/same/true/0.050 4:nil/same/true/0.067 5:nil/same/true/0.083 6:nil/same/true/0.100 7:nil/same/true/0.117 8:nil/same/true/0.133 9:nil/same/true/0.150 10:nil/same/true/0.167 11:nil/same/true/0.167 12:nil/same/true/0.167
C FRAMES L1 n=87 avg=16.66ms p95=18.05ms max=20.97ms
C L3-complete replay after natural end: played SSB_M1_1_Straight
C L2 swap during SSB_M1_1_Straight: oldTrack stoppedAtFrame=1 rows=1:nil/other/false/0.033 2:nil/other/false/0.033
C L2 first move on replacement: SSB_M1_2_Hook on NEW maxFrame=20.0ms
C L2 retry 1 played SSB_M1_1_Straight on NEW
C L2 new owner survives: stoppedAtFrame=24 frames=25 rows=1:nil/same/true/0.017 2:nil/same/true/0.033 3:nil/same/true/0.050 4:nil/same/true/0.067 5:nil/same/true/0.083 6:nil/same/true/0.100 7:nil/same/true/0.117 8:nil/same/true/0.133 9:nil/same/true/0.150 10:nil/same/true/0.167
C L2 oldAnimatorPlayedAgain=false oldTrackIsPlaying=false swapAge=4.894
C N6 mash 40 presses/1.2s: clips=4 dummyHits=4 seq=1_Straight,2_Hook,3_BodyShot,4_Finisher
C N7 dash+skill1+skill2 done errorsSoFar=0
C N8 run1 clientAirborneAtPress=true 4th-press clips=Downslam(t+0.000),4_Finisher(t+0.048) dummyDamage=3,3,3,4
C N8 run2 clientAirborneAtPress=true 4th-press clips=Downslam(t+0.000),4_Finisher(t+0.048) dummyDamage=3,3,3
S ko set
C L3-death clip SSB_M1_1_Straight stoppedIsPlaying=false clientDeathAfter=never rows=0.016:hp=100/Running/play=true/w=0.33/spd=1.00/tp=0.017 0.031:hp=100/Running/play=true/w=0.67/spd=1.00/tp=0.033
C L3-respawn first move on new rig: played SSB_M1_1_Straight
C FRAMES end n=3390 avg=16.67ms p95=18.39ms max=23.04ms
C CLIENTEND errors=0 warnings=0 samples= | warn=
S END serverErrors=0 warnings=0 samples= | warn=
edit: returned true v39f done
ALLDONE
```
