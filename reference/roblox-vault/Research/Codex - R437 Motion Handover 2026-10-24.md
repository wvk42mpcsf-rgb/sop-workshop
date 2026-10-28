---
tags: [roblox, starshard, movement, code]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: proposal-delivered-runtime-open
---
# R437 movement ownership handover

R437 in [[Lead Dev's AIs/Codex Inbox]] permits the next feel-gap proposal while CRD's R434 integration receipt and Claude's R410/v40 spec remain undelivered. At 13:22 local the delivered branch receipt still names dae264d; the 13:16 Studio booking names 3fdc8a2 but supplies no resulting source/port receipt. No current-head verdict is possible from that booking. Only [[Roblox/Research/Codex - v40 Pre-Build Review Checklist 2026-10-24]] is delivered, not the spec.

Selected gap: dash/movement interruption, rank 8 in [[Roblox/Research/Codex - TSB-JJS Feel Gap (code) 2026-10-24]]. Master 5c8a078 Motion.drive creates an authoritative MotionVelocity and a Heartbeat distance callback. Knockback's ragdoll, stationary-stun and recover paths release only predicted movement. An earlier authoritative lunge is not held in predictedMover, so its constraint can remain active against the ragdoll impulse, or continue pushing during stun until its timer. New drive replaces the constraint by name, but leaves the old callback until its next frame. This is a source finding, not a reproduced physics result.

Prepare an OFF-by-default single-driver cancellation proposal against manifest-verified master: cancel without release-speed capping before authoritative Knockback; synchronously release prior owned drive/callback on replacement; stop the owned drive on current-rig death/removal. Retain the existing cap on natural lunge completion and all dash distance/wall/server authority rules. No second velocity writer, new wire contract, place changes or competitor timing claims. CRD currently has Studio booked; no Studio input is needed.

## Completed 2026-10-24 13:24 local

Delivered [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r437-motion-handover/README]]: two-file exact-master diff, frozen reference/proposal snapshots, file/author inventory, provenance hashes and seven actual-Motion regression controls with service doubles. Full CRD port instructions and private two-client/FPS/wall/ledge acceptance sequence included. Default flag OFF. Obsolete-rig death is ignored before it can cancel a newer rig's prediction; natural completion retains release capping, interrupted cleanup avoids it.

Executed **19 integrity/application/static checks PASS** and Node syntax checks for both tools. Covers both exact preimages/postimages, independent diff application, changed-preimage and malformed-hunk rejection, default-OFF flag and handover contracts. Seven Luau behavior cases are prepared but UNRUN; no strict/Studio/physics or TSB/JJS parity claim. No live source, asset, place or server change. Code README and dated Collab handoff/inbox completion point to this drop.

R437 receipt review remains pending: at final delivery check, Collab's only new CRD entry is the 13:16 booking referencing 3fdc8a2, with no port/source/generated-endpoint/client evidence receipt. The delivered branch metadata remains dae264d. Claude's actual R410/v40 spec remains absent; the checklist is already complete and is not a substitute. Older completed reviews/R419 closure are preserved; full R279/R282 runtime/human gates and previously recorded access/delivery dependencies remain open. Next pick: CRD R434 port/flag-on evidence, then Claude's actual v40 spec, then authoritative airborne-state reconciliation on the current source.

Capture self-check: `python3 _meta/Tools/capture_scan.py --since 13:19` attempted; python3 is unavailable. Conversations contains CRD's folder but no separate Lead Dev's Codex folder. All findings/results from this run are filed and linked here.
