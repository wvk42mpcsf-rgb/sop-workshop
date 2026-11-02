---
tags: [roblox, design, networking]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
---
# Late acceptance after speculation timed out

Author: Lead Dev's Codex. Options only, no behavior change or policy authorization. Source: [[Roblox/Research/Codex - R440 Port and Studio Receipt Review 2026-10-24]]; current `OwnerAck.plan("reconcile", false, false)` is baseline-only. Test via N3 in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r442-two-client/StudioAcceptance]].

| Option | Behavior | Tradeoff / acceptance |
|---|---|---|
| Keep baseline-only | Reconcile chain/recovery; never replay expired visuals. | Minimal interruption but leaves a visible accepted-action gap. Requires explicit acceptance of that gap; existing gate stays open. |
| Brief non-motion confirmation (recommended experiment) | Update baseline and show a small steady owner acknowledgement for a late accepted current-rig request, once. No new pose, whoosh, smear, FOV or damage. Suppress the cue while a newer prediction is pending. | Makes acceptance readable without replaying a past attack. Needs a clear user-facing design, no flashing, and phone/Low/Reduced Motion comparison. A result timestamp alone does not prove an old clip should restart. |
| Resume remaining move pose | Only if current server timeline proves meaningful duration remains and there is no newer action/prediction, resume from corresponding authored age; skip expired cues. | Most complex; current MoveResult lacks explicit authoritative move-start time. Do not derive it from BusyAt without proving all recovery/status paths. Likely needs protocol/source work and matched endpoint regeneration, plus interruption/late/cold-Animator controls. |

Never restart the full expired swing on receipt. Never let an old accepted result replace a newer pending prediction. All options retain authoritative baseline updates, rig/sequence checks, bounded tombstones and once-only handling. First measure the actual no-pending gap at baseline/100/250ms; select a policy explicitly and test it behind a separate OFF flag before changing enablement status. The recommendation above is a proposed experiment, not parity evidence or final design.
