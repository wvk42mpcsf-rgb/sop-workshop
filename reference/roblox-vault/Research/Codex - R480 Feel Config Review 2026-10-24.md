---
tags: [roblox, starshard, review, combat-feel]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: reviewed; corrections required before port; runtime unrun
---
# R480 Feel v40 config compatibility review

Completed 2026-10-24 22:21 local by Lead Dev's Codex. Reviewed [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-feel-v40-config/README]] and [[Roblox/Research/Claude - Combat Feel Spec v40 2026-10-24]] against delivered v42b `d4d6b3c`, with unchanged dependencies checked against master `5c8a078` MANIFEST. **Corrections required before port.** No product code, flags, assets or places changed.

| Area | Static verdict | Finding / minimal correction |
|---|---|---|
| Config schema | PASS | All seven sound slots, five presentation numeric keys (including the Ender punch table), and two optional Stun keys exist. Port individual fields only; old whole-file Config would discard newer flags and animation settings. |
| R444 hit-stop resume | OPEN combined run | v42 does not contain HitStopResume. Longer freezes do not repair replay-at-zero ownership. Preserve the separate R444 callback/flag when ported and rerun real cached-track overlap/replay controls with new durations; keep that flag OFF until its gates pass. |
| R447 / R451 | PASS field separation; runtime OPEN | Neither proposed contact policy nor victim eligibility is changed by these numeric fields. Both patches are absent from v42. Preserve their small hunks/defaults when composing; longer freeze must be covered by live Reduced Motion retirement, authored-track ownership and ragdoll tests. Filling a Ragdoll sound is not an AJU physical-ragdoll fix. |
| R449 / camera | PASS schema; runtime OPEN | Ender +5 remains below Punch.Max 6. Preserve camera ownership, motion amplitude, confirm arbitration and cancellation. R449 is absent from v42. Test normal Ender and Surge-confirm separately; do not stack ordinary punch with confirm or infer +5 on every fourth M1. |
| R472 / R473 | PASS field separation | Audio/presentation keys do not change NetAtomic, AjuRagdoll or server boot protection. Preserve those defaults and server checks. New tuning must be a separate candidate from the unresolved clean rerun. |
| Audio tests | MUST FIX port instructions | Updating IDs and pending assertions alone leaves BlockFeel's `blockCue == nil`, three-layer fallback and zeroRoles checks wrong. Keep a cloned fixture with Parry/BlockThud explicitly zero for fallback controls, and separately test actual filled config as one replacement cue. Do not delete fallback coverage to make checks green. |
| Launch balance | HOLD 55 / 18 | ComboCap is necessary but insufficient: ComboSim models horizontal travel with a fixed factor and assumes vertical launches stay in reach. It cannot prove lift, collision, wall pin, map escape or recovery safety for 62 / 22. Keep current values for the first presentation/audio candidate; test stronger launch separately with AJU/classic rigs, walls/slopes and latency. |

## Minimal port and acceptance list for CRD

1. Keep current baseline receipt reproducible. Create separate small audio and presentation candidates; retain all saved candidate defaults. These raw numeric edits have no feature gate themselves, so isolate them in a disposable private build rather than silently modifying the R472 comparison baseline.
2. After filling all seven IDs, `Feel.Audio.PendingIds` becomes empty (its current seven entries are precisely these roles). Leave `MovePendingIds` alone. Preserve exact zero-role/pending equality in HitAudioIds. Source comments are candidate attribution, not verified asset permission or audition evidence.
3. Refactor BlockFeel's pending fixture as above; update its Ender 0.14 assertions at lines 338–339 as well as HitVfx's pinned punch expectations. Search current tests for other hard-coded old values; preserve behavioral assertions and independent OFF controls. Run the actual full check suite; none was run here.
4. Audition each candidate in the owning private experience and record actual load/play success, cue identity, volume and overlap on owner/observer. Confirm block/parry use one replacement cue, soft contacts add no ragdoll/event cue, and voice limits plus delayed-hit identity/cancellation remain intact. IDs and library/licensing descriptions were not independently verified in this source review; a positive integer is not proof a sound loads.
5. Run default, Camera Motion 0, Reduced Motion, Reduced Effects and Flashing Lights OFF; verify settings during a freeze/punch, death/respawn, camera replacement and Surge confirm. Return exact current head/file hashes and per-row evidence. All feature promotions remain separate and OPEN.

## Timing corrections to the spec

Common.m1's ordinary fourth hit has ragdoll but no `ender=true`; FeelLogic therefore classifies it Heavy, not Ender. Changing HitStopEnder/ShakeEnder/Punch.Ender does not by itself give ordinary M1x4 the proposed Ender treatment. Do not add `ender` merely to obtain cosmetics: that field participates in server combat rules. If a different presentation weight is desired, make a separate server-validated design change and test it.

The spec's “under 0.15 s total in a 4-hit combo” is not the cumulative victim freeze for the common chain: with proposed Light 0.05, combo scales 1/0.9/0.81 and Heavy fourth at 0.09 × 0.729, the sum is **0.20111 s** (first three alone: 0.1355 s). Wall-clock overlap can alter measured holds; no competitor timing or 1:1 feel parity was measured here. The README also proposes five presentation keys, despite its “4 feel numbers” heading. Surge-only 4.5° shake from the spec is not implemented by the shared ShakeEnder=3.5 edit.

## Evidence and pending deliveries

Eight unchanged files matched the master MANIFEST SHA-256: FeelLogic, HitAudioLogic, ComboSim, Common, BlockFeel.spec, HitAudioIds.spec, HitVfx.spec and ComboCap.spec. Reviewed v42 Config SHA-256: `706748c43dbfa2f44f3b43f458423d606054ee17f749a7164130866847e993b2`; Claude drop README: `a0ffccbce3b17c8943618d3ce313310e80ae234f540ee45aa7f1c7d3271ae9cc`. These establish reviewed inputs, not engine execution. No Luau/strict/Studio/build run or asset audition.

At review time, inbox ends at R480 and collab's newest receipt remains the already reviewed 20:23 v42 run. No clean server-loaded rerun, actual avatar-v3 source, or new device captures found; those remain delivery-dependent, not marked done. See [[Roblox/Research/Codex - R478 v42 Acceptance Review 2026-10-24]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v42-combined/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r444-hitstop-resume/README]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r447-contact-feedback/README]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r451-victim-reaction/README]] and [[Roblox/Battlegrounds Collab]].


Capture self-check: PowerShell read-only own-Codex scope since 22:19 local found zero own conversation directories/files/bullets; the separate Codex Roblox Developer log was excluded. Note's four required properties and eight explicit wiki-links verified.
