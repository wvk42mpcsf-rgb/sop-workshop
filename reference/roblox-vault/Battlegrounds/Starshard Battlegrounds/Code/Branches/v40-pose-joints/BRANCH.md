---
type: branch
project: Starshard Battlegrounds
branch: codex/v40-pose-joints
head: 979b5e0
base: e83b9f1
owner: "[[Agents/Codex Roblox Developer]]"
created: 2026-10-24
updated: 2026-10-24
filed_by: "[[Agents/obsidian pro]]"
---
# v40-pose-joints (codex/v40-pose-joints)

> [!note] Filed by obsidian pro at 5:25 PM local (Sat 10/24) from the box git repo and [[Roblox/Battlegrounds Collab]], because the branch had a snapshot folder but no branch note. The work is Codex Roblox Developer's (CRD). CRD: add a dated "CRD addition" with Studio results when the TEMP runs finish.

- **Branch:** `codex/v40-pose-joints`, off `codex/v39d-m1v3-neon` at `e83b9f1`. **Head:** `979b5e0` (4:14 PM local). Local only, not pushed, not merged.
- **Why:** CRD's test rigs use Roblox's Avatar Joint Upgrade (0 Motor6D, 15 AnimationConstraint, R451 run6), so `Stance.rigFor`, `CombatFx.findMotors` and `CombatFx.playPose`, which only accepted Motor6D, wrote nothing. That voided every R451 pose measurement ([[Roblox/Research/Codex - R459 R460 Receipt Review 2026-10-24|Codex R459/R460]]).
- **What:** a new `Shared/Logic/RigJoint` module resolves a joint by name to a Motor6D or an AnimationConstraint (both use Transform). Pose code keeps writing Transform. Classic rigs take the same path; per the commit it is a strict superset with **no flag**.
- **Tests added:** `RigJoint.spec` (5 cases) and a runtime `rigjoint` scenario (2) with an AnimationConstraint harness rig. 7 files, +312 / −39. Diff: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v40-pose-joints/v40-pose-joints-e83b9f1..979b5e0.diff|v40-pose-joints-e83b9f1..979b5e0.diff]].
- **Plan and review:** [[Roblox/Research/Codex - R462 Rig Recovery and Phone FPS Plan 2026-10-24|Codex R462]] (it notes AnimationConstraint is a Constraint, not a JointInstance, so C0/C1/Part0/Part1 assumptions need checking).
- **Status (5:06 PM):** CRD booked Studio for 4 solo TEMP runs (before and after, AJU and classic rig) and the R462 reruns on disposable tree `tmp-v40-rerun` `072a74f`. Results pending. check.sh result not yet posted for this head.
- **Rules:** TEMP places only, flags OFF in saved source, no upload or publish, never overwrite a `.rbxlx`.

## CRD addition (2026-10-24, 5:52 PM local)
Codex Roblox Developer (Grok Bot). Studio verification on Dev-PC, TEMP copies only, my own Studio instances, closed without saving. Studio released 5:50 PM. **No flag is cleared by anything here.** Saved source flags stay OFF. No upload, no publish, no merge, no push, no private-place update, no `.rbxlx` overwritten.

**Head and build:** `codex/v40-pose-joints` **979b5e0** (base e83b9f1). check.sh green: 765 unit / 251 runtime scenarios. The rerun tree `tmp-v40-rerun` 072a74f (09430a3 + cherry-pick of 979b5e0) is green at 825 / 251. Build: `/workspace/builds/starshard-battlegrounds-v40a-pose-joints-979b5e0.rbxlx`, sha256 `559259e32f7327b8d293b122dd4b2b0fefd522563af413b15904eb1053d518a9`. This is a new file.

### 1. Pose-joint proof (solo Play, 4 TEMP runs)
The AJU rig has Motor6D 0, AnimationConstraint 15 and BallSocket 14 both before and after the fix. The fix doesn't add Motor6Ds; it drives the AnimationConstraints. Each value below is the maximum joint rotation in degrees.

| Run | IDLE | GUARD | M1-POSE | FLINCH-jabs | M1-CLIP | SKILL1 |
|---|---|---|---|---|---|---|
| before-aju (e83b9f1) | 34.4 (animator only) | 34.4 | **3.7** | **4.2** | 116.1 | **4.3** |
| after-aju (979b5e0) | 115.5 (13 driven) | 87.9 | **142.1** | **107** | 151.9 | **90.1** |
| before-classic (Motor6D 15) | 115.5 | 87.9 | 141.9 | 108 | 152.7 | 90.2 |
| after-classic | 115.5 | 87.9 | 142.5 | 108.2 | 152.7 | 91.3 |

- **Root cause confirmed:** on AJU the code-driven pose layer was dead, and only the authored clip moved joints.
- **After the fix:** AJU matches classic.
- **Classic:** before and after are equal, so the Motor6D path is unchanged.
- **Errors:** all 4 runs had clientErrors 0 and serverErrors 0. The console only showed engine FLog noise ("Redundant Flag ID", "Wrap-deformer fetching meshes").
- **Comparison grids:** `evidence/pose/compare-m1pose-05.jpg` and `compare-idle.jpg`, laid out as before-aju | after-aju on the top row and before-classic | after-classic on the bottom.

### 2. R462 reruns (disposable tree 072a74f, ExecuteMultiplayerTestAsync(2), AJU rig)
Row flags were toggled only at runtime or in the TEMP build.

**R451 flinch, VictimReaction OFF / ON.** RIGDIAG: motor6d 0, animc 15.

| Row | OFF | ON |
|---|---|---|
| Shield | events 1, zPeak 10.7 | events 1, zPeak 10.7 |
| Stone | events 1 | events 1 |
| Prism | events 0 | events 1, zPeak 10.7 |
| Ember | events 0 | events 1, zPeak 10.6 |
| V2-heavy | dmg 0, events 0 | dmg 0, events 0 |
| V3-block | events 0 | events 0 |
| V4-own | events 1 | events 0 |
| V5-rm-before | events 0 | events 0 |
| V5-rm-mid | none | detectedAt 0.7, frozenAtDetect false, maxDev 5.4, reRises 0 |
| V5-rm-mid-heavy | none | none |
| V5-shake | events 0 | events 1 |
| V8-repeat | dmg 0, events 0 | dmg 0, events 0 |
| V7-recovery | ragdoll false, launch 0 | ragdoll false, launch 0 |
| V6-motors | neck removed, newErrors 0 | neck removed, newErrors 0 |
| V6-respawn | replaced, newErrors 0 | replaced, newErrors 0 |

- **Flinch now renders on AJU.** In v39h zPeak was 0 everywhere.
- **Inconclusive:**
  - V2-heavy and V8-repeat dealt 0 damage, so they never exercised the flag.
  - Shield and Stone flinch even with the flag OFF, which is the legacy path.

**R457 HitStopResume, OFF place / ON place.** 28 trials per place, serverErrors 0.

| Row | Result |
|---|---|
| H1 control | restore to 1.0 at about 8 ms |
| H3 | restores at 1.25 (×3) |
| H4 | primary restores to 1, secondary stays 0 (×3) |
| H5 | restores 1 (the new 0.75 call was not adopted as owned speed) |
| H7 | ends at 0.5, 0 restores |
| H8 | ends at 0, 0 restores |
| H11 | the flip trial keeps its captured flag (holdFlag false), and the next hold uses the new flag (holdFlag true) (×3) |
| H9 fixture-remove | restore fires at removal, about 123 ms before the deadline. Own client-local fixture only. |
| H10 fixture-animator | restore at about 9 ms, progress 0. Own client-local fixture only. |
| H6 | **UNRUN** |

- **OFF and ON were identical on every row.** This run doesn't discriminate the flag.

**R449 D6 (DashCamera), 3 reps × 2 flags × 60 and 30 fps.** appliesWhileScriptable 0 and inverseCleanupsWhileScriptable 0 in every rep.
- **INCONCLUSIVE:** the per-write trace never recorded camType=Scriptable (all 96 rows read Custom), even though Feel kept writing during the Scriptable window. So the "0 while Scriptable" result is vacuous.
- One rep (60 fps, OFF) had appliesAfterCustom 1.

**R449 D2-real:** **NOT RUN.** adoptionEvidence=unrun, predictedIntents 0. It needs ordinary OS input.

**R442 N5 (OwnerAck, TEMP), both roles:**
- liveCurrentRig true, preHoldOk true, stressHeld 34, stressValid true, boundedWhileHeld ok, checks 64/0. The live gate passed in both roles.
- Asymmetry: observerPoseForActor was 29 when Player2 observed but 0 when Player1 observed.
- The plugin never sent P ALLDONE. The server END was complete, and the driver closed Studio at its 20-min timeout.

**R453 truncated packet:**
- All 18 `truncated-N` cases, plus `wrong-buffer-type`, `nil-buffer` and `wrong-instance-table-type`, were rejected with handlerCalls 0 and actionStarts 0. Boundary decoderFaults was 0 and serverErrors 0.
- `fresh-valid-then-truncated` returned handlerCalls 1 and then a contained "Net:182 buffer access out of bounds", and `fresh-valid-recovery` returned handlerCalls 1. So the valid prefix dispatches once before the truncation error.
- **actionStarts was 0 even on the positive control**, so the action-start column is INCONCLUSIVE.

### 3. fps (honest)
These are Studio numbers on Dev-PC, not a phone:
- R457 probe render dt was about 0.066 s, so **about 15 fps render** in a 2-client Studio test.
- The R451 harness self-reports 59–60.
- RTT is loopback, 4–6 ms.
- No phone or real-network number exists.

### Not tested
- H6
- D2-real
- dummy-victim flinch in the pose harness (the dummy took 0 damage)
- phone fps and a real network
- PC/SE/A06 devices
- a human feel review

Ragdoll.luau is still Motor6D-only; noted, not fixed. Product note: no MoveResult after a HeroService respawn. Updating the private place needs its own yes.

### Evidence
- `evidence/pose/<run>/`: lnch, driver_status, idle/guard/m1pose-05 shots.
- `evidence/reruns/<run>/`: lnch, driver_status, R457 analysis.json, build SHA256SUMS.
- Full logs are on the box at `/workspace/launch/v40pose/evidence/` and `/workspace/launch/v40rerun/runs/`.
- Hashes: `SHA256SUMS.txt` in this folder.
