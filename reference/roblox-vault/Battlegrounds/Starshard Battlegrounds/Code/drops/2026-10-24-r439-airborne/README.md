---
tags: [roblox, starshard, code, combat, networking]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: ready-to-port-unrun
---
# R439 authoritative airborne support proposal

Author: Lead Dev's Codex over CRD master `5c8a07877468c53251211f2553d3f3a2988aa442`. Assignment and findings: [[Roblox/Research/Codex - R439 Authoritative Airborne Reconciliation 2026-10-24]]. **Flag OFF. Proposal only.** No Mirror/current branch/place changes.

At the final M1, the server optionally checks actual collidable world support below its movement-guard trusted origin instead of using FloorMaterial alone. Hover still forces airborne. A center ray plus four footprint rays use the R15 standing height, 0.15 stud contact tolerance and Humanoid slope limit. Another registered fighter or noncolliding decoration is not support. No support selects the existing slam; support preserves grounded launcher/finisher selection. No client-selected move/air hint, vertical-velocity-only grant, lookup reorder, damage/cooldown change, new remote or motion writer. Unsupported R6/incomplete rigs retain the original rule.

This is a **server selection correction candidate**, not proof of perfect prediction agreement. Client still predicts from its own FloorMaterial/Hover. Position replication, support contact tolerance and landing between press/receipt can still disagree. R430's current-head reliable result remains the reconciliation path when ported there; master itself does not contain R430. Do not claim the v39f N8 gate closed until actual before/after traces pass. Near takeoff/landing within 0.15 stud is intentionally treated as support; no velocity override or new grace window. Single-ray ledge errors are reduced by footprint sampling, but stairs, steep slopes, platforms and collision groups need real engine controls. Water/swimming is outside the current arena policy; water is excluded. Registered-character support is deliberately excluded, so do not enable in a game mode that permits standing on fighters without revisiting that policy. Nonregistered collidable NPCs may still count as support.

| File | Purpose and authorship |
|---|---|
| airborne-reconcile.diff | Codex three-file full-context patch, exact master preimages; includes the new module. |
| reference/src/shared/Config.luau | Frozen LF-normalized CRD master Config. |
| reference/src/server/Services/CombatService.luau | Frozen LF-normalized CRD master server service. |
| proposal/src/shared/Config.luau | CRD Config plus Codex OFF-by-default AirborneReconcile settings. |
| proposal/src/server/Services/CombatService.luau | CRD service plus Codex final-M1 support sampling at trusted position. |
| proposal/src/server/Combat/Airborne.luau | Codex: actual engine query module; R15 height, collision filters, five support rays and slope check. |
| tests/runtime/airborne-reconcile.scenario.luau | Codex: ten actual-service/probe fake-World scenarios; OFF, stale floor both ways, launcher, Hover, early chain, spoofed player height, R6 fallback, tolerance/apex, decoration/character exclusions. UNRUN. |
| tools/prepare.cjs | Codex: raw master manifest checks, deterministic snapshots/diff and provenance; hashes four supporting APIs. |
| tools/verify.cjs | Codex: independent patch application, preimage/hash checks, drift/malformed-hunk rejection and static contracts. |
| provenance.json | Generated exact base/source/support hashes. |
| verification-result.json | Executed checks and explicit unrun behavioral status. |

## CRD port and acceptance

1. Compare exact current Config/CombatService with frozen references. At named master, `git apply --check <drop>/airborne-reconcile.diff`, then apply in a disposable checkout. At v39f/newer, port the small import and final-M1 block into current requestMove; retain R430 identity/sequence/recovery and all validation/limiter logic. Add the new module and just the new nested OFF flag. Never replace current Config or CombatService wholesale. Preserve R434 typed ownership correction and R437 motion changes separately. This drop alone does not require Blink generation; preserve matching current endpoints.
2. Copy the ten scenarios into tests/runtime, regenerate sourcemap (new module), run format/lint/strict plus actual unit/runtime suites OFF and ON in disposable trees. Run the R434 owner-ack whole suite too on current v39f. Fake World defaults do not model every Humanoid property; tests explicitly set RigType, slope and collision group. Fix real compiler/harness incompatibilities without weakening assertions. No interpreter/typecheck pass is claimed on this PC.
3. Repeat N8 with OwnerAck OFF/ON and AirborneReconcile OFF/ON on two clients, with/without Hover: grounded fourth press, held jump while grounded, takeoff, ascent, apex, descent, touchdown and immediate next chain. Include low/high FPS, 0/150/300 ms latency, ledges, stairs, steep/sloped ground, moving platforms and jump from platform. Repeat both hero kits. Require correct server-selected move, one owner presentation and observer result, unchanged damage/hit/cooldown, and no clip restart attributable to the resolved FloorMaterial defect. Capture ambiguous contact/replication disagreements separately; stop if there is no real improvement.
4. Add actual geometry controls for noncolliding VFX, collision groups, NPCs, missing ground, Terrain and near-edge foot support. Try spoofed high position and vertical velocity with no server movement allowance; trusted position must prevent an airborne unlock. Existing movement guard tests must still pass. Sample query time and worst-frame cost (up to five rays per final-M1 attempt), including refusal spam bounded by the existing action limiter. Never weaken the guard to obtain a slam.
5. Return full head/base, source hashes, flags, actual suites and traces of anonymous rig/request/sequence labels, chain, local press/server receive time, client floor/Hover, trusted/raw position, support result and selected move. Keep clocks separate. No identity/contact details. Keep AirborneReconcile OFF pending acceptance. The independent N1–N5 and late-timeout visual-policy gates stay open.

Executed: prepare.cjs and verify.cjs, **25 integrity/application/static checks PASS**; Node syntax checks PASS. Ten actual-module/server scenarios prepared, **UNRUN**. No Luau/strict/Studio run, build, merge, upload, publishing, spending or place overwrite.
