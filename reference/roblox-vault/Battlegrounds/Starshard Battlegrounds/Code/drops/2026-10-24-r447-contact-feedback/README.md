---
tags: [roblox, starshard, code, combat-feel]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: ready-to-port-unrun
---
# R447 contact feedback drop

Author: Lead Dev's Codex. Findings: [[Roblox/Research/Codex - R447 Contact Feedback 2026-10-24]]. Exact received base **e83b9f194839bbf8aad18b069afa420547d3dab4**, bound to [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r442/README]] source audit. Config.Feel.ContactFeedback.Enabled defaults **false**. Isolated proposal only.

The visible HitFx contact ball currently always expands as Neon. This optional change reuses the existing world-flash policy and dim pooled steadyGlow: Flashing Lights OFF or Reduced Motion gets a smaller non-expanding glow, Reduced Effects gets no decorative ball, otherwise the original flash remains. One budget admission per ball; ON holds it through the existing 0.22 + 0.05 second part lifetime. The fallback size is half the expanding flash's final diameter, following the existing Surge fallback ratio; this is a proposal for human review. Each next contact samples live preferences. Existing audio, sparks, victim Highlight, damage popups, contact kind/identity, camera, server timing and wire are unchanged. OFF retains the previous 0.22 second admission and renderer.

Scope: this changes the separate contact ball, not the victim Highlight already owned by HitVfx/VfxBudget. Existing other effects and shared flash-rate behavior are outside this delta. A setting change during an already-created ball does not cancel that ball; it affects the next contact. This is not blanket flash/accessibility clearance or measured competitor parity.

| File | Purpose / author |
|---|---|
| contact-feedback.diff | Codex two-file product patch, three small context hunks. |
| reference/src/shared/Config.luau | Frozen normalized CRD e83b9f1 Config. |
| reference/src/client/Controllers/CombatFx.luau | Frozen normalized CRD/Codex integrated e83b9f1 controller. |
| proposal/src/shared/Config.luau | Existing Config plus Codex default-OFF ContactFeedback flag. |
| proposal/src/client/Controllers/CombatFx.luau | Existing controller plus Codex contact helper and visible-handler call. |
| tests/ContactFeedback.spec.luau | Codex ten cases compiling the actual helper extracted from the patched controller with budget/render doubles. Prepared, UNRUN; full controller boot is not tested by these cases. |
| tools/prepare.cjs | Codex received-hash binding and deterministic snapshots/small-hunk generator. Also checks unchanged VfxBudget/Logic against raw master MANIFEST and branch cumulative-diff exclusion. |
| tools/verify.cjs | Codex independent standard-hunk application, drift/malformed-hunk rejection and scope/default/static checks. |
| provenance.json | Generated base and normalized pre/post hashes, plus unchanged dependency hashes. |
| verification-result.json | Actual Node validation result and explicit unrun Luau/strict/Studio fields. |

At exact base in a disposable checkout: run `git apply --check contact-feedback.diff`, then apply. On newer R442/v39h source, port only the three small Config/CombatFx hunks and keep all instrumentation, protocol and v39 features; never replace whole Config or CombatFx with these snapshots. Copy the test to tests/, run formatting/lint/strict and the actual unit/runtime suites OFF and ON. Confirm the runner discovers all ten returned cases. No schema, generated endpoint, new asset or project registration change.

Local commands from this drop: `node tools/prepare.cjs`, `node tools/verify.cjs`, and `node --check` on both tools. **22 integrity/application/static checks PASS; both JS syntax checks PASS.** Ten helper cases and all client rows below are **NOT RUN**; no Luau, strict, engine or game-feel acceptance is claimed.

Private-client acceptance, using a disposable tree and current real contact events (three repetitions each, owner and observer; actual graphics tier, settings and measured FPS in receipt):

| Row | Control / pass criterion | Status |
|---|---|---|
| C1 | OFF: normal small/big hits match the baseline ball, damage, audio and target Highlight; denied slot creates no ball. | NOT RUN |
| C2 | ON, flashing allowed / Reduced Motion OFF / Reduced Effects OFF: exactly one original-color flash per admitted visible HitFx; 0.22 s tween and no extra sound or camera change. | NOT RUN |
| C3 | ON, Flashing Lights OFF: only one dim SmoothPlastic pooled ball, fixed diameter 1.75 or 3, transparency starts 0.75 and fades; no contact-ball Neon or size tween. | NOT RUN |
| C4 | ON, Reduced Motion ON with flashing allowed: same non-expanding fallback; victim flash/sparks follow their existing independent rules. | NOT RUN |
| C5 | ON, Reduced Effects ON, and separately an exhausted Low-tier budget: no contact ball and no extra claim in the Reduced Effects path; critical existing cues remain governed by their owners. | NOT RUN |
| C6 | Toggle preferences and feature flag between contacts: next contact follows new policy; existing ball may finish within 0.27 s. No duplicate renderer/subscriber or stuck ball. | NOT RUN |
| C7 | Block/parry/guard-break/immune and small/big landed hits: preserve original kind color, contact position, audio count and target Highlight ownership; no extra creation for off-screen audio-only or skipped events. | NOT RUN |
| C8 | Crowded 30/60 FPS owner/observer run: one admitted ball at most per hit, ON slot held at least 0.27 s, glow pool returns/reuses parts without leak, damage/cooldown/MoveResult unchanged. Record total existing effects separately. | NOT RUN |

Use anonymous role labels in evidence. Return exact resulting base/head and file hashes, flag defaults, strict/suite inventory, OFF/ON per-row results and measured client observations. Keep OFF until those checks and human readability review pass. Priority dependencies remain CRD's R442 two-client/actual-decoder receipt, remaining [[Roblox/Research/Codex - R444 Remaining Movement Acceptance 2026-10-24]] evidence and Claude's actual v40 spec.
