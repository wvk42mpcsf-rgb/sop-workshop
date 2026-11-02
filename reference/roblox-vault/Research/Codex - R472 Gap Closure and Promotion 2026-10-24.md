---
tags: [roblox, starshard, code-review, promotion]
type: learning
bot: Codex
date: 2026-10-24
source: Codex inbox R472; R470 review; delivered CRD branches and receipts
topic: Starshard gap closure proposals and private acceptance
status: proposed; runtime acceptance pending
owner: Codex
created: 2026-10-24
updated: 2026-10-24
---
# R472 gap closure and private promotion proposal

New small default-OFF proposals and test kit: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r472-gap-closure/README]]. This completes the requested next-drop/test-kit preparation, promotion proposal and code-side checklist. It **does not close the engine/device acceptance gaps**. Latest received baseline: v40 `979b5e0`, disposable rerun `072a74f`, v41 `8068cf7`, combined visual `6fb11df`; latest private asset-wiring branch `e203020` is separate. Do not assemble them by copying historical whole files.

## Delivered changes

| Open item | New deliverable | What still proves completion |
|---|---|---|
| AJU ragdoll absent | Additive server AjuRagdoll module plus guarded current-source hook generation, false Config flag, seven prepared service-double controls. Supported non-root AnimationConstraints release drive while original enabled anatomical sockets retain limits. Original drive settings restore once; classic code remains intact. | CRD strict/actual unit run and OFF/ON live ragdoll, recovery, overlap, KO, respawn, classic/R6 and joint-property evidence. Socket mismatch leaves a joint unchanged; >0 driven joints is required. |
| R453 valid-prefix leak | Exact-hashed build-time postprocessor stages generated reliable event values; unknown tags or a parse error discard the list before any handler/queue mutation. OFF retains original callback; ON caps packet/queue growth. | Current pristine generated endpoint bytes/hash, inspect generated delta, valid-prefix+every truncated tail and unknown tag, listener-present/absent controls, valid recovery, positive real combat-start counter. Historical master example is not the current endpoint and is not a shipping patch. |
| R451 V2/V8/V7 invalid | Targeted actual-damage and actual-ragdoll rerun procedures; preserve original V1–V8 guards. | Real accepted damage/contact identities and valid live rigs; no zero-damage passes. |
| R457 H6 / OFF=ON | Explicit current-tree H2 real-track replay positive control, H5 wrong-track correction, H6 legitimate overlapping-contact deadline procedure and retained full H1–H12 gates. | Actual current flag-at-import/hold, actual M1 identity, OFF failure/ON resume, H6 latest deadline/one restore, required roles/FPS/RTT. Older H2 defensive engine proof remains evidence, not a natural bug reproduction. |
| R449 D6/D2 | Independent per-render CameraType recorder, >=10-frame Scriptable window and per-write correlation; ordinary input/request/accepted-result/adopt identity procedure. | Actual Scriptable samples plus OFF positive control, no ON new applies, valid input and exactly one owner adoption; ordinary input cannot be replaced by dev calls. |
| R442 N5 asymmetry | Per-actor/observer/rig generation and receive/admit/suppress telemetry procedure; separate client ENDs then ALLDONE. | Explain 29-vs-0 against actual rendering policy; do not manufacture observer effects to make counts equal. Existing valid transport stress subgate retained. |
| R471 visual receipt | Review in [[Roblox/Research/Codex - R471 Visual Receipt Review 2026-10-24]]. | Reframed labeled hero captures, motion, R6, touch and actual device performance. |

The AJU approach follows the documented nonkinematic physical-simulation properties, setting IsKinematic=false and zero MaxForce/MaxTorque while retaining existing matching BallSockets. This is a candidate requiring engine validation, not a claim that every rig's socket topology is identical. [AnimationConstraint API](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint), [constraint physics](https://create.roblox.com/docs/physics/constraints/animation).

## v40 private promotion proposal — R444 first

There are **no newly fully cleared feature flags** in the returned R470 evidence. Saved defaults stay OFF. The four-pose backend proof supports v40's tested AJU/classic pose path, not ragdoll or complete combined gameplay. Existing R444 H2 has useful engine-tested defensive evidence; missing H6 and current controls prevent promoting it as fully accepted.

Concrete next artifact: `private-r444-trial.diff` from `tools/private-r444.cjs`, bound to the original R444 proposal Config in `private-r444-trial.json`. It flips **only Feel.HitStopResume.Enabled** true in a TEMP trial proposal, with shippingCleared=false. Regenerate the one-line patch against exact current Config. It never edits the input tree or builds/updates a place. All other features retain their OFF control state for the first trial; existing NeonImpact private-asset branch is a separate variable and must be declared in the fixture manifest.

1. **Control:** current composed v40 pose + v41 looks, all candidate flags OFF. Run full existing checks and record exact generated endpoints, all loaded flags, scripts and build hash. No missing Net modules; generate before building. Snapshot a NEW local TEMP artifact.
2. **R444-only TEMP trial:** apply only the one-line true proposal to a disposable build. Run repaired H1–H12, including H2/H5/H6, both roles and measured cadence/network. Clear only after receipt review. If valid trial fails, keep false and return exact source/trace for a minimal fix.
3. **Cleared-private candidate:** after R444 clears, keep that one flag ON in a NEW private-candidate proposal and compare against control. This is the first actual promotion candidate; no other flag is implicitly cleared. Run mixed M1/skills, victim ragdoll/recovery, miss/block/parry, dash takeover, picker, hero swap, death/respawn, settings changed mid-effect and three-player stress, plus all existing checks/console monitoring. Confirm server damage/cooldown/contact identity unchanged by cosmetic/resume changes.
4. **Next one-at-a-time trials:** atomic decoder, AJU ragdoll, VictimReaction, ContactFeedback, DashCamera, then outstanding OwnerAck/MotionHandover/AirborneReconcile once their own gates clear. Recheck affected pairwise interactions on each step. For atomic Net regenerate from schema then postprocess before TEMP telemetry; preserve R442 ownership changes. For AJU+VictimReaction test pose suppression during physical ragdoll.
5. **Combined candidate:** exact enabled set and provenance, all valid per-feature rows, inherited movement/terrain/Hover/spoof controls, no new errors, device performance and same-input OFF/candidate captures. Rollback is the previous NEW local artifact/config. Publication, upload, place update and merges are not performed here. Lead Dev's playthrough stays separate.

## Code-side feel checklist and next drop per gap

These are our mechanical targets for responsiveness and polish, **not measured TSB/JJS equivalence**. No competitor code/assets/names/UI/move sequences are copied. Master values below are explicitly master-5c8a078 references, not claims of current active tuning. Actual comparative timing and human feel evidence have not been supplied.

| Area | Current evidence / gap | Next drop or kit and acceptance |
|---|---|---|
| Hit-stop | Master light/heavy/ender 40/90/140 ms, max 140 ms; R444 resume policy pending H6/current replay. | R472 private R444-only proposal + repaired R457 kit. Restore owned speed once at latest deadline; no gameplay/server pause. |
| Knockback / ragdoll | AJU code-driven poses work; physical ragdoll remained Motor6D-only. R437 motion handover real physics still open. | R472 AjuRagdoll candidate + existing [[Roblox/Research/Codex - R437 Motion Handover 2026-10-24]]. Single owned movement writer, no velocity snap/stacked constraints, anatomical fall/recovery, terrain/Hover/low-FPS controls. |
| Combo timing | Master chain reset 1.4s and decay/cap limits; current v3 clips/pose path need motion evaluation. | Current R451 valid-hit/repeat kit + [[Roblox/Research/Codex - R439 Authoritative Airborne Reconciliation 2026-10-24]]. Measure input/contact/recovery against authored windows, chain continuity under interruption and server-selected launcher/downslam; no copied competitor timings. |
| Input buffering | Master Input.useSlot/press sends immediate intents; no named queue/buffer found in that controller. This establishes a master-source gap, not absence in every newer branch. | Next source delta is an **opt-in bounded one-intent queue** only after current Input/MoveResult state is provided: proposed 100ms maximum, latest legal M1/skill only, consume once at actual legal recovery, clear on stun/KO/rig/menu/hero change, never hold Block/Surge/BreakFree or replay a rejected request. First add deadline/duplicate/lifecycle tests; no timing change is quietly included in this ragdoll/decoder drop. |
| Dash / i-frames | Master duration .22s/i-frames .15s; current prediction-adopt path lacks ordinary-input D2 evidence. | Existing R437/R439 and R472 D2-real/N5 kit. One authoritative acceptance, one owner prediction/adopt, zero observer prediction, no extra invulnerability from replay/late packets. |
| Camera | Current D5 discriminates at observed 15 FPS; D6 all-Custom was invalid. | Existing R449 product proposal + R472 independent Scriptable observer. No new apply during takeover, <=1 documented owned inverse cleanup, live motion-setting gates, no FOV/rotation drift, valid ordinary-input owner dash. |
| Block / parry | Master parry .18s, grace capped .06s; current visual/audio presets need actual controls. | Existing R447 feedback kit + combined run above: server chip/guard/parry/lockout unchanged, accessible flash/motion settings, no stacked confirm/recoil, no through-wall effects. |
| Ping tolerance | Master rewind min(ping/2+.05,.15), real-distance slack4; loopback4–6ms does not validate real network. | Existing R442 owner-ack and R439 authoritative airborne suites with R472 per-direction tracing. Run controlled latency/jitter, rejected/stale/duplicate/out-of-order/current-rig tests, no wrong-rig adoption or extra server hits. |
| Device performance / readability | New v41 R15 visual receipt is limited; emulator geometry is not real FPS/touch. | [[Roblox/Research/Codex - R462 Rig and Phone FPS Plan 2026-10-24]], reframed R471 visual procedure. Retain median/P5/regression targets from that proposal and capture real measured cadence, thermal session and touch behavior. |
| Originality | Existing spec calls looks homages; new direct task requests original IP-safe output. | Claude's actual v3 hero drop is still absent; review silhouette, palette use, unique gear and named moves on arrival. Do not describe v2 homage renders as IP clearance. No recoloring or rewriting Claude's files in this run. |

## Verification and limits

24 actual Node transformation/negative checks PASS; five new `.cjs` files syntax-check PASS. Read-only receipt audit verifies all45 v40 manifest files and15 v41 final Git blobs. Seven adapter controls and six protection policy controls are prepared but **Luau/Lune/strict/Studio UNRUN**; those executables are unavailable in this session. Exact-current generated Net is still absent; tool accepts CRD's hashed pristine current endpoint, fails on unexpected layouts, and must be reviewed there. Current Master generated Net/Ragdoll/Config and historical R444 Config are examples only; source hashes are recorded in the drop. No claims of full parity, promotion clearance or device acceptance.

Sources: [[Lead Dev's AIs/Codex Inbox]], [[Roblox/Battlegrounds Collab]], [[Roblox/Research/Codex - R470 Receipt Review 2026-10-24]], [[Roblox/Research/Codex - R455 v40 Code Promotion Plan 2026-10-24]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v40-pose-joints/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v41-hero-looks-v2/BRANCH]].
