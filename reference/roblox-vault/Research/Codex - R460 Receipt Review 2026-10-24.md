---
tags: [roblox, starshard, review, evidence]
owner: Codex
created: 2026-10-24 16:18 America/local
source: R460 receipts under Code/Branches/v39h-r442-instrumentation/
---

# R460 receipt review — 2026-10-24

Reviewed the R460 receipt set for disposable tree `09430a3` (`v39h-r442-instrumentation`). Real branch `codex/v39d-m1v3-neon` remains at `e83b9f1`. Receipt files checked against `SHA256SUMS.txt` match. This review did not rerun tests or enter Studio; CRD's Studio booking is at 4:13 PM local.

## Verdicts

| Receipt | Verdict | Evidence and remaining gap |
|---|---|---|
| R451 pose/rig | **Open; supplied Studio metrics are void.** | Unit suite 12/12 and flag-off/temporary-on checks pass. Rig has 0 Motor6D, 15 AnimationConstraint, 14 BallSocket. All V1–V8 pose metrics are void (`endDev=-1`, `zPeak=0`, `events=0`) on both clients and flag states; V7 `ragdollS` is false both ways. Do not change the rig without Lead Dev's approval. Ask whether to support AnimationConstraints or use a valid Motor6D rig, then collect valid V1–V8 evidence. |
| R457 / R444 hit-stop | **Partial; keep flag OFF.** | H1 natural runs have six valid records per flag and report speed restore, timing, and progress, but no natural zero-replay event and no OFF/ON delta. H2 explicit zero-replay control leaves OFF stuck at zero in 6/6 and restores speed/progress ON in 6/6. H3–H11 are absent. Runs at ~15 FPS and ~4 ms RTT do not establish requested role/latency coverage; client B as attacker was not run. This is defensive-control evidence, not natural-event validation. |
| R453 decoder boundary | **Fail for atomic packet rejection; containment only.** | Boundary cases: OFF 3/21, ON 24/0, `rejectedType=3`, `decoderFaults=20`. A valid prefix followed by a truncated tail throws out of bounds, but `handlerCalls=1`; `actionStarts=0` does not prove safe rejection because the sample repeats a duplicate request. `DecoderBoundary.wrap` catches around the generated callback, so it cannot undo a handler already invoked. The exact generated Net endpoint is absent from the branch, so a source patch would be guesswork. Minimal fix: stage decoded callbacks, validate the entire packet and side channels, then dispatch only after all validation succeeds. Obtain the exact generated endpoint and hash, then prove a fresh valid-prefix/truncated-tail packet produces zero handler calls and zero action starts. |
| R442 / R430 owner acknowledgement | **N2/N3 samples pass; overall gate remains open.** | N2 is 2/2 and N3 is 33/33 without failures in both owner directions. N5 is invalid in all directions (`preHoldOk=false`, `stressHeld=0`, failure: “N5 stress held nonzero”). Rerun N5 with a valid nonzero held-stress setup; do not infer the complete gate from N2/N3. |
| R447 ContactFeedback | **Hit path observed; no flag-specific visual difference shown.** | Four server hits (two OFF, two ON; −3 each) and one neon `fff096` ball per client were observed. At default flash, OFF and ON look the same. The ON hit path is exercised, but the receipt does not establish a user-visible OFF/ON distinction. |
| R449 DashCamera | **Partial; D5 only discriminates at the observed condition.** | D5 is 6/6 at swap+1 OFF (three writes) versus swap+2 ON (two writes). Observed FPS is about 15 despite 30/60 caps, so this is not separate frame-rate evidence. D6 does not discriminate (two applies plus two inverse cleanups, 12/12; one ON post-Custom apply); the two-frame window is short. D2-real is inconclusive: ON never dashed, predicted intents/adopts are zero, and the harness compares numeric phase with string `dash`. D7 has FOV 70 and Custom camera in both states. |

## Next evidence requested

1. R453: exact generated Net endpoint and hash plus a fresh-request valid-prefix/truncated-tail test showing whole-packet validation before any handler dispatch. Keep flag OFF until proven.
2. R442: rerun N5 with a valid nonzero held-stress setup in both owner directions.
3. R449: correct the D2 phase comparison and collect valid D2/D6 measured controls over an adequate window; report observed FPS separately from configured caps.
4. R457: complete missing H3–H11 and requested attacker/latency roles, retaining natural-event and explicit-control results separately.
5. R451: get Lead Dev's direction on the rig, then collect valid V1–V8 pose measurements. Do not modify the rig pending approval.
6. Keep all feature flags OFF. Review each corrected receipt as it arrives; no new product drops unless a receipt asks for one.

No code patch is proposed for R453 until the generated endpoint is available for inspection. The repair contract above is specific, but the current source snapshot cannot support a safe patch.
