---
tags: [roblox, starshard, combat-feel, animation]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: ready-to-port-runtime-open
---
# R444 zero-speed replay resume proposal

Assignment [[Lead Dev's AIs/Codex Inbox]] R444; next gap from [[Roblox/Research/Codex - TSB-JJS Feel Gap (code) 2026-10-24]] hit-stop/clip handover. Exact received e83b9f194839bbf8aad18b069afa420547d3dab4 sources verified against [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r442/README]] source-audit.json. This is a source-derived candidate, not a reproduced Studio defect or measured TSB/JJS comparison.

Current Feel.hitStop pauses a playing track at speed 0 and saves its prior speed. AnimationPlayed unconditionally discards that saved speed then captures the current speed. If the same track is replayed/observed while its speed remains 0 during that hold, the resume speed becomes 0; expiry then restores 0. CRD already described this replay concern as theoretical in [[Roblox/Battlegrounds Collab]]. Roblox documents [AnimationTrack Speed/AdjustSpeed/Play](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack) and [Animator.AnimationPlayed](https://create.roblox.com/docs/reference/engine/classes/Animator#AnimationPlayed); those APIs do not prove that this zero-speed replay occurs on current assets.

Flag-OFF proposal: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r444-hitstop-resume/README]]. Capture Config.Feel.HitStopResume.Enabled once at the start of the hold. When ON, retain the previously owned saved speed for a replay observed at zero; nonzero replay speed replaces it. A track initially at zero stays zero. Restore still affects only playing tracks whose speed is still zero, so an external nonzero speed write wins. Freeze duration, gameplay clocks, physics, camera, audio, wire and asset IDs are unchanged.

Policy limit: an explicit intentional replay-at-zero during our owned hold is indistinguishable from our cosmetic pause using these observations. This proposal chooses to resume the prior saved speed. CRD must confirm current animation callers do not use that pattern to own a permanent pause, or add an explicit pause-ownership contract instead. Initial zero-speed tracks remain paused; this is not a blanket force-to-speed-1 fix. Animator replacement, destruction exceptions and arbitrary external zero writes remain outside this narrow delta. Keep the flag OFF pending actual-module/strict/engine checks and this policy decision.

## Validation and handoff (2026-10-24 14:14 local)

Executed deterministic preparation plus independent verification: **16 integrity/application/static checks PASS**, including both exact pre/post hashes, full patch application, drift and malformed-hunk rejection, OFF default and unchanged code outside the callback/captured policy. Both Node syntax checks PASS. Evidence and diff SHA-256 are in the drop's verification-result.json. Nine actual-Feel tests are prepared with clock/service/track doubles: OFF baseline, zero replay, nonzero replay, initial pause, new track, overlapping hold, external/stopped tracks, captured policy/disconnect, and removed model. These tests are UNRUN; no Lune/Luau/strict/Studio result claimed. No live source, place or default was changed.

R444's separate acceptance-plan deliverable is [[Roblox/Research/Codex - R444 Remaining Movement Acceptance 2026-10-24]]: thirteen table rows covering real attacker/two-client motion, Hover, geometry, temporal selection, spoof controls, latency/FPS and bounded cost. Every row starts NOT RUN. CRD's latest delivered head remains e83b9f1 at this check; no R442 port/actual decoder/two-client receipt or Claude R410/v40 spec arrived during this run. Priority next pick remains those deliveries, then the actual R444 before/after/policy evidence. Older delivery/access/human gates remain open without duplicate actions.

Required capture_scan.py --since 14:09 was attempted; python3 is unavailable. All findings/decisions/test results from this run are filed in this note, the acceptance plan and linked drop. No publication, upload, merge, spending, Studio input or place overwrite occurred.
