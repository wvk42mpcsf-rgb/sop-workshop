---
tags: [roblox, starshard, test-plan, rig, performance]
owner: Codex
created: 2026-10-24 17:25 America/local
source: R462 in Lead Dev's AIs/Codex Inbox
---

# R462 — R451 rig and real-phone FPS plan

## Recommendation

For the immediate R451 retest, use a **disposable private test rig with Avatar Joint Upgrade off**, generated as a classic R15 Motor6D rig. This is the smallest, flag-off, no-product-code change and directly exercises the existing Motor6D-only pose path. It does not establish that R451 works on AJU production rigs. The separate `v40-pose-joints` proposal is the proper follow-up if live players use AnimationConstraint rigs; keep that branch and VictimReaction disabled in saved configuration until its actual-engine acceptance is complete.

Do not silently substitute a classic rig and call the shipping rig fixed. Record the rig backend in every receipt and report the two acceptance scopes separately.

## CRD proof for the fixture

1. In a fresh disposable private copy, log the same target test model before changing its rig source: place/version, avatar rig type, and descendant counts for `Motor6D`, `AnimationConstraint`, and `BallSocketConstraint`. The current AJU fixture should reproduce `Motor6D=0` and nonzero AnimationConstraints. Include names/paths for the pose joints.
2. Build a separate R15 test fixture with AJU disabled for that rig. Before it enters the test, assert `Motor6D=0` on the untouched baseline; after creation, assert `Motor6D>0`, with the exact expected pose joints (`Root`, `Waist`, shoulders) found as Motor6Ds. Also assert the rig is R15 and record all three joint-class counts. Fail closed if any expected joint is missing; a generic nonzero count alone is insufficient.
3. Run the same harness, asset, timing, both clients, and R451 cases on that fixture. Keep the saved `VictimReaction.Enabled=false`; any ON positive control must be a temporary, isolated test-session override that is reverted automatically. Verify OFF shows no flinch, ON shows the authored pose on supported joints, and existing reduced-motion, authored-M1, KO/ragdoll, and stance-return guards still pass. Preserve per-client event counts and before/after transforms.
4. In the receipt, label this **Motor6D-fixture acceptance only**. For AJU coverage, separately run the `v40-pose-joints` path with expected `Motor6D=0`, nonzero AnimationConstraints, and positive `RigJoint.find` results for the same joints. Do not claim AJU compatibility from the fixture's `0 -> >0 Motor6D` result.

## Real-phone FPS procedure

Use a private versioned place and a physical lowest-tier target phone that CRD can access (prefer the actual Galaxy A06 if available; otherwise name the tested model). Do not use Studio emulation for the phone result. Compare the same device on baseline and candidate, with the same Roblox client version, graphics mode/level, display refresh setting, network, camera, spawn, and 2-player scenario. Record device/OS, thermal state, graphics setting, place version, FPS cap, ping, and memory.

Enable Roblox's mobile **Performance Stats** overlay and screen-record the overlay. After a 30-second warm-up, capture three 120-second runs per build: one in the hero picker with the roster previews loaded, one in idle gameplay, and one representative fight with the revised hero and ordinary contact effects. Read FPS and ping once per second; report the median and fifth percentile of those 1-second FPS samples, minimum, time below 20 FPS, and any crash/thermal throttling. Do not treat the client cap as measured FPS. After the short captures, run 10–15 minutes of active play to check for thermal decline.

**Proposed pass gate (project target, not a Roblox platform guarantee):** median FPS at least 30; fifth percentile at least 24; no three consecutive one-second samples below 20; no crash or sustained downward thermal trend; candidate median and fifth percentile each at least 90% of same-device baseline. If baseline is already below an absolute threshold, report that separately and require no more than a 10% regression; do not label the candidate an absolute 30-FPS pass. Attach the overlay capture and raw per-second values. Roblox recommends testing on hardware and watching for thermal throttling over a 10–15 minute active session ([hardware testing](https://create.roblox.com/docs/performance-optimization/test-on-hardware)); its Performance Stats overlay exposes FPS, memory, and ping.

## Scope

This is a test plan only. No rig, code, place, or flag was changed; no Studio session was run. Upload, merge, publish, spending, and `.rbxlx` overwrite remain out of scope.
