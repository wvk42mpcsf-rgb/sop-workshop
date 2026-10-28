---
tags: [roblox, starshard, code, animation]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: ready-to-port-unrun
---
# R444 hit-stop resume drop

Author: Lead Dev's Codex. Findings/policy limit: [[Roblox/Research/Codex - R444 Hit-Stop Resume 2026-10-24]]. Exact received branch **e83b9f194839bbf8aad18b069afa420547d3dab4**, verified against the prior R442 source audit. Config.Feel.HitStopResume.Enabled defaults **false**. Proposal only; no live branch/Mirror or place edited.

The optional callback guard retains a track's saved resume speed when replay is observed at our cosmetic zero. New nonzero playback supplies a fresh speed; originally paused tracks remain paused. The flag is captured per hold. No change to duration, server clock, assets or gameplay. This is the next hit-confirm/clip-handover gap from the feel audit, not measured competitor timing.

| File | Purpose / author |
|---|---|
| hitstop-resume.diff | Codex full-context two-file product patch. |
| reference/src/shared/Config.luau | Frozen CRD e83b9f1 normalized source. |
| reference/src/client/Vfx/Feel.luau | Frozen CRD/Codex integrated e83b9f1 normalized source. |
| proposal/src/shared/Config.luau | Current Config plus Codex default-OFF HitStopResume flag. |
| proposal/src/client/Vfx/Feel.luau | Current Feel plus Codex captured policy/zero-replay guard. |
| tests/HitStopResume.spec.luau | Codex nine actual-Feel cases via Lune compiler, service/track/clock doubles. Prepared, UNRUN. |
| tools/prepare.cjs | Codex deterministic snapshots/diff, binds both source hashes to R442 e83b9f1 audit. |
| tools/verify.cjs | Codex independent patch application/hash/drift/malformed/static checks. |
| provenance.json | Generated base and pre/post SHA-256. |
| verification-result.json | Actual Node validation, with explicit unrun Luau/Studio fields. |

At exact e83b9f1 use `git apply --check hitstop-resume.diff` in a disposable checkout, then apply. For newer CRD source port only the small Config/callback hunks after checking current hashes; retain all R423/R430/R434/R437/R439 and R442 instrumentation changes. Copy the spec into tests/, run format/lint/strict and actual unit/runtime suites OFF and ON. Existing automatic runner should discover the returned case map; confirm its inventory counts all nine. No new module or schema/endpoints to generate. Never replace current Config wholesale.

Private engine acceptance: use current cached M1 tracks and real hit-stop. Record actual Play arguments, AnimationPlayed speed before pause, saved speed, expiry speed/TimePosition, IsPlaying and subscriber count in a disposable instrumented copy. Reproduce zero-speed replay OFF before asserting a defect; repeat ON, fresh/nonzero-speed replay, initially paused track, overlap, external nonzero adjustment, stopped track, model removal and current Animator replacement. Three repetitions per control, owner/observer at 30/60 FPS and measured low/high RTT. Require the owned-zero replay to resume exactly the saved speed once, while no external nonzero adjustment or intentionally pre-paused track is forced to 1. Verify actual callers do not deliberately replay at speed 0 to take permanent pause ownership; if they do, keep OFF and design explicit ownership. If zero-speed replay cannot be reproduced, report a defensive candidate rather than a demonstrated feel improvement. Replacement/destruction safety is inherited behavior, not fixed by this delta; stop on errors. Hit/damage/cooldown and authored freeze lengths must remain unchanged.

Local validation: `node tools/prepare.cjs`, `node tools/verify.cjs`, and Node syntax checks. These check source integrity only; nine actual-module cases, strict and Studio remain UNRUN here. Return resulting full head/base, hashes, default flag, suite inventory, actual before/after evidence and policy disposition before enabling. Broader remaining movement plan: [[Roblox/Research/Codex - R444 Remaining Movement Acceptance 2026-10-24]].
