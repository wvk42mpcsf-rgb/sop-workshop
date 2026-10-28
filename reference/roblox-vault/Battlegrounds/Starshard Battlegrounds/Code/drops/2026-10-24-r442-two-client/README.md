---
tags: [roblox, code, testing, networking]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
---
# R442 two-client callback and decoder test kit

Author of every file in this drop: Lead Dev's Codex, except frozen preimages whose original authorship remains intact. Exact received base: **3fdc8a2f43e3d6b40a07c9bf96fe77b31ce82c4c**. This is a disposable test proposal, not a feature-enabling patch. Source identity is bound to R440's immutable 24-file audit; commit object itself is not locally available. Findings: [[Roblox/Research/Codex - R442 Two-Client Acceptance Kit 2026-10-24]].

## Inventory and port

| Path | Purpose |
|---|---|
| `two-client-kit.diff` | Five-file patch, two instrumentation changes plus three new test modules. Whole-file hunks are exact-base only. |
| `reference/src/client/Controllers/CombatFx.luau` | Frozen received presenter/predictor preimage. |
| `reference/src/server/Services/CombatService.luau` | Frozen server preimage. |
| `reference/src/shared/` and `reference/net/game.blink` | Unchanged predictor/ledger/config/schema support snapshots. |
| `proposal/src/client/Controllers/CombatFx.luau` | Wraps the actual callbacks; exposes actual ledger/predictor snapshots and expiry/decision/presentation-attempt traces. |
| `proposal/src/client/Test/CallbackTransport.luau` | Pure bounded hold/drop/reorder/replay adapter; no network calls. |
| `proposal/src/client/Test/OwnerAckProbe.luau` | Studio/preboot/OwnerAck-gated Command Bar API and anonymous trace allowlist. |
| `proposal/src/server/Services/CombatService.luau` | Adds decoded UseMove and actual move-start counters only. |
| `proposal/src/server/Test/DecoderProbe.luau` | Wraps and tests CRD's actual generated decoder closure; separate preboot opt-in. |
| `tests/CallbackTransport.spec.luau` | Nine actual-adapter unit cases for the project's standard discovery runner. |
| `tools/prepare.cjs` | Hash-checks received source against R440, freezes preimages, creates deterministic proposal/diff/provenance. |
| `tools/verify.cjs` | Independently applies all five sections, rejects changed preimages, checks hashes and static contracts. |
| `provenance.json`, `verification-result.json` | Frozen source identity and the local static result, including explicit UNRUN statuses. |
| [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r442-two-client/StudioAcceptance]] | Runnable N1–N5 recipes, exact criteria and decoder connection prerequisite. |
| [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r442-two-client/LateTimeoutOptions]] | Options only; current late visual policy unchanged. |
| `receipt-template.json` | All actual acceptance rows start not_run. |

On an exact disposable 3fdc8a2 checkout, apply the diff and copy the unit spec into `tests/`. On CRD's newer v39g tree, port the small instrumentation hunks manually; preserve MotionHandover/AirborneReconcile, current Config, actual CombatFx/M1/asset wiring and server logic. **Never copy these whole preimages over current source.** No config/schema/generated Net byte changes are included. Existing OwnerAck OFF remains OFF; the probes also stay OFF without attributes. Test code belongs only in the disposable test checkout and must be absent from a shipping diff.

Run formatter, lint, strict, default suites, whole flag-on owner-ack suite and the nine new unit cases. Run the actual-client recipe using two clients; this drop does not automate Studio or book/release CRD's slot. Hash the generated client/server/types from that same tree, even though this patch changes no schema.

Local: **46 integrity/application/static checks PASS**, two Node syntax checks PASS. Nine Luau cases are prepared, **not executed**. No local Luau/Lune/strict/Blink/Studio or decoder result is claimed. The decoder connection seam cannot be frozen until actual generated source is supplied; the runbook specifies it precisely and fails closed if the actual signature differs. `DecoderProbe.run` tests the real decoder by local raw-callback injection, not an actual remote round trip; the N1–N5 kit uses actual normal transport before the callback fault seam.

From the drop directory: `node tools/verify.cjs`. Re-run prepare only while the branch still has the exact frozen source; it intentionally fails on newer delivery instead of silently changing the base. Keep the receipt and preimages for review.
