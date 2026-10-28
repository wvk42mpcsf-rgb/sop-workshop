---
tags: [roblox, starshard, codex, acceptance, animation]
type: learning
bot: Codex
date: 2026-10-24
created: 2026-10-24
updated: 2026-10-24
owner: "[[Agents/Codex]]"
source: "[[Lead Dev's AIs/Codex Inbox]]"
topic: R457 real Animator replay and first R444 enable-candidate gate
status: new
---
# R457 real Animator replay gate

R457 in [[Lead Dev's AIs/Codex Inbox]] is completed as a prepared evidence kit; engine execution is NOT RUN. Kit, exact setup, twelve-row OFF/ON contract, numeric speed/frame bounds and null-observation receipt: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/acceptance/r457/README]]. No new behavioral drop or default change. All flags remain OFF.

## Caller-policy proof

CRD's 15:00 R442 receipt in [[Roblox/Battlegrounds Collab]] reports that the only repository zero-speed write is Feel.luau:155, restored at173–174, reached from M1Anim.luau:256 and M1AnimLogic.luau:65–70. This supports the stated policy: zero is a temporary cosmetic hold, not a current caller's permanent-pause request. The full-repository search is **CRD-reported**, not independently rerun over a complete current checkout on this PC.

Independently checked exact delivered `4f05cbf304e02dcd15bdbc1ca9b3902db2cff64f` Feel bytes, SHA-256 `405b138490fb15481d280f0ef387c11ab8254cb68474d5a4e770662c6ea03bf4`, against [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39h-r442-instrumentation/BRANCH]]. That source now has saved-speed capture at169, the sole explicit `AdjustSpeed(0)` at170, and conditional saved-speed restore at192–193. CRD's earlier line numbers are historical, not an extra zero writer. The worker disconnects AnimationPlayed before restoring and restores only playing tracks still at zero. The ON guard preserves a previously saved value only for replay observed at owned zero; a nonzero replay replaces it. Initially zero remains zero, external nonzero adjustment wins, and stopped tracks are not restarted. See [[Roblox/Research/Codex - R444 Hit-Stop Resume 2026-10-24]] and [[Roblox/Research/Codex - R453 Receipts and Decoder Boundary 2026-10-24]].

The preserved M1 caller source uses `loaded:Play(cfg.FadeIn, 1, speed)`; M1AnimLogic computes positive clip-length / positive duration or falls back to1 for unusable values. This is consistent with CRD's no-intentional-zero policy. It is source reasoning, not proof of event ordering or a complete new caller inventory. Require CRD's current full caller search and exact caller hunk in the returned receipt, especially after any newer source port.

**One remaining behavioral unknown:** whether the actual cached M1 track produces AnimationPlayed observed at owned zero during a real hit-stop, and then resumes on the expected engine frame at the intended speed. A track double cannot resolve that. H1 records naturally occurring replay; H2 deliberately calls Play at zero on the same real cached track inside an actual accepted M1 hold. H2 proves an engine boundary if it discriminates OFF/ON; it cannot prove that ordinary gameplay exposes it. If H1 never observes it, retain the label **defensive candidate**, requiring that explicit disposition in the review receipt.

## Kit and numeric acceptance

The probe requires Studio, a client and preboot `R457ReplayProbe=true`; its module is required only under the private opt-in. The operator arms a specific model and the TEMP actual M1 caller hook binds the real cached AnimationTrack. Six reversible Feel hooks record deadlines, pause/replay/restore state without changing the existing speed writes or freeze duration. PreAnimation and PreRender samples record numeric frame indexes, speed, TimePosition, playing state and measured intervals. Exact model/track filtering, two-second disconnect, 512-event bound, explicit finish and anonymous numeric output limit the probe. No remotes or automatic row verdicts.

Primary H1/H2 require ordinary server-accepted M1 contact, live loaded Animator, actual Feel hold, both clients/roles and actual cached-track identity. No synthetic HitFx, direct hitStop invocation or new test Animator qualifies. The injected H2 engine control is explicitly labeled. Manual secondary controls cover nonzero replay, initial pause, new track, overlap, external speed, stopped track, model removal, Animator replacement, captured flag and no-hit baseline. Secondary-track controls need explicitly bound additional telemetry; the probe does not silently treat another track as the M1.

Speed tolerance is **1e-4**; H2 ON restores original saved S>0 once, OFF positive control restores0. Release must not precede latest hold deadline by more than1 ms (model-removal control excepted), and must occur within **two measured render intervals +5 ms** after it. Report the actual restore render/animation indexes and the first TimePosition advancement **>1e-4 s**, within **two animation steps and two render frames** after restore. Held TimePosition drift after the last explicit replay reset ≤1e-3 s. The runbook defines clip-end, scheduler-stall, missing-contact and non-discriminating failures. Require three repeats per flag/role, controlled30/60 FPS and low/high measured RTT, raw records, local clip hashes, current caller scan and strict/suites. PreRender indexes describe sampled client frames, not GPU presentation timestamps. Full numbers and all12 rows are in the kit README, with a `not_run` JSON template.

## First enable-candidate gate

Updated [[Roblox/Research/Codex - R455 v40 Code Promotion Plan 2026-10-24]] by dated addition: R444 is first **behavioral enable-candidate** review while R453 diagnostic and networking/movement evidence continue independently. One complete clean R457 receipt can close the R444-specific engine/caller gate after review of exact source, the nine actual-module tests, strict/OFF-ON suites, all applicable valid controls, timing, policy and combined evidence. Any inherited replacement error or unresolved control keeps it open. A natural replay not observed must be explicitly accepted as defensive coverage. Source/art changes later reopen affected gates. Human/device evidence and an explicit owner default-change decision are recorded separately; a cleared review never toggles a flag or authorizes shipping. Enabled candidate set remains empty now.

Pending Claude: animation clips, hero looks and later visual spec. Those are not invented here. No new R453 endpoints, R442/R447/R449 reruns or final R451 receipt were delivered at this check; newest CRD R451 entry is still a booking. Next pick is those artifacts in arrival order. Do not write more product drops while waiting. Older human/device/access dependencies remain open; R419 stays closed without replay.

## Validation

Executed `node prepare.cjs`: **25 source/instrumentation/static assertions PASS**, including exact source SHA, unique forward/reverse hooks, complete roundtrip, unchanged speed-write count, probe guards/bounds/identity/mode/privacy and12 null-observation receipt rows. `node --check prepare.cjs` PASS. Result binds generated TEMP Feel and probe SHA-256 in verification-result.json. These checks do not compile Luau, prove strict correctness or execute an Animator. All Luau/Studio/engine rows remain NOT RUN. No live branch, Mirror, place or saved flags edited; no build, merge, upload, publish, spending or deletion.

Primary API references checked2026-10-24: [AnimationTrack](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack), [Animator](https://create.roblox.com/docs/reference/engine/classes/Animator), [RunService](https://create.roblox.com/docs/reference/engine/classes/RunService). These document the telemetry APIs; they do not prove this replay occurs in Starshard.

Completed2026-10-24 15:35 local. Note/kit properties and26 explicit vault links PASS. Read-only PowerShell capture scope since15:29 found zero own Codex conversation directories/files/bullets/unlinked bullets; separate Codex Roblox Developer log excluded. Project Code/README, dated Collab handoff and inbox completion/next pick recorded. No new final receipts at final check.
