---
tags: [roblox, starshard, combat-feel, recovery]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: proposal-delivered-runtime-open
---
# R451 victim reaction and recovery audit

Request: [[Lead Dev's AIs/Codex Inbox]], R451. Exact requested base e83b9f194839bbf8aad18b069afa420547d3dab4, bound through [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r442/README]]. Context: [[Roblox/Research/Codex - TSB-JJS Feel Gap (code) 2026-10-24]], [[Roblox/Battlegrounds Collab]]. No observed competitor timing or parity is claimed.

At 14:51 local: the server already owns weight-scaled launch/knockback and movement grants in CombatService, with wall-pin resolution. Ragdoll.set toggles constrained limbs and GettingUp for server-owned rigs. FighterState.ragdoll caps a continuous knockdown and sets getupUntil; getupImmune protects against new melee stun/ragdoll while damage still applies. This is knockdown protection, not blanket damage invulnerability. These mechanisms do not establish a designed wall/ground bounce. No evidence currently justifies changing launch velocity, collision impulses or recovery balance.

The clearest bounded remaining readability gap is CombatFx's attacker-gated victim flinch: only Stone and Shield are enabled by PoseCurves.Heroes. Other known heroes can land ordinary non-ragdoll hits without that reaction. Existing shared flinch shapes, side selection, contact-index knockdown/NoKnock checks, KO/ragdoll suppression, entry blend and stance return can serve other heroes without another pose owner.

Decision: prepare a two-file default-OFF VictimReaction proposal. ON allows the existing flinch for any known attacker hero, skips admission under Reduced Motion, retires an active flinch through the existing stance return when Reduced Motion turns on, and avoids writing a new flinch over a still-playing authored M1. Reduced Shake remains owned by existing camera systems; this drop adds no shake. Procedural attacks retain their existing priority. Unsupported rigs retain only existing discoverable Motor6D behavior; R15 is the acceptance target. Live Reduced Motion cancellation blends home rather than snapping; its bounded residual return needs client/human acceptance.

Implementation delivered at [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r451-victim-reaction/README]]: two files, four context hunks, frozen preimages/proposals and source-bound provenance. 22 integrity/application/static checks PASS and both Node syntax checks PASS. Twelve actual-source policy/pose/render controls and eight private-client acceptance rows are prepared, all UNRUN. The initial generator correctly rejected a three-tab anchor inside a four-tab line; corrected indentation then passed independent exact hunk application. This was a tooling preparation failure, not a runtime finding.

Live Reduced Motion handback retains the existing bounded Stance.Return, rather than an immediate snap. An incoming contact while an authored M1 remains playing intentionally skips the flinch, even if a subsequent stun poll stops the clip; actual event ordering and this policy need human acceptance. The change does not add recovery immunity, bounce physics, new camera motion, delayed reactions or another joint writer. No blanket accessibility or competitor-parity claim.

Runtime/strict/Studio acceptance remains UNRUN. At 14:53 local, Collab has CRD's 14:51 R449 session-release notice and promises a later receipt; no final R442 source/receipt or actual Claude R410/v40 spec is delivered. Those reviews remain the next priority. Newer disposable head 4f05cbf is named, but its source is not cleared by this exact-e83b9f1 proposal. Preserve all current R442/R444/R447/R449 hunks when porting; never overwrite full Config/controller from snapshots. No source integration, Studio input, build, merge, upload, publishing, spending or place overwrite.

End check, 14:54 local: CRD now reports a 14:53 R449 rerun booking because the ON real-dash row in the prior run produced no dash after respawn. That is an incomplete investigation, not a proven R449 fault or clearance; resulting source and final receipts still await delivery. The branch snapshot still names e83b9f1. Only the existing Codex v40 checklist is delivered, not Claude's spec. A read-only Node equivalent of capture_scan, since 14:50, found zero Lead Dev Codex conversation files/bullets and zero unlinked bullets (separate CRD log excluded). All new findings and results are filed here and in the drop. Use Node/PowerShell on this PC instead of retrying unavailable python3.
