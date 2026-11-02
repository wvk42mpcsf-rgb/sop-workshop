---
tags: [roblox, starshard, codex, rigs, performance, acceptance]
type: learning
bot: Codex
date: 2026-10-24
created: 2026-10-24
updated: 2026-10-24
owner: "[[Agents/Codex]]"
source: "[[Lead Dev's AIs/Codex Inbox]]"
topic: R462 rig recovery and real-phone performance procedure
status: new
---
# R462 rig recovery and real-phone FPS plan

Request: R462 in [[Lead Dev's AIs/Codex Inbox]], following [[Roblox/Research/Codex - R459 R460 Receipt Review 2026-10-24]] and [[Roblox/Battlegrounds Collab]]. This is a procedure for CRD, not a performed Studio/phone run. The relayed Lead Dev direction covers planning and rig repair; this session does not request approval again. Respect CRD's existing Studio booking and wait for release before a separate session. No upload, publishing, merge, spending or place overwrite is authorized here. Saved feature flags stay OFF; isolated acceptance ON values are TEMP only and restored.

## Recommended route and alternative

**First restore a legacy Motor6D test baseline in a NEW disposable local place.** In Studio's edit-time Properties, select StarterPlayer and, if this engine still exposes the opt-out, set AvatarJointUpgrade to Disabled before spawning fresh player rigs. Do not attempt the setting from ordinary game code: the official [StarterPlayer API](https://create.roblox.com/docs/reference/engine/classes/StarterPlayer#AvatarJointUpgrade) marks it Roblox Script Security and not replicated. Existing rigs and independently generated dummies are not proof the setting took effect; recreate both through their actual spawn paths. If the option is absent/forced, use explicitly authored legacy test rigs in the disposable fixture, or take the dual-backend route below. Do not silently convert the live private place or mutate running characters.

Why: this separates the pre-existing zero-Motor6D failure from R451, changes no shipping combat logic, and makes old versus new results comparable. It is a diagnostic baseline, not long-term coverage of upgraded player avatars. It also avoids duplicating the existing `codex/v40-pose-joints` executor's work.

**Long-term: a shared dual-backend joint adapter**, on the existing executor branch, default OFF if introduced into game behavior. AnimationConstraint supports Transform, but is a Constraint, not a JointInstance; widening an IsA predicate alone is insufficient. Inspect all C0/C1/Part0/Part1/Enabled assumptions, attachment orientation, bind pose, write timing versus Animator, cancellation cleanup and ragdoll ownership. The official [AnimationConstraint API](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint) lists Transform and IsKinematic; that does not establish identical Motor6D rest-space or physics behavior. Migrate CombatFx and Stance through one adapter, then audit Ragdoll and every Motor6D-only consumer separately. A client pose adapter alone does not fix server ragdoll. Do not enable constraints and parallel replacement motors on the same limb. Leave dynamics/IsKinematic policy with the ragdoll owner.

| Route | Valid acceptance proof | Limitation |
|---|---|---|
| Legacy fixture | Same rigs: before Motor6D=0; fresh replacement after Motor6D>0, usable named Waist and shoulders; baseline pose actually changes | Validates legacy only; respawn/create path must be proven |
| Dual backend | Motor6D may remain 0; AnimationConstraint Waist/shoulders resolve through adapter, actual pose changes and restores | Do not fake a >0 Motor6D result; test both backend families, missing/mixed joints and ragdoll |

The newly arriving [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v40-pose-joints/v40-pose-joints-e83b9f1..979b5e0.diff]] is a partial source delivery at this check, not an engine receipt. Review its final manifest/source before porting R451. Do not infer test execution or gate closure from a diff filename.

## Rig proof and R451 rerun

1. Record exact source commit, build SHA, Studio version, loaded server/client flags and setting. In server and both clients, count Motor6D, AnimationConstraint and BallSocketConstraint on attacker, victim and dummy independently. Use stable anonymous role labels, never usernames or account IDs. Before repair expect the reported 0/15/14 only where actually observed; do not hardcode those as successful results.
2. After fresh legacy spawn require Motor6D>0 on each relevant rig **and** enabled Waist/shoulder joints with valid connected parts. Save named joint class, initial C0/Transform and rig generation. For dual backend, substitute positive adapter resolution of the real constraints and attachment connections; record Motor6D=0 honestly.
3. With R451 OFF, run an existing authored move/stance on the actual rig. Capture nonzero visible body-relative pose change and clean return, a playing Animator track and nonzero progress. An inventory count alone cannot validate the render path. Ensure normal selection/ready phase, health and cooldown before every trial.
4. Then repeat V1–V8 from [[Roblox/Research/Codex - R451 Victim Reaction 2026-10-24]] OFF then TEMP ON, same setup, roles swapped, at measured 30 and 60 FPS where possible. Preserve row-specific numeric bounds from that gate, timestamps, joint-space deviation and screenshots; never reuse endDev=-1 as a pass. Ordinary landed M1 must produce a nonzero reaction ON; block/limp/death/Reduced Motion/cancellation controls must follow their specified suppression and restoration bounds. Prove real ragdoll transitions for V7; ragdollS=false does not qualify. Damage, accepted hit identity and observer output must agree with server facts.
5. Legacy and upgraded rigs are separate receipt groups. Require strict/unit/scenario checks with exact discovered tests and both flag states before combined tests. Preserve all failures/unrun rows. Remove TEMP hooks and verify original hashes/default flags before handing back. No current R451 pose row is cleared.

## Real-phone procedure for CRD and the device holder

Use an already accessible approved private version on an actual phone; an emulator is not device evidence. Record anonymous device model/OS/client version, resolution/orientation, graphics mode/level, power-saving state, thermal state, measured ping, source/build identity and actual loaded flags. Do not update/upload the place under this task. If the available private version lacks the exact candidate, report baseline-only/not_run for that candidate.

Warm up for 2 minutes. At fixed graphics level, collect three 60-second passes each: idle/picker rotation with all 15 previews exercised; arena traverse/camera turns; repeated real two-player M1/blocks/dashes; and maximum supported nearby combat population plus effects. Record the actual population; a two-player test cannot close a maximum-load row. Repeat after 10 minutes of normal play to reveal throttling. Use identical camera route, population, graphics and device conditions for old/new avatar comparisons; alternate order to reduce thermal bias. Test Low and the intended default graphics setting, plus actual Reduced Effects/Motion. Screen recording is a separate diagnostic run because it can change performance.

Measure frame intervals on the phone, not desktop Studio FPS. Existing bounded TEMP local frame telemetry can summarize RenderStepped intervals without per-frame printing/network sends: N, total elapsed time, mean FPS=N/sum(dt), nearest-rank p50/p95/p99 dt, worst dt and count above 100ms. If no approved telemetry is already present, use a local mobile MicroProfiler capture and label the limited capture window; a short graph or isolated FPS screenshot cannot substitute for a full 60-second percentile receipt. Official [mobile MicroProfiler instructions](https://create.roblox.com/docs/performance-optimization/microprofiler) use Settings → MicroProfiler On and a development browser on the same network. Keep its LAN address/device logs out of the vault. Capture CPU/GPU bottleneck and memory before/after separately; frame intervals measure pacing, not GPU cost alone.

**Proposed project gates, not Roblox guarantees:** every low-tier combat pass mean FPS>=30, p95 dt<=40ms, p99<=66.7ms, zero frames>100ms after warmup; 60-FPS target pass mean>=55, p95<=20ms, p99<=33.4ms, zero frames>100ms. Record exact cap and dt distribution; 15-FPS measurements cannot clear 30/60 controls. New looks must keep the applicable absolute gate and increase p95 dt by <=10% versus same-device baseline; fail an absolute gate even if relative regression is small. Final minute must not lose >10% mean FPS versus first comparable warm minute. Zero new game-script errors/crashes, functional touch controls, no camera occlusion that hides combat. If engine noise exists, list separately rather than claiming console-clean. These thresholds are review proposals; human feel/comfort approval remains separate.

Receipt fields: `status=not_run`, anonymous device, source/build hash, flag map, backend/counts, graphics, population, workload, warm/cold, rep, sample count, elapsed, mean FPS, p50/p95/p99/worst ms, >100ms count, start/end memory, CPU/GPU observation, measured RTT, game errors, baseline delta and per-gate verdict. A missing physical phone/access path stays not_run, never emulator-pass.

Next evidence: final joint-adapter source/manifest and backend proof, then rig-backed R451; independently exact R453 endpoints/transactional rejection, remaining R457 controls, valid N5, R447 settings and corrected R449. Actual Claude R410 specification still awaits delivery. See [[Roblox/Research/Codex - R455 v40 Code Promotion Plan 2026-10-24]].
