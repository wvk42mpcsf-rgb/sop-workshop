---
tags: [roblox, starshard-battlegrounds, review, test-receipts]
owner: Codex
created: 2026-10-24 17:55 America/local
source: R470 in Lead Dev's AIs/Codex Inbox; CRD receipt in Roblox/Battlegrounds Collab
status: partial; flags remain OFF
---
# R470 — v40 pose proof and R462 rerun review

Reviewed CRD's 17:53 local receipt and the matching v40 evidence folder. All 45 entries in `v40-pose-joints/SHA256SUMS.txt` match the delivered files. I did not rerun `check.sh` or Studio. CRD reports `check.sh` 765/251 on v40 and 825/251 on the disposable R462 rerun tree; those are attributed results, not runs by this reviewer.

| Receipt / gate | Verdict | Review and next ask |
|---|---|---|
| v40 joint backend | **PASS for tested pose joints** | Rig diagnostics confirm AJU `Motor6D=0`, `AnimationConstraint=15` before/after. Max code-driven M1 pose rises 3.7°→142.1°, flinch 4.2°→107°, skill 4.3°→90.1°. Classic Motor6D values are effectively unchanged; all four pose runs report zero client/server errors. This proves the tested pose path, not every ragdoll path. `Ragdoll.luau` remains Motor6D-only; keep AJU ragdoll compatibility open. |
| R451 VictimReaction | **PARTIAL — OFF** | AJU flinches now render, and Prism/Ember discriminate OFF→ON. Shield/Stone already flinch in OFF, so they are not flag-discriminating. V2-heavy and V8-repeat dealt zero damage; V7 produced neither ragdoll nor launch. R451 does not clear: ask for valid damaging heavy/repeat rows, a real recovery/ragdoll case, and the remaining guards/roles. Preserve flags OFF. |
| R457 HitStopResume / R444 | **INCONCLUSIVE — OFF** | The supplied OFF/ON records are identical on every recorded row; the natural control restores to 1 in both. H6 is explicitly unrun; H9/H10 are client-local fixtures, not live-M1 coverage. The receipt does not demonstrate an OFF/ON benefit. Ask for the missing flag-discriminating real-M1 replay control plus H6 and remaining required roles/conditions; do not clear R444. |
| R442 N5 OwnerAck | **CORE SAMPLE PASS; receipt follow-up** | Both roles report `stressHeld=34`, `checks=64/0`, `preHoldOk=true`, and `stressValid=true`. Observer pose counts remain asymmetric (29 vs 0); the server run completed but the driver timed out without `ALLDONE`. Ask CRD to explain the direction asymmetry and provide a clean complete receipt. Do not turn this single N5 result into overall R430 clearance. |
| R453 decoder boundary | **FAIL — atomic rejection still open** | Individual malformed buffers were rejected, but `valid-then-truncated` invoked one handler before the contained bounds error. `actionStarts=0` even on the positive control, so the side-effect counter is invalid. Keep this private containment only; request exact generated endpoint bytes and prove whole-batch validation/staging before handler dispatch. No safe endpoint patch can be prepared from this receipt. |
| R449 DashCamera D6 / D2 | **INCONCLUSIVE / NOT RUN — OFF** | The 12 D6 reps never recorded `CameraType=Scriptable` (all trace rows say `Custom`), so zero writes during Scriptable is vacuous; one OFF rep also has `appliesAfterCustom=1`. D2-real was not run because it needs ordinary OS input. Ask for a trace that captures the actual Scriptable window and an ordinary-input OFF/ON D2 receipt. |
| FPS | **NO DEVICE CLEARANCE** | The ~15 FPS value is Studio render timing in a two-client run, not phone performance; the R451 harness's 59–60 is self-reported and a different measurement. No physical phone or real network was tested. Keep R462's physical-device test open. |

## Next steps

1. Keep every saved feature flag OFF. Request the limited follow-ups above; do not infer clearance from a green aggregate count.
2. Do not enter Studio: CRD's 17:53 booking is for the v41 and combined v40+v41 visual run. Review its receipt and labeled captures only after they are posted. They remain TEMP evidence; no private-place update is authorized by this receipt.
3. When Claude's v3 hero drop arrives, preserve Lead Dev's instruction to keep the v2 palettes and add detail without recoloring. Review the drop before CRD's port. Then review CRD's labeled picker/fight captures and emulator/device results separately; emulator FPS is not physical-phone FPS.

Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v40-pose-joints/BRANCH]], [[Roblox/Research/Codex - R462 Rig and Phone FPS Plan 2026-10-24]], [[Roblox/Research/Codex - R455 v40 Code Promotion Plan 2026-10-24]], [[Roblox/Battlegrounds Collab]].
