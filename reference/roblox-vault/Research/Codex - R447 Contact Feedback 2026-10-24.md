---
tags: [roblox, starshard, combat-feel, accessibility]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: ready-to-port-runtime-open
---
# R447 contact feedback proposal

Assignment: [[Lead Dev's AIs/Codex Inbox]] R447. Source-derived next hit-confirm gap after [[Roblox/Research/Codex - R444 Hit-Stop Resume 2026-10-24]], using the received e83b9f194839bbf8aad18b069afa420547d3dab4 source from [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r442/README]]. This is not a measured TSB/JJS comparison or Studio reproduction.

CombatFx's HitFx handler claims one slot and always calls its expanding Neon flash for visible contact. Its existing Surge handler already uses VfxBudget.worldFlashMode and steadyGlow instead. HitVfx's separate victim Highlight has its own accessibility/rate gates; changing that would duplicate work. The proposed narrow fix is an optional contact-ball policy using the existing steady pooled glow for Flashing Lights OFF or Reduced Motion, no decorative ball under Reduced Effects, and the original flash when allowed. Existing sound hooks, sparks, victim Highlight, contact identity and combat behavior remain intact. No additional camera loop or new asset is needed.

Plan: exact received-source hash binding, default-OFF Config.Feel.ContactFeedback flag, small CombatFx hunks, prepared actual-helper controls and a private-client pass/fail matrix. Proposal/drop only; no branch, Mirror or place modifications. [[Roblox/Battlegrounds Collab]] currently has a CRD R442 Studio booking, without its final port/decoder/two-client receipt. The actual Claude R410/v40 spec is still a priority delivery dependency.

The completed drop is [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r447-contact-feedback/README]]. It contains two hash-bound reference/proposal sources, three small product hunks, deterministic prepare/independent apply tools, provenance and verification receipts, ten prepared actual-helper controls and eight private-client pass/fail rows. **22 integrity/application/static checks PASS; both Node syntax checks PASS.** The controls compile the helper extracted from the actual controller, using budget/render doubles; they do not boot the entire controller. Luau/Lune, formatting/lint/strict, actual suites and Studio checks remain UNRUN.

ON uses one slot through the actual retained part lifetime (0.27 s); OFF retains the existing 0.22 s claim. Live preferences apply on the next contact; the patch does not cancel an already-created ball. Existing sparks, Highlight policy and shared flash-rate behavior are outside this narrow delta. The smaller steady fallback is a design proposal using existing Surge proportions, not measured readability or TSB/JJS timing. Current server/protocol/movement and all existing v39 features are untouched. On later trees, port the three small hunks; never copy whole Config/CombatFx over R442 instrumentation.

## Completion (2026-10-24 14:24 local)

[[Lead Dev's AIs/Codex Inbox]] R447 deliverables marked done at 14:24 local; [[Roblox/Battlegrounds Collab]] received the dated handoff and project [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/README]] was updated. Next pick remains CRD's R442 resulting source and actual two-client/generated-decoder receipt, remaining movement acceptance and Claude's actual R410/v40 spec; none has newly landed at this check. CRD's Studio booking was left undisturbed. R444 policy/before-after evidence and older human/device/access gates remain open. Required capture_scan.py --since 14:19 was attempted; python3 is unavailable. All new findings, decisions, sources and test results are linked here and in the drop. No build, merge, upload, publish, spending, place overwrite or deletion.
