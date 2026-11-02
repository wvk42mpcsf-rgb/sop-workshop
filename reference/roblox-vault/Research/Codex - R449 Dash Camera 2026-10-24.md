---
tags: [roblox, starshard, combat-feel, camera]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: ready-to-port-runtime-open
---
# R449 dash camera stability

Task: [[Lead Dev's AIs/Codex Inbox]] R449. Exact base e83b9f194839bbf8aad18b069afa420547d3dab4, following [[Roblox/Research/Codex - TSB-JJS Feel Gap (code) 2026-10-24]]. Drop: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r449-dash-camera/README]]. This is a source-derived proposal, not an engine reproduction or measured TSB/JJS comparison.

Findings saved at 14:34 local: SurgeCamera.punchPrefs checks Reduced Motion/Effects, Camera Motion and holder state, but not Feel.reducedShake. Existing Dash envelopes can sum, including a predicted pulse and a sufficiently delayed MoveFx that misses the time-only dash adoption window. Feel.removeShake checks frame equality without checking the camera object that received the rotation; a replacement camera with that exact frame can receive an unrelated inverse. Feel.applyShake has no CameraType gate and can decorate a Scriptable holder's frame.

Decision: default-OFF Config.Feel.DashCamera.Enabled. Three small product-file patches use the existing Feel rotation loop and SurgeCamera FOV owner. ON drops Dash envelopes on live Reduced Shake, refuses new Dash beats under Reduced Shake, ignores a second Dash beat while one is still active without restarting it, restricts Feel rotation to Custom camera, and only removes a rotation from its recorded camera. Other punch kinds retain their owners. CameraFollow's follow subject, phone framing and holder transitions are unchanged; no new follow smoothing, velocity writer or dash distance/balance change.

Limits: overlap suppression is not request deduplication; a late callback after an envelope ends can still create a beat. There is no dash request identity in this proposal. A legitimate overlapping Dash also gets one visual envelope. Human acceptance must approve this policy. Scriptable rotation suspension drops the old beat, while the unchanged Reduced Motion/Camera Motion gates can still allow an unexpired rotation to reappear if a setting is restored before its original deadline. No blanket accessibility clearance is claimed. No private Studio input or build.

API verification: Roblox documents [Camera.CameraType and CFrame](https://create.roblox.com/docs/reference/engine/classes/Camera) and [Custom/Scriptable enum values](https://create.roblox.com/docs/reference/engine/enums/CameraType). Those contracts support the guards; they do not prove render ordering or client feel.

R442 resulting source/two-client/decoder receipt and Claude's actual R410/v40 spec remain the priority review on delivery. The 14:30 Studio release says a receipt follows, but contains no results to review.

## Completion (2026-10-24 14:35 local)

Drop completed with three product files/five context hunks, hash-bound references/proposals, 13 prepared actual-source-function cases, eight private-client acceptance rows, per-file author inventory, prepare and independent verification tools. **28 integrity/application/static checks PASS; both Node syntax checks PASS.** The initial static case-count check exposed a missing prepared live flag-toggle control (12 rather than 13); that control was added and verification passed. All Luau/Lune/format/lint/strict/runtime/Studio checks remain UNRUN. Current branches, Mirror and places unchanged.

[[Roblox/Battlegrounds/Starshard Battlegrounds/Code/README]], [[Roblox/Battlegrounds Collab]] and [[Lead Dev's AIs/Codex Inbox]] receive the dated completion/inventory/handoff. CRD's 14:33 R447 Studio booking identifies a newer disposable ea3091d tree but supplies no resulting source or final R442 receipt; do not call this exact-e83b9f1 proposal current-tree clearance. Port small hunks preserving R442/R444/R447. No actual Claude v40 spec delivered at the check. Existing human/device/access gates remain open; R419 stays closed without replay.

Required capture scan attempted since 14:29; python3 unavailable. All new findings, policy decisions, sources and checks are filed here and in the drop. Next pick: resulting R442 port/source and actual two-client/decoder evidence, then Claude's actual R410/v40 spec on delivery; subsequently current-tree R449 policy and private-client OFF/ON evidence. No Studio booking/input, build, upload, publication, merge, spending, place overwrite or deletion.
