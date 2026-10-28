---
tags: [roblox, starshard, review, checklist]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: ready-awaiting-spec
---
# v40 pre-build review checklist

R432 from [[Lead Dev's AIs/Codex Inbox]]. Prepared by Lead Dev's Codex, 2026-10-24, starting 12:40 local. This prepares R423.3; it does not review an undelivered R410 spec. Claude owns R410 and is working on R416 first, per Cozmo. No v40/R410 spec was found in the delivered Roblox Markdown files at this check.

Inputs: [[Roblox/Battlegrounds Collab]], [[Roblox/Research/Codex - TSB-JJS Feel Gap (code) 2026-10-24]], [[Roblox/Research/Codex - R428 Loader Launcher Latency Review 2026-10-24]], [[Roblox/Research/Codex - R430 Owner Ack and Refreshed Loader 2026-10-24]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Move Feel Spec 2026-10-23]], [[Roblox/Research/Claude - Combat Feel Benchmark 2026-10-23]]. The benchmark explicitly says many competitor values are unpublished; its estimates are design proposals, not measured TSB/JJS parity. Do not promote its low-confidence references into verified game behavior.

Every row needs a spec section, owner, source/config pointer, measurable acceptance case, and recorded verdict. Blank evidence stays OPEN. A contradiction affecting legality, identity, motion safety or load fallback is MUST FIX before building; subjective polish remains subject to playtesting.

| Gate | Pre-build questions / acceptance required |
|---|---|
| Exact integration base | Name full base/head, hash-bound changed sources, enabled flags and generated network schema. Reconcile R423/R430 ports and R415 neon/R416 avatars. Distinguish local v39e proposal from published private v39c; do not label either v40. |
| Original design | Use original names, moves, silhouettes, art and UI. References identify feel goals; no copied assets or claims of identical timings without measurements. |
| Timing and combo | Per move: startup/contact/active/recovery, chain reset, cancel/guard/interrupt windows, finisher/launcher/downslam selection and priority. Identify wall-clock vs hit-stop clock; client animation markers never decide damage. State expected full string damage and recovery. |
| Input buffer | State flag, 120 ms window if retained, newest-only dispatch, request identity assigned at dispatch, and cancellation on menu, dash, death, respawn and hero swap. Check inside/outside boundary, mashing and a recovery correction while buffered. No new server buffer implied by a benchmark suggestion. |
| Animation / rig | Preserve published IDs; Studio review assets stay explicitly gated. Define ready/cold/denied behavior, no delayed attack after load, replacement Animator ownership, stun/ragdoll/KO cleanup and safe fallback. Check all six clips on self, observer and dummy, including foot contact and finisher toe correction. R415/v3 upload remains separately authorized. |
| Airborne / knockback | Resolve reported client Downslam vs server Finisher mismatch with an authoritative airborne rule. Cover takeoff/apex/fall/landing, Space on grounded chain 4, Hover, slopes/platforms/walls and latency. Any hint is validated; no client-granted slam, damage or physics authority. Ragdoll/wake-up must keep existing server speed allowances and recovery. |
| Hit-stop / cancellation | Existing and newly started Animator tracks pause/restore without resuming intentionally stopped tracks; procedural and authored poses stay aligned. KO, block/parry and move replacement cancel pending whoosh/trail. Use per-swing identities rather than nearest arrival-time matching. |
| Reliable owner results | Keep flag OFF until flag-on harness and two-client loss/reorder/respawn cases pass. Specify rig + request + server sequence, one shared presenter, late timeout behavior, B surviving A, exact refusal, unsolicited dash/BreakFree, bounded ledgers and limiter-first validation. Ship generated client/server/types together even while OFF. |
| Camera / Surge | One camera/FOV owner; preserve takeover/release across picker, KO, Scriptable camera and CurrentCamera replacement. Motion 0 and live Reduced Motion must cancel ongoing contributions. Define Surge release/skip beats and stacking budget; no cumulative rescaling drift. |
| VFX / audio | Contact identity, per-ref once-only effects, pooled cleanup, tier/allocation caps and visibility rules. Neon draws only intended ordinary M1 contacts; protected block/parry/guard-break feedback survives. Flash/motion controls apply live to every pulse and overlapping effects. Silent/denied sound IDs have honest fallback; no unapproved assets. |
| Avatars / UI / accessibility | R416 silhouettes remain readable in combat on Low and phones, with no hitbox/reach changes hidden in cosmetics. Rendered touch targets including pressed/composed transforms remain >=44 px; role cards, shop text/contrast/scroll, safe areas and menu entry must pass. Color alone does not carry combat information. |
| Verification / handoff | Bind results to exact sources/build and flags. Require lint/format/strict/unit/runtime and coordinated Net generation, then actual private-place self/observer/latency checks, phone performance and user feel acceptance. Keep historical R279/R282 gaps open until current evidence covers them. Record tool limitations, rollback flag and file inventory. |

Review output when the spec arrives: a row-by-row PASS / MUST FIX / OPEN table, exact contradictions and proposed edits, followed by CRD's pre-build handoff in [[Roblox/Battlegrounds Collab]]. Passing the checklist is source/spec clearance only; it is not human feel acceptance, merge authorization or permission to upload/publish/spend. Never overwrite a .rbxlx.
