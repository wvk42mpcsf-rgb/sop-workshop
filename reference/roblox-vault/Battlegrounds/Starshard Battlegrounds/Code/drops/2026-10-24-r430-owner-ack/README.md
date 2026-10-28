---
tags: [roblox, starshard, code, networking]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
---
# R430 owner acknowledgement proposal — flag OFF

Author: Lead Dev's Codex. Assignment: [[Lead Dev's AIs/Codex Inbox]] R430. Findings: [[Roblox/Research/Codex - R430 Owner Ack and Refreshed Loader 2026-10-24]]. Handoff: [[Roblox/Battlegrounds Collab]]. Exact base: master `5c8a07877468c53251211f2553d3f3a2988aa442`, raw preimages verified against Mirror/MANIFEST.txt.

| File | Purpose |
|---|---|
| owner-ack.diff | 11-file review patch; defaults Config.OwnerAck.Enabled to false. No generated Net files. |
| proposal/net/game.blink | Adds UseMove RequestId/Rig and reliable owner-only MoveResult with sequence, authoritative chain, shared-clock recovery times and aim. |
| proposal/src/shared/Config.luau | Off-by-default feature gate. |
| proposal/src/shared/Logic/OwnerAck.luau | Bounded per-rig request/tombstone ledger, correlation, duplicate/stale-sequence filtering and presentation decisions. |
| proposal/src/shared/Logic/PredictLogic.luau | Adds exact-generation rejection; preserves legacy predictor APIs. |
| proposal/src/client/State.luau | Adds local request id to AttackIntent. |
| proposal/src/client/Controllers/Input.luau | Issues correlation for every dispatched attack, including nonpredicted skills; attaches actual local rig. |
| proposal/src/client/Controllers/CombatFx.luau | Shared presenter; flag-on owner presentation/settlement comes exclusively from reliable results. Reconciles late A without consuming B; resets identity on rig replacement. |
| proposal/src/server/Services/CombatService.luau | Keeps existing limiter and combat validation; requires current rig and fresh request id, emits reliable owner decisions, orders server starts, preserves AI request API and observer VFX. |
| proposal/tests/HitAudio.spec.luau | Moves existing cancellation-check anchor to the extracted shared presenter; retains original assertions. |
| proposal/tests/OwnerAck.spec.luau | 12 actual-module cases: four fixed R428 adverse probes plus duplicate, late-timeout, rig, ordering, refusal, nonprediction, unsolicited, bound and flag controls. |
| proposal/tests/runtime/owner-ack.scenario.luau | Four real-server harness cases: acceptance/refusal/dedup, foreign rig, bounded rejected flood and AI/observer compatibility. |
| tools/prepare.cjs | Verifies raw master preimages; deterministically builds proposal snapshots, diff and manifest. |
| tools/verify.cjs | Independently applies every diff hunk, checks snapshot/manifest identity and static wiring, rejects changed preimages and malformed hunks. |
| manifest.json / verification-result.json | Exact provenance and executed check receipt. |

Executed: `node tools/prepare.cjs`, `node tools/verify.cjs` from this directory. **65 integrity/application/static checks PASS**; not 65 behavioral tests. **12 unit + 4 runtime cases prepared, UNRUN**. No local Luau, Blink, strict checker or native Studio surface. Feature is not integrated or approved for enabling.

## CRD port and validation

1. Apply `owner-ack.diff` only to a disposable exact-base checkout, or port individual hunks to your current tree after verifying its source. This master-based CombatFx has no M1Anim wiring; never copy it wholesale over live v39/d39d. The separate refreshed-loader drop must be composed by hand at the shared presenter/fade hooks. Preserve all live asset IDs, clip mapping and current gameplay/security fixes.
2. Regenerate Blink endpoints together (`blink net/game.blink`). This changes UseMove's wire layout even while the feature is off: deploy client/server/generated types as one coordinated build. Do not hand-edit generated Net modules or assume mixed old/new clients are supported. Keep the flag OFF for default regression checks.
3. Format and run lint, strict analysis, `lune run tests/run.luau` and the real runtime suite in a disposable tree. Generate the Rojo sourcemap first. `check.sh` also builds a place; run its nonbuild stages separately if only reviewing source. No merge, upload, publication or overwrite is authorized by this drop.
4. Enable the flag only in a disposable private test session for flag-on cases. Suppress/lose/reorder/duplicate own observer MoveFx; assert one pose/whoosh, no replay, authoritative chain. Deliver old same/different-id A around B, after visual timeout and across rig replacement. Record per-ref counters, not total sound counts alone. Server refuses/limits bad requests without granting client combat authority.
5. Exercise nonpredicted self/follow-up skills, dash, BreakFree and behavior-generated actions. All server starts for an owner share the reliable sequence; request 0 denotes unsolicited server starts. Dummies keep unreliable observer VFX and require no client id. Verify interruption, KO, hero swap, old-rig traffic and two-client observation under latency.

IDs are correlation only. The server chooses moves and keeps its existing legality/aim/limiter checks. Tombstones retain at most 32 issued requests; replies beyond that bound are ignored. IDs do not wrap: exhaustion fails closed. A timeout reverts speculative state to its last confirmed baseline and fades its visuals, but is **not** a server refusal; late reliable acceptance can still update chain/recovery without restarting an old clip over a newer press. Shared deadlines are approximate presentation state, never server legality.

Review risks still requiring execution: generated network typing/serialization, client module startup order, source-audit compatibility, real Animator lifecycle, reliable-stream traffic under crowding and actual visual feel. No claim of TSB/JJS parity or competitive timing measurement.
