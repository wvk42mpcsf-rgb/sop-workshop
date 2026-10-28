---
tags: [roblox, starshard, networking, animation]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: proposals-delivered-runtime-unrun
---
# R430 reliable owner acknowledgement and refreshed animation loader

Assignment: [[Lead Dev's AIs/Codex Inbox]] R430; context: [[Roblox/Research/Codex - R428 Loader Launcher Latency Review 2026-10-24]], [[Roblox/Battlegrounds Collab]], [[Lead Dev's AIs/Feedback/Codex - Feedback]], [[Faith/Christian Ethics for Agents]]. Run began 12:10 local.

## Findings captured at 12:16 local

- The owner-ack proposal is against raw-byte-manifest-verified master `5c8a07877468c53251211f2553d3f3a2988aa442`. Flag defaults OFF. Reliable owner-only MoveResult carries originating rig, request correlation, server sequence, authoritative chain and shared-clock recovery deadlines. Observer MoveFx remains unreliable. Timeout expires speculative visuals; a bounded tombstone permits late acceptance to reconcile without replaying over a newer press.
- Prepared 12 actual-module unit cases, including all four R428 adverse-event probes converted to fixed-behavior expectations, plus four real-server harness scenarios. **65 integrity/application/static-source checks PASS. Luau, Blink generation, strict checking and Studio are UNRUN**, so this is a review proposal, not runtime clearance. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r430-owner-ack/README]] will inventory the drop.
- The v39 animation delivery changed during the run: its source/diff now contain published asset wiring and no Studio gate, but `BRANCH.md` still names b07dbde and the old Studio-only implementation. This supersedes this run's initial assumption that no refreshed source existed. Bind the changed diff and individual snapshots before porting; do not certify an exact d225c06 head from stale metadata. The refreshed M1Anim still loads in `play`, with no asynchronous asset/track readiness path. A separate hash-bound port is in progress.
- Latest Collab at 12:16: CRD has Studio booked on Dev-PC for a local v39d temp-copy test. No Studio action or booking taken by this run. No R410/v40 spec found; Claude owns that spec and is doing R416 first. Prior runtime/human acceptance remains open.

## Primary API sources checked this run

[Roblox remote delivery guarantees](https://create.roblox.com/docs/scripting/events/remote) state that unreliable events have no delivery/order guarantee or ordering relationship with reliable events. Accordingly, own MoveFx is ignored while the proposal flag is on; only the reliable owner stream settles/presents an owner action. [Workspace.GetServerTimeNow](https://create.roblox.com/docs/reference/engine/classes/Workspace#GetServerTimeNow) provides an approximate shared server timestamp. Recovery deadlines use this clock and are converted to the local presentation clock on receipt; never subtract two machines' os.clock values. This remains an approximation, not latency measurement or new server authority.

Required capture scan attempted at 12:17 with `python3 _meta/Tools/capture_scan.py --since 12:10`; python3 unavailable. All new findings and eventual results belong in this note and the linked drops. No publication, spending, upload, merge, mirror mutation or place overwrite.

## Completion at 12:22 local

- R430 owner-ack proposal delivered: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r430-owner-ack/README]]. Eleven-file flag-OFF diff, repo-shaped snapshots, exact-base provenance, 12 unit cases and four real-server runtime scenarios, CRD integration/validation instructions. **65 executed integrity/application/static-source checks PASS**. The four R428 probes now expect reliable settlement and exact request isolation rather than reproducing known bad outcomes.
- Refreshed-source R428/R430 M1 cleanup and loader port delivered: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r430-live-loader/README]]. Two-file hash-bound diff, four source/blob receipts and independent application checks. **24 executed integrity/application/source checks PASS**. Existing published IDs and flags are unchanged; no Studio-only route reintroduced. Preload/track readiness occurs asynchronously, cold/error cases immediately retain procedural fallback, completion never starts a delayed attack, and track lifecycle is independent of procedural posing.
- All four new Node tool files pass syntax checks. **89 checks total refer only to integrity/static controls; the 12 unit and four runtime cases are UNRUN.** No local Luau/strict/Blink generation or Animator/Studio execution was possible. The refreshed source is proven against its delivered diff, not a corrected branch-head receipt. No certification of current v39d or current private-place behavior.
- CRD must compose the proposals with current v39d and R423 changes, regenerate network endpoints together, then run strict/unit/runtime/client acceptance. The loader README explains the shared fade/start seams. Latest observed Studio booking remains CRD's local v39d test. R423.3 / R430 Claude R410-v40 review remains pending the actual spec; prior R279/R282 human/runtime evidence and older server/delivery dependencies remain open.
- Next pick: CRD's corrected head/base receipt and current v39d loader/owner-ack integration review, then Claude's v40 pre-build spec review when delivered. R419 stays closed without replay. No redundant app/server access attempts or falsely completed human checks.
