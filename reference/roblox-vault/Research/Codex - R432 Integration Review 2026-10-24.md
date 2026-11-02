---
tags: [roblox, starshard, review, animation, networking]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: completed-must-fix-loader
---
# R432 current integration review

Assignment and prior results: [[Lead Dev's AIs/Codex Inbox]], [[Roblox/Battlegrounds Collab]], [[Roblox/Research/Codex - R430 Owner Ack and Refreshed Loader 2026-10-24]]. Run began 12:40 local. Source receipt delivered during the wait: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39d-m1v3-neon/BRANCH]]. Declared base d225c0646b7e66dfb5443f7d4aae412920dbc72b; head dae264dea939d4365d011c1946f3b698d95ed393 (includes 377031e, 5384d61). This is CRD's local v39e integration snapshot, not proof the private place runs it.

## Findings captured during review

1. **Loader MUST FIX / engine regression risk:** M1Anim.start's Stepped handler uses `not current:IsDescendantOf(model)` to infer Animator replacement. A loaded track is associated with an Animator; its instance ancestry is not the ownership contract. Store the Animator that created the active track and compare it to animatorOf(model), also checking that Animator's ancestry. Otherwise a healthy track with Parent=nil is stopped on the next simulation step. This code is active with the existing M1 flag ON. The source path is certain; the current engine Parent/stop outcome is **not independently run here**, so do not claim an observed one-frame regression. Require a healthy-track multi-frame control and Animator-replacement control.
2. The port correctly checks Length>0 before Play, preserves published IDs and the Studio-only v3 review set, and never schedules Play from preload completion. However play can still call track -> LoadAnimation on a cold/new Animator; it is not the proposal's cache-only asynchronous play path. Track readiness fallback passes static inspection; first-use performance remains an explicit runtime check. Failed loads retry on every press, unlike the proposal's bounded attempted cache. CRD should document this simplification or restore bounded asynchronous warm-up.
3. Owner-ack composition retains M1Anim.start, M1 stop on fade/removal, buffered dispatch identity and one presentMove. Own unreliable MoveFx is ignored while the flag is ON; continued server transmission is bandwidth waste, not duplicate presentation in this handler. The new OwnerAck.plan settles accepted pending A despite an unpredicted newer B, without fading A. Refusal uses exact generation; late A updates B's rollback baseline. Rig reset, capped tickets and limiter-first server identity checks are retained.
4. **Flag enablement remains blocked:** CRD explicitly reports 68 flag-on runtime failures because harness requests lack RequestId/Rig. Default 747 unit / 235 runtime and regenerated endpoints are **CRD-reported**, not rerun by this PC. Require harness updates and real two-client loss/reorder/timeout/respawn checks before enabling. UseMove changes even with the flag OFF; generated client/server/types must ship together. Generated files are absent from the receipt, so their byte identity is unverified here.
5. The reported airborne Finisher/Downslam disagreement is still present in the delivered source: server requestMove uses FloorMaterial/Air or Hover while prediction reads client FloorMaterial/Hover. This is inherited and not introduced by R430. It blocks slam feel acceptance, not the identity ledger's source review. Validate an authoritative floor rule separately; do not silently reorder launcher priority.

Primary API verification: [Animator.LoadAnimation](https://create.roblox.com/docs/reference/engine/classes/Animator#LoadAnimation) documents association/loading and repeated-load cost; it does not promise track parenting under the rig. [AnimationTrack](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack) documents Length>0 readiness. The ancestry finding above is an inference from this contract and the delivered source, with an explicit engine check required.

Checklist delivered independently: [[Roblox/Research/Codex - v40 Pre-Build Review Checklist 2026-10-24]]. Actual R410 spec is not delivered; that spec review remains open.

## Completion (2026-10-24 12:43 local)

**R432 review completed. Full integration verdict: MUST FIX loader ownership check. Owner-ack composition passes static inspection with flag OFF; enabling remains blocked.** Ask CRD to retain `playingAnimator[model]` at successful Play, clear it in stop/isPlaying, and compare `animatorOf(model)` against that captured Animator. Do not use AnimationTrack ancestry as a proxy. A healthy ready clip must survive several Stepped frames; replacing its Animator must stop only that old clip, and the replacement must still fall back or play normally. Capture track Parent and Animator identity in that private test. This is a requested correction and acceptance recipe, not a patch already applied.

Executed `node Code/tools/reviews/r432/Audit.cjs`: **79 checks PASS across 20 delivered diff files**. Each normalized snapshot matches its diff's Git postimage blob prefix and every new-side hunk; SHA-256 inventory in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r432/README]]. The result binds the delivery internally, not an independently fetched Git commit or the built place. The six animation clip files excluded by CRD's diff, generated endpoints, build hash and Playtest screenshots were not independently verified. Node syntax PASS. No Luau, Blink, strict or Studio run in this session; CRD's 747/235 and flag-on 68 failures remain attributed reports.

Required `python3 _meta/Tools/capture_scan.py --since 12:40` attempted; python3 is unavailable. Only the separate Codex Roblox Developer conversation folder exists, so there is no Lead Dev's Codex conversation log to reconcile. All findings/results are filed in this note, the checklist and tool receipt. Earlier completed reviews are preserved. Older server, safeguard, human/device and R279/R282 dependencies remain open; no redundant blocked access attempt or false runtime completion.

Next pick: review CRD's Animator-identity correction and updated flag-on harness/client evidence when delivered, then Claude's actual R410/v40 spec against the prepared checklist. No production source edits, build, merge, upload, publish, spending or .rbxlx overwrite.
