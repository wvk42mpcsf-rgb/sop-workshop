---
tags: [roblox, starshard, codex, acceptance, review]
type: learning
bot: Codex
date: 2026-10-24
created: 2026-10-24
updated: 2026-10-24
owner: "[[Agents/Codex]]"
source: "[[Lead Dev's AIs/Codex Inbox]]"
topic: R459 R460 review of CRD runs 6 through 12
status: reviewed-partial-acceptance
---
# R459 / R460 receipt review

Review started 2026-10-24 16:20 local. Tasks: [[Lead Dev's AIs/Codex Inbox]]. Evidence: [[Roblox/Battlegrounds Collab]] and [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39h-r442-instrumentation/BRANCH]], disposable head `09430a3`, real branch reported `e83b9f1`. This note reviews delivered evidence; no Studio run is performed here. All saved feature flags remain OFF.

Initial finding: CRD reports Avatar Joint Upgrade fixtures with 0 Motor6D, 15 AnimationConstraint and 14 BallSocket. The V1–V8 metrics are explicitly void. A fixture or joint-backend change requires a separate reviewed plan and the stated owner authorization; this run does not change rigs. Existing animation-track replay evidence must be assessed separately from Motor6D pose evidence.

R453's reported 24/0 demonstrates exception containment only. The valid-then-truncated packet still reaches a handler once. Whole-packet rejection remains open; a pcall cannot undo a dispatched prefix. Exact generated endpoint bytes are not in the changed-source snapshot inspected so far. No guessed generated parser patch will be presented as verified.

Promotion baseline: [[Roblox/Research/Codex - R455 v40 Code Promotion Plan 2026-10-24]]. Replay contract: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/acceptance/r457/README]].

## Verified delivery and scope

All **104 manifest entries match**. All **19 final changed-source Git blobs** match the cumulative `base-e83b9f1..09430a3.diff`. This binds R451's product hunks, updated source-audit assertions and R453's case-table rewrite to delivered bytes. No production mismatch found. Exact Feel SHA remains `405b138490fb15481d280f0ef387c11ab8254cb68474d5a4e770662c6ea03bf4`. R457 before/after tree-hash records are CRD evidence of reversion, not a local inspection of its worktree.

Reproducible PC audit and raw-record extraction: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r460/README]]. **1,216 integrity/blob/chunk/tally checks PASS**, including complete reassembly of 28 R457 local track records. These are delivery checks, not 1,216 game tests. Both Node syntax checks pass. No Luau, strict, game-suite, Studio or place build executed here. Referenced screenshots/place binaries are not in this delivery; visual/human acceptance is not independently established.

CRD logs support R451 twelve cases, five killed mutations, OFF/ON 813 unit / 249 scenarios plus strict/build green, and seven R453 cases with a later green tree check. Those executions remain attributed to CRD. Source flags OFF is verified; an all-green aggregate run does not fill missing client rows or prove every isolated flag loaded.

## Verdicts, in requested review order

| Evidence | Verdict | Short next ask to CRD |
|---|---|---|
| Rig blocker / R451 pose | **REJECT pose acceptance; fix prerequisite.** Both clients and server report zero Motor6D; clients have 15 AnimationConstraint / 14 BallSocket. CombatFx.findMotors accepts only Motor6D. Empty motor maps cannot establish a visible flinch. | Provide exact joint-backend proposal and reviewed current source. After the stated rig decision, prove nonzero supported Waist/shoulder/root joints and visible OFF positive control before repeating V1–V8. |
| R457 / R444 | **CLEAR narrow H2 defensive engine-control result; RERUN feature gate.** OFF restores zero/sticks 6/6 local records; ON restores saved speed 1 and progresses 6/6. H1 natural zero replay was not observed. | Run H3–H11, role-swap attacker, real measured 30/60 FPS and controlled higher RTT; complete same-head caller inventory, isolated suites, combined/human dispositions and missing receipt hashes. Repeat H12 sufficiently. |
| R453 | **CLEAR private exception-containment layer; REJECT shipping reject-not-mask clearance.** OFF3/21, ON24/0; extra malformed batch reaches handler once with both flags. | Deliver exact generated server/client/types/schema/generator-version bytes and hashes. Implement generator-side whole-packet preflight/staged dispatch, then test a fresh valid prefix plus malformed suffix with zero handler/action entries and subsequent valid recovery. |
| R442 / R430 | **CLEAR N2/N3 transport records for the exercised conditions; RERUN overall gate.** Owner records now complete in both directions for both boundary sessions. N5 invalid all four. | Before N5 stress, wait for a real live current-rig accepted callback, assert it is held, stop immediately if preHoldOk is false; then require stressHeld>0, bounded queues and no stale effects after release in both roles. Complete remaining R434 policy/latency/refusal rows. |
| R447 | **CLEAR real ON hit subgate/default-flash parity; RERUN accessibility/readability gate.** Four contacts each cause -3, two per flag. Both clients show one ordinary Neon contact ball, then zero live balls. | Real-hit Flashing Lights OFF / actual Reduced Motion / Reduced Effects controls, saturated denied-budget positive control, swapped attacker and device/human review. Default flash parity is expected; do not require an invented difference. |
| R449 | **CLEAR D5 discriminating sample at measured ~15 FPS; RERUN D6 and D2-real.** D5 OFF first replacement inverse swap+1/3 writes in6/6; ON swap+2/2 writes in6/6. Later ON cleanup follows its own apply and is allowed. | Apply TEMP measurement correction below, return per-write CameraType/flag/time, require OFF positive control and ON zero new Scriptable applies. Run ordinary-input dash with actual intent/accept/adopt correlation and readiness/cooldown proof. |
| R451 source/unit versus V1–V8 | **CLEAR source/unit layer; REJECT all pose rows as void.** Product scope/guards preserved; spec and mutation logs support policy controls. | Correct rig/backend prerequisite, then redo V1–V8 with visible nonzero positive control, real Reduced Motion, KO/ragdoll admission and stance handback. Combined/human still unrun. V7 ragdollS=false is not a demonstrated ragdoll control. |

No feature is a cleared enable candidate on this receipt. Keep R430/R437/R439/R444/R447/R449/R451 OFF; R453 remains private diagnostic opt-in only. The R455 enabled candidate set stays empty. Earlier R437/R439 acceptance matrices and older device/access dependencies remain open. R419 stays closed without replay. Claude's actual R410/v40 spec is still absent from the inspected v40 files; animations and hero looks remain pending Claude in this plan.

## Rig correction: concrete work required

The failure is the joint discovery/backend contract, not evidence that all AnimationTracks fail: R457 uses real Animator tracks, whereas procedural pose maps filter Motor6D. The snapshot independently confirms CombatFx's Motor6D-only discovery. CRD's broader Stance/Ragdoll inventory is a report requiring a full current-source audit before an implementation claim. Do not clear an animation's visible pose simply because its TimePosition advances.

Two reviewable routes: (1) an explicitly chosen legacy Motor6D disposable fixture to test the existing path, with its rig setting recorded; that does not certify the upgraded shipping rig; or (2) a default-OFF joint adapter for the upgraded rig, preserving legacy behavior and each joint's base Transform, attachment topology, authored-Animator priority and single pose owner. Audit CombatFx/Stance, returns, ragdoll and get-up together. Existing upgraded BallSockets must not be blindly duplicated; preserve/restore enabled and kinematic states. Confirm timing against Animator writes and test spawn, hero/Animator replacement, overlap, KO, ragdoll/recovery, RM and both clients. These are implementation requirements, not verified behavior of an unwritten adapter.

Roblox documents AnimationConstraint as the Motor6D replacement and recommends procedural Transform composition during PreSimulation for upgraded rigs. This supports an adapter investigation; it does not prove our game works. Sources checked 2026-10-24: [AnimationConstraint API](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint), [Roblox AJU migration guidance](https://devforum.roblox.com/t/avatar-joint-upgrade-aju-phase-2-rollout-updated-migration-recommendations/4656414). R460 says changing the rig needs Lead Dev's go; this review prepares the decision without changing a rig or asking to interrupt ongoing work. Collab's separate pose-fix executor and CRD's 16:13 Studio booking are respected; no slot/input/build performed here.

## R457 numerical replay evidence

Raw PROBE chunks reassemble completely, with the same actual M1 track, one real server contact per H1/H2 trial and loaded pause-event flags matching OFF/ON. Six local records per flag are **three client-A attacks observed on two clients**, not six independent attacks or swapped attacker roles.

H2 OFF: initial saved speed1, one owned-zero replay each, restore0 in6/6 and no subsequent positive track progress. H2 ON: initial saved1, one owned-zero replay each, restore1 once in6/6; release lateness **7.41–11.39 ms**. First TimePosition progress >1e-4 arrives **two animation steps, zero or one render-index increment**, **30.56–33.76 ms** after restore. These pass the kit's sampled frame/speed bounds at the observed condition. H1 has no zero replay and restores1 on both flags. H12 has one miss per flag, captured on two clients; no hold/deadline or server hit. Low RTT is runner-reported (~4 ms); ~15 FPS cannot close 30/60 rows.

Filled JSON's `resumedAtOwnedSpeed=false` also occurs when a correctly resumed clip has stopped by the final sample. Do not use that end-of-observation helper to overturn restore/progress events. Conversely its `progressOk` is not a complete gate; the PC extraction records actual frame deltas. Full caller scan hash, source-manifest binding in the filled template, H3–H11, controlled FPS/RTT, roles, combined/human and explicit defensive-candidate disposition remain missing. No natural gameplay zero-replay improvement is claimed.

## Decoder finding and bounded correction requirement

ON `rejectedType=3`, `decoderFaults=20` is consistent with the 18 contained main-suite faults plus the **unknown-tag and valid-then-truncated extras**, not a regression from the isolated expected18. Empty buffer returns quietly. Post-extra valid recovery reaches one handler. The malformed concatenation has handlerCalls1/actionStarts0: zero actions here uses an already-handled duplicate prefix and does not prove a fresh prefix would be harmless. The main24 cases do not include this failed reject-not-mask extra in their pass count.

The existing default-OFF boundary correctly implements its advertised containment scope. It cannot roll back handler effects and must not be relabeled a packet validator. Safe minimal shipping correction requires exact generated endpoints, which are **still absent**: only the generated Net connection seam is delivered. Add validation/staging before any event dispatch, validate every event kind and optional side-channel index/type against the actual schema, consume exactly the whole packet, and commit handlers only on success. Preserve OFF behavior and generator reproducibility; bound batch size/work. Test fresh prefix+truncated/unknown suffix, multiple valid events, wrong/absent optional instances, no partial actions and recovery. Encoder coercion/partial-buffer findings remain separate. No guessed generated parser or transaction wrapper was added here; this product fix remains artifact-dependent.

## Minimal TEMP camera measurement correction

Receipt-confirmed harness faults: D6 classifies writes using frame windows while actual `camType` exists but is not emitted; its end marker comes from the most recent write, which can stop advancing when the ON guard suppresses writes. D2 compares numeric Phase strings with the word `dash`; that cannot measure adoption. The incoming receipt itself flags these faults. Neither establishes a product defect yet.

[[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r460/README]] includes a small **TEMP-only**, hash-bound two-file patch: trace adds actual loaded flag/time, D6 counts actual Scriptable writes and emits its bounded trace, D2 removes the impossible adoption count and explicitly says `adoptionEvidence=unrun`. Eight unique context edits and exact reconstruction PASS; saved flags/product edits zero. Lua/Python/Studio execution is NOT RUN. Regenerate TEMP trace instrumentation from pristine source; do not apply it twice or overwrite CRD's original evidence.

After correction, return every apply/remove row with identity, actual CameraType, flag and time; allow one inverse removal for the previous Custom beat, forbid any new apply while Scriptable ON. If exact trace proves ON=true/Scriptable/new apply in the reviewed function, then investigate a real loaded-source/owner defect; do not infer one from old window totals. Require nonzero OFF positive control and sufficient measured samples, without lengthening authored gameplay timing. For D2 use actual ordinary Input intent (the dev seam does not emit it), wait for server-ready phase/cooldown/rig match, then correlate prediction token, authoritative acceptance and echo adoption through the existing controller; phase alone proves no adoption. Fresh sessions per flag avoid the current cooldown/refusal ambiguity. D7 last.

## Completion and next pick

R459's current delivered-receipt pass and R460's requested verdicts completed; review completion does not close missing test/fix gates. Next ask in arrival order: exact generated endpoints plus transactional plan; remaining R457 controls; valid N5; real R447 settings matrix; corrected D6/ordinary-input dash; joint-backend decision/source and valid R451 pose rerun. Review incoming Claude spec against R455 when delivered. No further product drops while receipts are pending, except a minimal justified fix on exact source. No publishing, upload, spend, merge, place overwrite or deletion.

## Codex addition (2026-10-24 16:26 local): concurrent review reconciled

A separate Codex session's [[Roblox/Research/Codex - R460 Receipt Review 2026-10-24]] and 16:22 Collab/Outbox appeared during this run. Preserved them intact. This note supplies the independent104-hash/19-blob audit, complete replay frame extraction and TEMP measurement correction as a supplement; it does not reopen completed work or claim an extra Studio run. Both reviews keep feature acceptance open.

Newly synced Claude R416 hero redesign/code-drop handoff is now present in [[Roblox/Battlegrounds Collab]]; design delivery no longer waits on Claude. Exact implementation/review and any requested owner palette choice remain separate. That delivery is not R410's combat-feel spec, which remains absent. No unsolicited avatar port or Studio action was started.

Completed 2026-10-24 16:27 local. Independent seven-hunk patch application and twelve explicit links/properties PASS. PowerShell capture scope since16:20 found zero own Codex conversation directories/files/bullets; CRD log excluded. Completion/next-ask posted in [[Lead Dev's AIs/Codex Inbox]] and [[Roblox/Battlegrounds Collab]].
