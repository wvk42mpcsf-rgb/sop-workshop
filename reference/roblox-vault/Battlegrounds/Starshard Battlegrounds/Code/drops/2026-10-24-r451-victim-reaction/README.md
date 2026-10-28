---
tags: [roblox, starshard, code, recovery]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: ready-to-port-unrun
---
# R451 victim reaction drop

Author: Lead Dev's Codex. Request and findings: [[Roblox/Research/Codex - R451 Victim Reaction 2026-10-24]]. Requested base **e83b9f194839bbf8aad18b069afa420547d3dab4**, exact-source binding from the R442 audit. Two product files, four context hunks. Config.Feel.VictimReaction.Enabled defaults **false**. No branch, Mirror, place or Studio session changed.

The server already has launch knockback/movement grants, wall-pin handling, ragdoll/get-up timing and protection against new knockdown during recovery. That protection still permits damage; it is not blanket invulnerability. A designed wall/ground bounce is not established by those systems. This proposal addresses the bounded missing victim-reaction coverage instead of changing balance without evidence.

ON reuses existing directional light flinches and heavy stagger for hits from any known attacker hero, independently of the Stone/Shield attack-curve rollout. Actual server contact identity, kind, NoKnock/knockdown and limp guards are retained. Reduced Motion rejects new flinches and retires an existing one through normal stance return on the next pose step, including during cosmetic hit-stop. Return blends from the last rendered pose over the existing Stance.Return; it does not snap motion instantly to zero. Own procedural attacks keep priority; still-playing authored M1 clips also block a new flinch while ON. No clip is stopped by this patch. OFF retains the original contract, including its existing accessibility/ownership limitations.

Reduced Shake is unchanged: this patch introduces no camera shake or FOV pulse. Existing attack animations and all other motion remain under their existing owners. This is scoped flinch accessibility, not a claim of complete Reduced Motion compliance. An interrupted authored attack can cause the contact's flinch to be skipped before its stun poll clears the clip; real event-order testing is required. No delayed retry, extra animation asset or second joint writer is added.

| File | Purpose / author |
|---|---|
| victim-reaction.diff | Codex two-file patch with four small context hunks. |
| reference/src/shared/Config.luau | Frozen normalized CRD/integrated e83b9f1 Config, R442 source-audit bound. |
| reference/src/client/Controllers/CombatFx.luau | Frozen normalized CRD/integrated e83b9f1 controller, R442 source-audit bound. |
| proposal/src/shared/Config.luau | Existing Config plus Codex default-OFF VictimReaction. |
| proposal/src/client/Controllers/CombatFx.luau | Existing controller plus Codex eligibility, live retirement and authored-owner guards. |
| tests/VictimReaction.spec.luau | Codex twelve actual-source policy/pose/render controls with service doubles; UNRUN. |
| tools/prepare.cjs | Codex exact-source binding, normalized snapshots, context-hunk generator and provenance. |
| tools/verify.cjs | Codex independent application, changed-preimage/malformed-hunk rejection and full edit allowlist checks. |
| provenance.json | Generated base, authorship, binding method and pre/post SHA-256 digests. |
| verification-result.json | Actual Node check results; explicit Luau/strict/Studio unrun status. |

Local commands from this folder: `node tools/prepare.cjs`, `node tools/verify.cjs`, `node --check tools/prepare.cjs`, `node --check tools/verify.cjs`. **22 integrity/application/static checks PASS; both JavaScript syntax checks PASS.** Twelve actual-source controls are prepared, **NOT RUN**. No local Luau, strict, formatting, real suite or Studio success is claimed. The first generator attempt rejected an incorrectly indented anchor before producing the controller patch; the anchor was corrected and exact application then passed.

At the exact base in a disposable checkout, check then apply victim-reaction.diff. On newer 4f05cbf/ea3091d or subsequent CRD trees, port only these four small hunks, preserving R442 instrumentation, R444, R447, R449 and current Config/asset IDs. Do not replace complete files with these snapshots. Copy the test to tests/, verify discovery of all twelve named cases, run formatting/lint/strict and actual unit/runtime suites with OFF and ON. No generated endpoints or registration changes are needed.

Private acceptance: two real clients, roles swapped, OFF then ON, three repetitions, known exact source/settings, 30/60 FPS and measured RTT/jitter. Capture anonymous owner/observer roles only. Record pass/fail for each row separately; all rows below remain **NOT RUN**.

| Row | Pass criteria |
|---|---|
| V1 baseline | OFF preserves Stone/Shield flinches and lack of flinch for another hero. Damage, launch path, stun/get-up boundaries, assets and remote counts match the same current-tree baseline. |
| V2 coverage | ON ordinary non-knockdown hits from Stone, Shield and at least two other known heroes trigger one existing light reaction on a stationary victim; attacker on left/right gives opposite flinch. Heavy non-ragdoll hit uses existing stagger and returns without stuck joints. Test both observer and victim views. |
| V3 contact guards | Blocked/parried/counter/immune contacts do not gain a flinch. Actual ragdoll contact stays limp; earlier ordinary contacts of the same move can react. NoKnock uses existing knockdown classification; do not infer ragdoll from arrival order. Missing attacker hero grants nothing. |
| V4 ownership | Active procedural attack and still-playing authored M1 keep their existing pose ownership without an additional flinch. Test real interrupted attack, hyperarmor and incoming stun ordering. A skipped flinch during authored interruption is documented behavior requiring human acceptance, not a queued reaction. |
| V5 accessibility | Reduced Motion before contact gives no flinch. Enable during a normal and hit-stop-frozen flinch: next pose step retires it, one bounded stance return completes, no resurrection when toggled off. Measure last-rendered-to-stance continuity and approve comfort. Attack/guard poses remain governed separately. Reduced Shake ON creates no new camera motion from this delta. |
| V6 lifecycle | KO, ragdoll, respawn/hero swap, missing rig/motors and removal during a flinch preserve limp cleanup, produce no stale pose/return on a new rig and no errors. Unsupported rigs must not crash; visual target is R15. |
| V7 recovery | Real launcher/slam into floor, wall and slope: launch displacement, knockdown duration, get-up control and protected knockdown window are unchanged OFF/ON. Damage may still apply during get-up protection. This row does not certify a new bounce or grant client authority. |
| V8 repetition/latency | Repeat ordinary contacts and multi-hit attacks under measured latency/jitter and low FPS. Existing entry blend/stance return remains continuous without stuck joints or extra camera/sound events; damage, stun and knockdown clocks stay server-owned. Obtain human readability approval on both clients. |

Return source/diff/hashes, strict/suite discovery/results and each OFF/ON row with frame timestamps/settings before enabling. Keep OFF pending that evidence. Next priority: CRD R442 resulting source and actual two-client/generated-decoder receipts; actual Claude R410/v40 spec on delivery; current-tree R444/R447/R449/R451 evidence and the remaining movement gates.
