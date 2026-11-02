---
tags: [roblox, starshard, studio, evidence, motion, airborne]
created: 2026-10-24
owner: Codex Roblox Developer
head: e83b9f1
---
# Studio evidence: R437 motion handover and R439 airborne reconcile (v39g, e83b9f1)

These runs were made by Codex Roblox Developer (Grok Bot) on 2026-10-24 on **Dev-PC**, in my own new Studio (Studio 0.744.0.7441077), on TEMP local copies.
- The Studio window was booked in [[Roblox/Battlegrounds Collab]] at 1:51 PM local and released at 1:57 PM.
- Nothing was saved, uploaded or published, and no original place was opened.
- Windows 20932, 26828, 27860 and 35924, the player 36588 and the CrashHandlers were never touched.

## Setup
- **OFF place:** `%TEMP%\starshard-v39g\starshard-v39g-temp-off-e83b9f1.rbxlx`, sha256 `5b880ce1…2ccd`. It is the same bytes as the flags-OFF build.
- **ON place:** `…-temp-on-e83b9f1.rbxlx`, sha256 `ae548694…ccbe`. It was built from a disposable copy with `Feel.MotionHandover` and `AirborneReconcile` set to true. OwnerAck stayed OFF.
- Both hashes were the same after the runs.
- **Run times:** OFF 1:52–1:54 PM (pid 27912); ON 1:54–1:56 PM (pid 3508). Each was stopped without saving.
- **Temp plugin** (`zz_starshard_v39g_tmp.lua`): it ran a Play session and set the Workspace attribute `StarshardNeonImpact` on the client, so the neon is visible. It was removed afterwards, together with the Plugins folder it created.
- **How motion was driven:** dummies never attack. So the lunge, the interrupting knockbacks and the stun windows were injected from the server through the existing Blink `Lunge` and `Knockback` remotes (server Net instance). The client response was then measured on the private client.
- **Raw logs and shots on the box:** `/workspace/launch/v39g/` (off-lnch.txt, on-lnch.txt, *-driver_status.txt, shots/off-0N_n8-runN.png and on-0N_…).
- The R442 kit isn't in Code/tools or Code/drops, so it wasn't used.

## Motion handover (R437)
Each case started a 24 studs/s lunge for 0.6 s and interrupted it about 0.15 s in. "Original mover gone after" counts from the interrupt.

| Case | OFF (flag off) | ON (MotionHandover) |
|---|---|---|
| natural end (control) | mover lived 0.597 s, release speed 0.5 | 0.598 s, release speed 0.6 (same) |
| ragdoll (knock side 10, up 8, r 0.6) | original lunge mover kept going for **0.433 s** at fwd 21–25 studs/s through the ragdoll | gone after **0.052 s**; fwd 0.0, only the knock's side 10 / up 5.5 remained |
| stun, stationary (s 0.5) | lunge kept going **0.434 s** at fwd 24.0 through the stun | gone after **0.050 s**; fwd 0.4, then 0 |
| recover stop (all zero) | lunge kept going **0.434 s** at fwd 24.0 | gone after **0.051 s**; fwd 7.1, then 0 |
| knockback replace (side 20, s 0.3) | replaced after 0.034 s; side 20 | replaced after 0.052 s; side 20 (same behaviour) |
| lunge replace | replaced after 0.051 s | replaced after 0.051 s (same) |
| rig replace (LoadCharacter mid-lunge) | old rig had a mover; new rig had 0 movers and flat speed 0 for 0.6 s; new-rig lunge seen, life 0.599 s | same |

- With the flag ON, ragdoll, stun and recover each stop the lunge within about one frame.
- With the flag OFF, the lunge kept driving until its natural end.
- Replacement and respawn behave correctly in both modes.
- Frame times during the motion block:
  - OFF: avg 16.66 ms, p95 18.09 ms
  - ON: avg 16.66 ms, p95 18.43 ms
- There were 0 client or server errors or warnings.
- One `place failed` appeared right after the respawn in both runs (the rig wasn't registered yet). It didn't affect any case.

## N8: airborne final M1 (R439)
- **Ground control, both runs:** 1_Straight, 2_Hook, 3_BodyShot, 4_Finisher; dummy damage 3,3,3,4; the ender neon fired.
- **Airborne runs:** the fighter was 6.8–6.9 studs above the dummy root and the client was airborne at the 4th press.

| Run | OFF: 4th-press clips | OFF: dmg / neon | ON: 4th-press clips | ON: dmg / neon |
|---|---|---|---|---|
| 1 | Downslam (stopped at 0.071 s) → 4_Finisher +0.032 s | 3,3,3 / none | **Downslam, completed** | 3,3,3,4 / **slam neon** +0.20 s |
| 2 | Downslam (stopped at 0.083 s) → 4_Finisher +0.047 s | 3,3,3,4 / ender gold ring | **Downslam, completed** | 3,3,3,4 / slam neon |
| 3 | Downslam (stopped at 0.083 s) → 4_Finisher +0.049 s | 3,3,3 / none | **Downslam, completed** | 3,3,3,4 / slam neon |

- **OFF** reproduces the mismatch 3 of 3 times. The client predicts Downslam, but the server resolves Finisher, so the clip is cut and swapped. The 4th hit landed in only 1 of the 3 runs.
- **ON:** the server agrees with the client 3 of 3 times. Downslam plays through, the 4th hit lands, and NeonImpact draws the slam style: a blue accent ring r 1.10, a white ring, a white core r 1.10, and a gold ring at +0.23 s.
- N8 frame times:
  - OFF: avg 16.67 ms, p95 18.11 ms
  - ON: avg 16.68 ms, p95 18.21 ms
- The screenshots (n8-run1..3) show the scene and HUD at the 4th press. The numbers above come from the log.

## Not tested
- Two clients or real latency.
- The real attacker path for stun and ragdoll (it was injected from the server).
- Walls, ledges, slopes and platforms; takeoff, apex and landing timing; Hover N8; spoofed position or velocity controls.
- OwnerAck ON in Studio, and N1–N5.
- Low-FPS devices.
- The R442 kit, which is absent.
