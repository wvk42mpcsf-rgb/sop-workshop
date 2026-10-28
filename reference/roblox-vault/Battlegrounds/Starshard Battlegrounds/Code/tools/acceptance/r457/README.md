---
tags: [roblox, starshard, codex, acceptance, animation]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: prepared-engine-not-run
---
# R457 real-Animator replay kit

Author: Lead Dev's Codex. TEMP private-client acceptance instrumentation, not another product drop. R444 remains OFF in saved source. Findings and caller-policy proof: [[Roblox/Research/Codex - R457 Animator Replay Gate 2026-10-24]]. Promotion plan: [[Roblox/Research/Codex - R455 v40 Code Promotion Plan 2026-10-24]].

| File | Purpose / author |
|---|---|
| ReplayProbe.luau | Codex Studio/client/attribute-gated telemetry, exact cached-M1 identity, optional explicit engine replay control, 512-event bound, two-second observation timeout and disconnect. No remotes, uploads or automatic verdict. |
| prepare.cjs | Codex exact-source SHA verification; six unique reversible telemetry edits to delivered 4f05cbf Feel. Writes only this kit's TEMP copy and static report. Refuses newer bytes for review before rebasing. |
| temp/src/client/Vfx/Feel.luau | Generated CRD/Codex delivered Feel plus Codex TEMP instrumentation; never copy to a product branch. |
| receipt.not_run.json | Codex twelve-row OFF/ON, both-role, 30/60 FPS, low/high RTT, three-repeat receipt contract; observed fields null. Copy to a new results name when running; preserve this template. |
| verification-result.json | Generated source/instrumentation integrity results; Luau, strict and Studio explicitly not_run. |
| README.md | Codex setup, numbers, control procedures and review contract. |

## Disposable setup

Run `node tools/acceptance/r457/prepare.cjs` from Code (or `node prepare.cjs` here). Only the delivered Feel SHA `405b138490fb15481d280f0ef387c11ab8254cb68474d5a4e770662c6ea03bf4` is accepted. For a newer CRD tree first provide full head/hash/diff, re-review retained R449/R451 changes and adapt these six telemetry-only hooks; never overwrite current whole files. Save the original bytes, source/generator hashes and current full caller search. No place build or overwrite is part of this kit.

In CRD's authorized disposable private Studio client, map ReplayProbe to `src/client/Test/ReplayProbe.luau`, the generated TEMP Feel to its matching Vfx location, and set `workspace.R457ReplayProbe=true` **before client modules load**. Other private test drivers should be disabled. Temporarily set only HitStopResume OFF for the first clean session, then ON in a fresh session. Keep R447/R449/R451 and all unrelated promotion flags fixed and documented. No source default is promoted. Do not reuse a post-LoadCharacter unready fighter.

At the actual current `M1Anim.play` call, add a TEMP read-only hook immediately before `loaded:Play(cfg.FadeIn, 1, speed)`; require this same Probe once under the same Studio/attribute gate. Pass the real variables from the current caller:

```luau
if ReplayProbe then ReplayProbe.m1Called(model, loaded, speed, name) end
```

This binds an operator-armed row to the actual cached, loaded M1 AnimationTrack. Do not substitute an idle track, new Animator, fake track, synthetic HitFx, or direct Feel.hitStop for the primary H1/H2 trials. Record the current caller hunk and actual Play arguments. Arm with `Probe.arm("H1-OFF-A-30-low-1", "natural", actualAttackerModel)` before ordinary M1 input, then land a server-accepted hit on a ready living opponent. Identify attacker/contact/rig generation with anonymous labels; record damage/contact and the Feel deadline event proving real hit-stop reached that SAME track. Missing Length, no hold, no contact, wrong model or no authored M1 makes the sample INVALID. Repeat on the observer with its actual local Animator/track; the two clients' object references are distinct.

After at least three post-resume animation steps (within two seconds), call `Probe.finish()` and serialize returned data locally with HttpService:JSONEncode. The result contains clip labels and numeric telemetry, no player names/IDs. Record contact/health and source/settings separately using anonymous roles. All connections disconnect at finish or timeout; overflow/timeout during the required interval is INVALID. The probe never sets flags, spawns a model, sends a remote or drives an M1 input. Its only playback write is the explicitly armed H2 control below.

## Discriminating replay and frame measurements

H1 mode `natural`: ordinary cached-M1 gameplay replay only. Record every `m1_play_call`, `replay_entry`, `pause_before/after`, `worker_release`, `restore_before/after`, PreAnimation and PreRender. A replay event before the original hold, or after its deadline, does not prove owned-zero replay. If ordinary gameplay produces no such replay, mark **NOT OBSERVED**, not failed and not a proven gameplay improvement.

H2 mode `owned_zero`: use the SAME ordinary accepted M1 hit as H1. After Feel's actual pause, Probe defers one `track:Play(0, 1, 0)` on that SAME real cached track before the real hold expires. It does not synthesize Animator.AnimationPlayed. Require `injected_play_zero` → real `replay_entry` at zero with prior saved speed S>0 → release. This is an explicit engine boundary control, not evidence that current gameplay naturally supplies zero. `injection_invalid`, absent event or hold already expired makes the row INVALID; do not lengthen gameplay hold to make it pass. Report the distinction even if H2 reproduces OFF failure.

Use S from the first `pause_before.saved` (not assumed 1). Capture the most recent actual `deadline`; repeated hit-stop may extend it. For each complete row compute:

- restore speed from `restore_after.speed`, saved restore target and count of restore assignments; tolerance **1e-4**. H2 OFF must show the discriminating legacy target 0; ON must restore S once. If OFF already restores S or the event arrived at nonzero, H2 does not discriminate the proposed zero-replay behavior.
- release lateness = `restore_after.t - latestDeadline`; **no restore earlier than deadline minus 1 ms**, except the documented model-removal control. Require ordinary live-track restore no later than **two measured render intervals + 5 ms** after deadline. A long scheduler stall is PARTIAL and rerun at controlled FPS, never erase it.
- numeric resume frame: report `restore_after.render`, `restore_after.animation`, then the first subsequent PreAnimation sample whose TimePosition advances in the expected direction by **>1e-4 s**, and its render/animation indexes and time. Require progress by **two animation steps and two rendered frames** after restore; report the actual deltas, not only a boolean. Use a clip away from end/loop, with remaining animation time > three frame intervals times speed. No looping or stopped-track wrap can count as progress. PreRender indexes label sampled client frames, not a GPU presentation timestamp; attach a short local clip for visible pose resumption.
- held track Speed remains within **1e-4** of zero at sampled pause/held steps; after the last re-freeze event TimePosition drift ≤ **1e-3 s** until release. Play resets TimePosition; do not count that explicit discontinuity as drift. No extension/change to authored freeze duration, contact/damage/cooldown/physics clocks versus OFF baseline (same authored values; engine observation ± one measured server step).

At least three independent trials per flag/role/FPS/RTT condition, with anonymous two-client evidence. Record measured frame intervals and measured RTT/jitter, configured delay separately. A 13–15 FPS run cannot close 30/60 FPS rows. Do H1/H2 before lifecycle rows; fresh ready sessions after removal/replacement. Return all raw small records, hash-bound clips/logs and errors, including pre-existing console noise.

## Twelve-row receipt contract

| Row | Real control and expected OFF / ON |
|---|---|
| H1 natural | Ordinary ready-target M1 contact; track frozen/restored. Repeat actual legal cached replay if it occurs. Natural owned-zero occurrence reported separately from explicit H2; no fabricated repeat input bypass. |
| H2 owned-zero | Above exact replay. OFF saved target becomes 0; ON preserves initial S>0 and resumes within frame/speed bounds. Actual Animator callbacks required. |
| H3 nonzero replay | During an actual hold, explicitly replay same track with speed **1.25**, recording that Play call; event must observe it. Both flags restore **1.25** within bounds. Control-only injection, not natural evidence. |
| H4 initial pause | Explicitly pause a real secondary loaded playing track at zero BEFORE real M1 hit-stop; both leave it zero. Do not use this secondary track to claim H1/H2. Operator captures secondary identity separately. |
| H5 new track | Start a second real track at **0.75** during hold; both pause it and restore **0.75**. Instrument a separate targeted row/probe binding for that track; require actual Animator event. |
| H6 overlap | Second real accepted hit extends current hold while original M1 track remains playing. Both release at latest deadline once; ON retains S across zero replay. No duplicate restore, listener or stale worker. If no legitimate overlap can be arranged, UNRUN, not synthetic PASS. |
| H7 external speed | Explicit `AdjustSpeed(0.5)` after Feel pause, without replay: both preserve **0.5**, zero Feel restore assignments for that track; distinguish deliberate external write from resume. |
| H8 stopped | Stop target before expiry: both leave IsPlaying false, zero restore assignments and no restart. |
| H9 model removal | Remove only own disposable fixture with CRD authorization; worker/listener releases, no error, no stale new-rig writes. Early restoration here is inherited behavior, not an ordinary timing pass. No deleting place assets or other agents' notes. |
| H10 Animator replacement | In a fresh disposable fixture replace Animator during hold; no error/stale new-Animator write, old subscription retires after expiry. Any inherited safety fault keeps promotion open; do not expand R444 scope silently. |
| H11 captured policy | Flip temporary config only after first pause; current hold follows captured flag, next fresh hold follows new flag. Record initial, flip and next loaded values; restore OFF saved source. |
| H12 baseline | Real M1 miss/no contact and ordinary successful hit without replay; OFF/ON parity outside guard, server values unchanged, no extra presentation event/camera/audio. Recheck H2 and normal hit with accepted combined R449/R451 stack separately when available. |

Probe automatically records only its one selected track per row. H3–H11 actions are **manual TEMP controls**, not implemented by the probe. Extend targeted binding/telemetry explicitly for secondary-track controls, recording the small diff and hash; never silently mix multiple tracks. Record listener counts through TEMP local counters around Connect/Disconnect if testing subscriber cardinality; event absence alone cannot prove disconnection. Check policy at latest full source, all nine actual-Feel unit cases, strict and suites OFF/ON. This kit's Node checks do not execute Luau or any engine row.

A single complete signed-by-runner receipt may clear **R444's feature enable-candidate gate** only when the source/caller audit, all valid applicable controls, clean isolated OFF/ON suites, timing, listener, baseline/combined policy evidence and relevant human/device decisions pass. If H1 never exposes owned-zero, explicitly accept it as a defensive engine-tested candidate before clearance; do not claim observed feel improvement. That receipt changes a review verdict, not the saved flag. Merge, default changes, uploads or publishing remain separate owner decisions. Any missing/invalid row stays OPEN.

API references checked 2026-10-24: [AnimationTrack](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack), [Animator](https://create.roblox.com/docs/reference/engine/classes/Animator), [RunService](https://create.roblox.com/docs/reference/engine/classes/RunService). API documentation supplies the telemetry surfaces; it does not establish this replay in the game.
