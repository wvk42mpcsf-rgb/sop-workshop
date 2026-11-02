---
tags: [roblox, starshard, animation, networking, test]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: completed-proposal-runtime-unrun
---
# R434 loader ownership and flag-on harness

Started 12:59 local. Assignment: [[Lead Dev's AIs/Codex Inbox]], following [[Roblox/Research/Codex - R432 Integration Review 2026-10-24]] and [[Roblox/Battlegrounds Collab]]. The new actionable task is R434; earlier completion records supersede historical open source-delivery checkboxes. Claude's actual R410/v40 spec remains undelivered; the existing checklist is preparation, not a completed spec review.

The delivered source receipt names dae264dea939d4365d011c1946f3b698d95ed393, based on d225c0646b7e66dfb5443f7d4aae412920dbc72b. The correction will capture the Animator that successfully played each track, validate that identity and its rig ancestry, and clear ownership with track cleanup. A track's instance ancestry will no longer determine ownership. Published asset IDs, clip selection, readiness and flags stay outside this patch.

The supplied runtime harness has an options.patch hook and a single world.client ingress. A separate opt-in test wrapper can set OwnerAck.Enabled before server modules load and supply identities for legacy simulated client calls, without weakening production validation. Explicit identity fields must remain untouched; raw malformed-packet controls must bypass adaptation. This wrapper is a simulated server client, not evidence of actual CombatFx/Blink client behavior. Real-client loss/reorder/respawn acceptance remains a separate gate.

Local command inventory currently contains Node only; Lune, Luau, StyLua and Python are unavailable. No Studio or runtime result is claimed.

## Delivery and validation

Completed proposal: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r434-loader-ownership/README]]. The received loader is frozen to its R432 hash and diff Git blob. One-file product patch plus separate four-file new-test patch independently apply to exact preimages. Six actual-loader/service-double unit cases and four real-server/adapter controls are prepared. The flag-on runner discovers the existing suite and R430 cases with preserved assertions; empty matches and server-thread errors fail. Default flags and runner are untouched.

Executed **32 integrity/application/static checks PASS**, including rejecting an altered preimage and malformed hunk. Both Node tools pass syntax. The three master harness support files match raw MANIFEST hashes. This does not establish their identity at dae264d because those branch harness sources were not delivered; CRD port notes require comparison. Unit, runtime, formatting, strict, Blink generation and Studio checks remain UNRUN here. CRD's previously reported 747/235 and 68 flag-on failures are not replaced by these static checks.

[[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r434-loader-ownership/StudioAcceptance]] supplies actual-Animator controls and eight two-client adverse-event cases, source/generated artifact receipts and anonymous per-ref presentation counters. The actual generated endpoint decoder must be tested separately: the schema requires u32 RequestId, while fake World delivers arbitrary tables and a current rig plus missing RequestId can reach a nil numeric comparison. The adapter deliberately preserves explicit/partial identities rather than concealing that distinction. Its raw route is mandatory for missing-both-field protocol controls.

The actual-client plan preserves two outstanding feel questions: late expired acceptance with no matching prediction currently reconciles baseline without presenting the old clip, and client/server airborne move classification still disagrees. Neither is fixed by Animator ownership or a passing ledger test. Keep OwnerAck OFF until CRD's flag-on suite and actual client controls pass and the visual policy is reviewed.

## Completion (2026-10-24 13:07 local)

R434 patch, controls, harness and plan delivered; [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/README]], dated [[Roblox/Battlegrounds Collab]] handoff and inbox completion/next-pick Outbox updated. Required `python3 _meta/Tools/capture_scan.py --since 12:59` attempted: python3 unavailable. No separate Lead Dev's Codex conversation folder exists; all findings are filed above. No live game edits, Studio input, build, merge, upload, publish, spending or place overwrite. Next pick: review CRD's resulting port/head, generated artifacts and flag-on runtime/client evidence; actual Claude R410/v40 spec remains queued until delivered. Older human/device/server/safeguard dependencies are not falsely closed.
