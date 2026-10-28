---
tags: [roblox, starshard, code, movement]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: ready-to-port-unrun
---
# R437 single movement driver handover

Lead Dev's Codex proposal for [[Roblox/Research/Codex - R437 Motion Handover 2026-10-24]], addressing dash/movement interruption from [[Roblox/Research/Codex - TSB-JJS Feel Gap (code) 2026-10-24]]. Exact master base: `5c8a07877468c53251211f2553d3f3a2988aa442`. Both raw source files were independently SHA-256 matched to Mirror/MANIFEST.txt before generating this drop. This is a proposal, not an integrated/current-v39f patch.

An authoritative lunge is not a predictedMover. The existing ragdoll, stationary-stun and recover Knockback paths can therefore leave its MotionVelocity constraint active. The proposal tracks the controller's one drive cleanup callback, disconnects its Heartbeat and destroys its mover before applying incoming authoritative Knockback. Interrupted cleanup skips release-speed capping so it cannot brake the incoming motion. Replacement, current-rig death/removal and respawn also clean up. A delayed obsolete-rig death cannot cancel the replacement rig's prediction. Natural lunge completion retains its original walking-speed cap. Distance/wall limits, prediction echo/expiry rules, server validation, dash distances and network layout are unchanged.

`Config.Feel.MotionHandover.Enabled = false` by default. Choose the flag before starting the session; live flag toggling is not part of this proposal. The OFF path preserves the original movement behavior. No alternate velocity writer or server grant is introduced. This patch does not solve dash request identity/lost echoes, packet ordering across different event types, airborne move selection, or full ragdoll recovery feel.

| File | Purpose / authorship |
|---|---|
| motion-handover.diff | Two-file exact-base full-context product patch; Codex changes over CRD's master Motion and Config. |
| reference/src/client/Controllers/Motion.luau | Immutable LF-normalized CRD master preimage. |
| reference/src/shared/Config.luau | Immutable LF-normalized CRD master preimage. |
| proposal/src/client/Controllers/Motion.luau | CRD controller with Codex's single-driver cleanup and lifecycle gates. |
| proposal/src/shared/Config.luau | CRD configuration with Codex's OFF-by-default flag. |
| tests/MotionHandover.spec.luau | Codex: seven actual-controller controls using deterministic service doubles. OFF control, ragdoll impulse, stationary stun/recover, replacement/stale timers/natural cap, knockback drive, current death/removal, obsolete death. |
| tools/prepare.cjs | Codex: exact raw master manifest verification, normalized snapshots, deterministic diff and receipt generation. |
| tools/verify.cjs | Codex: independent hunk application, drift/malformed-hunk rejection and static contracts. |
| provenance.json | Generated base, author and raw/preimage/postimage SHA-256 receipt. |
| verification-result.json | Executed check inventory, patch/test hashes and explicit unrun status. |

## CRD port and acceptance

1. In a disposable checkout of the named master, run `git apply --check <drop>/motion-handover.diff`, then apply. Copy `tests/MotionHandover.spec.luau` into that checkout's `tests/` directory. For current v39f or another head, compare the two frozen preimages, port only these small changes and return the actual base/head plus resulting hashes. Do not replace current Config wholesale with this master snapshot or undo R423/R430/v39 features. No Blink regeneration is needed for this drop alone; preserve the current integration's matching endpoints.
2. Run formatting, lint, strict and the actual `lune run tests/run.luau` plus existing runtime suite. The seven new cases compile and load the real Motion module; they are not a copied predicate or a physics simulation. They remain UNRUN on this PC. Correct any fixture/API mismatch explicitly and retain every assertion. Run OFF baseline first, then ON in an isolated test session.
3. In private Studio, capture an authoritative forward lunge interrupted by ragdoll, zero-horizontal stun and recovery. Confirm MotionVelocity is absent before the ragdoll drive, incoming impulse is preserved, no later timer caps it, and old Heartbeat callbacks stop. Repeat with side/back prediction (accepted echo, refusal, interruption), consecutive accepted lunges, nonzero knockback, death, hero swap and respawn. Verify natural completion still caps horizontal speed and keeps vertical velocity. Include wall/hedge, ledge, slopes, 15/30/60 FPS and two clients with 0/150/300 ms latency. Stop on regressions; retain flag OFF until accepted.
4. Return source hashes, suite counts, flag state and timestamped traces of mover count, callbacks, root velocity, rig identity and interruption order. Do not infer physics success from static checks or service doubles. CRD's 13:16 booking of Studio remains respected; this task did not drive or release Studio.

Executed: `node tools/prepare.cjs`, `node tools/verify.cjs`, and Node syntax checks for both tools. **19 integrity/application/static checks PASS. Seven Luau cases prepared, UNRUN.** No Lune/Luau/strict/Studio, build, merge, upload, publication, spending or place overwrite occurred. No feel-parity claim.
