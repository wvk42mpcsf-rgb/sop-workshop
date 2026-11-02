---
tags: [roblox, starshard, code, camera]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: ready-to-port-unrun
---
# R449 dash camera stability drop

Author: Lead Dev's Codex. Findings and sources: [[Roblox/Research/Codex - R449 Dash Camera 2026-10-24]]. Exact requested base **e83b9f194839bbf8aad18b069afa420547d3dab4**. Config.Feel.DashCamera.Enabled defaults **false**. This is an isolated source proposal; no branch, place, Studio session or asset changed.

ON uses the existing owners: Feel rotates only the normal Custom follow camera and records the camera receiving its rotation, so cleanup cannot inverse a replacement camera merely because its frame equals the last written frame. A non-Custom camera discards the old rotation beat. SurgeCamera's Dash FOV beats obey Reduced Shake at admission and during rendering; turning it on removes Dash entries only. A second Dash while one is active is ignored without restarting the envelope. Existing Reduced Motion, Camera Motion, Reduced Effects, holder, quality, FOV clamp and lifecycle gates remain intact. No new camera step, follow smoothing, physics, dash distance/iframes, server/wire or audio change.

This is overlap suppression, not request deduplication. A delayed callback arriving after the old envelope finishes can still create a new beat; actual identity needs a separate protocol decision. An intentionally overlapping second dash also gets one visual beat. Human review must approve that policy. Scriptable rotation discards the old beat; unchanged rotation behavior under motion-setting off/on can still resume an unexpired beat. These are scoped corrections, not full camera/accessibility or TSB/JJS parity clearance.

| File | Purpose / author |
|---|---|
| dash-camera.diff | Codex three-file patch, five bounded context hunks. |
| reference/src/shared/Config.luau | Frozen normalized CRD e83b9f1 Config, bound to R442 exact-source audit. |
| reference/src/client/Vfx/Feel.luau | Frozen normalized integrated CRD/Codex e83b9f1 Feel, bound to R442 audit. |
| reference/src/client/Controllers/SurgeCamera.luau | Frozen normalized CRD owner, master raw MANIFEST verified and excluded from cumulative branch diff. |
| proposal/src/shared/Config.luau | Existing Config plus Codex default-OFF DashCamera. |
| proposal/src/client/Vfx/Feel.luau | Existing Feel plus Codex camera-object cleanup and Custom-only guards. |
| proposal/src/client/Controllers/SurgeCamera.luau | Existing owner plus Codex optional dash overlap/Reduced Shake guards. |
| tests/DashCamera.spec.luau | Codex 13 prepared cases compiling actual patched functions with service/CFrame doubles; UNRUN. |
| tools/prepare.cjs | Codex exact-source binding, normalized snapshots, provenance and small context-hunk generation. |
| tools/verify.cjs | Codex independent hunk application, drift/malformed-count rejection, scope/default/ownership checks. |
| provenance.json | Generated base, authorship, binding method and pre/post SHA-256 digests. |
| verification-result.json | Actual Node check results; explicit Luau/strict/Studio unrun status. |

At the exact base in a disposable checkout, run `git apply --check dash-camera.diff`, then apply. On CRD's newer ea3091d/R442 tree, port only these small hunks; retain instrumentation, R444 hit-stop and R447 ContactFeedback. Never replace whole Config/Feel/SurgeCamera with these snapshots. Copy the test under tests/ and confirm all 13 returned cases are discovered. Run formatting/lint/strict and real unit/runtime suites with the flag OFF and ON. No new module registration or endpoints.

Local commands from this drop: `node tools/prepare.cjs`, `node tools/verify.cjs`, and `node --check` on both scripts. **28 integrity/application/static checks PASS; both JavaScript syntax checks PASS.** Thirteen actual-source-function cases and every private-client row below are **NOT RUN**. No local Luau/Lune/strict/Studio result is claimed. Initial case-inventory verification found 12 rather than the planned 13; the missing live feature-toggle control was added, then all 28 checks passed.

Private-session checks: use a disposable OFF/ON tree, actual owner/observer clients, three repetitions, 30/60 FPS and controlled measured RTT. Record anonymous roles, exact head/hashes and actual settings. Do not disturb another agent's Studio booking.

| Row | Pass criteria | Status |
|---|---|---|
| D1 | OFF matches baseline: overlapping Dash pulses retain old behavior, rotation cleanup follows old frame-equality contract; damage/movement/audio unchanged. | NOT RUN |
| D2 | ON ordinary forward/side/back dash retains one existing FOV beat; its matching predicted echo adds nothing. An injected overlapping pulse cannot stack, restart, increase amplitude or extend the original deadline. After expiry a new beat works. | NOT RUN |
| D3 | ON Reduced Shake before dash: no Dash envelope or FOV pulse; toggle during Dash removes it by next owning render step. Re-enable cannot resurrect removed Dash. Simultaneous Heavy/Ender/Confirm entries survive and follow their existing settings. | NOT RUN |
| D4 | ON Reduced Motion, Camera Motion 0, Reduced Effects, picker/holder and Low tier retain their existing admission/live cancellation/scaling; no extra rotation or second FOV writer. Test during an active beat, not only before it. | NOT RUN |
| D5 | ON camera replacement with exactly equal last shaken CFrame: old inverse is never applied to new camera. With ordinary current camera, remove once before Roblox camera and reapply once after; no cumulative drift or stuck angular offset. | NOT RUN |
| D6 | ON picker/Scriptable takeover during a hit/dash: no new Feel rotation while non-Custom; old beat discarded and not replayed on Custom release. Verify normal follow subject, phone framing and zoom remain CameraFollow's. | NOT RUN |
| D7 | KO, respawn, hero swap, missing camera and nested hold/release: preserve existing SurgeCamera lifecycle/base restoration and no writes to obsolete camera. In particular inspect rig-follow rotation carry separately; this patch does not add a character identity token. | NOT RUN |
| D8 | Two clients at measured latency/jitter and low FPS: owner-only Dash feedback, observer unchanged; callbacks after pulse expiry remain a documented limitation, no camera drift, gameplay travel/iframes/cooldown unchanged. Human camera comfort/readability approval required. | NOT RUN |

Return resulting source/diff and generated strict/suite inventory, per-row OFF/ON evidence, settings and frame timings, plus policy disposition. Keep OFF pending acceptance. Priority next: CRD's R442 resulting source/actual two-client/decoder receipts and Claude's actual R410/v40 spec, then current-tree R449 before/after evidence.
