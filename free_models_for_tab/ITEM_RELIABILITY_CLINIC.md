# FOR TAB: item reliability clinic before more polish

> Overnight study, 2026-11-08 to 2026-11-09. Research and review plan only. No current SOP code, real client session, item, hit, input or physics was tested. Nothing is fixed or import-ready. The owner reports items sometimes not working, dull item feel, poor visual fit and unsatisfying aiming/knockback. Those are the reason to investigate, not reproduced diagnoses. The v635 repository export is historical and cannot identify the current failing item or script.

## The useful target

Start with **one existing item and one complete attempt**, from intending to act through recovery. The owner has not selected a favorite or a reference item, so do not invent that choice. For a later approved review, select an item with a reproducible complaint and understandable existing rules, record why, and keep the selection provisional until the owner judges it.

The goal is not to make every failed attempt hit. It is to make a legitimate attempt either produce the intended accepted result, or have a truthful, understandable reason not to. A real miss, blocked shot, cooldown denial, canceled activation, failed hit registration and accepted hit with invisible feedback must not all become the same symptom: "the item did nothing."

No wider roster change is justified by fixing one case. Other item families need their own contracts.

## Trace the first broken link

This is an authored diagnostic model, not a description of SOP's current architecture:

**Intent → input routed → action eligible → aim sampled → request received → server decision → hit/resolution → physical consequence → feedback → recovery/cleanup.**

### 1. Intent and input

Record the action the player meant to take, active input device, equipped item, camera mode, and whether UI or another action could be consuming input. Distinguish input not received from received-but-ineligible. A touch fire button, mouse location and controller center aim are not automatically the same intent source.

Evidence to recover later: which callback actually ran, with which equipped-instance identity and input state. An animation playing proves at most that a presentation path ran.

### 2. Eligibility

Identify the existing rules: equipped/alive state, cooldown, use limits, active ability conflicts and any current action locks. Do not change their values to make the complaint disappear. If a rule legitimately denies the action, determine whether the presentation communicates that denial or falsely promises readiness.

A local readiness indicator is not proof the server accepts the action. Roblox's [blaster tutorial](https://create.roblox.com/docs/en-us/tutorials/curriculums/gameplay-scripting/implement-blasters.md) explicitly demonstrates matching client/server cooldown behavior while the server remains the source of truth. Its heat mechanic is a teaching example, not an SOP mechanic proposal.

### 3. Aim and target geometry

Record the displayed aim point, sampled input coordinate, camera ray, selected world target, actual attack origin and attack direction. A reticle on a target does not prove the muzzle or melee volume has a clear route. Compare the [aiming contract](AIMING_CONTRACT.md) rather than immediately replacing the crosshair or adopting another weapon framework.

### 4. Request and decision

Separate "the client sent something" from "the server received, validated and accepted it." A server-owned action decision should be recoverable independently from local effects. Read the current request payload and its consumers before recommending new instrumentation or a remote redesign.

Roblox's [client-server boundary guidance](https://create.roblox.com/docs/en-us/scripting/security/client-server-boundary.md) names origin proximity, claimed-hit proximity, obstruction, action state and rate checks as weapon-targeting concerns. It also distinguishes valid numeric types from finite values. These are reference categories, not evidence that SOP lacks them or a complete security checklist.

### 5. Hit/resolution

For a rejected or missing hit, record the existing query type, origin, finite direction and length, filters, collision group, eligible target, world state and timing. [Raycasting documentation](https://create.roblox.com/docs/workspace/raycasting) states that client streaming can omit distant targets and that visual imposters are not raycast targets. The [hit-detection tutorial](https://create.roblox.com/docs/tutorials/curriculums/gameplay-scripting/detect-hits) notes that raycasting does not normally follow CanCollide automatically. Query eligibility and visible/collidable appearance are different facts.

A clean static target and a moving character near moving geometry are different cases. The security guide recommends a static-obstruction check for its latency-sensitive example; that does not authorize ignoring SOP's gameplay-critical moving obstructions. The latter requires an explicit time/authority policy, not silently copying either tutorial.

### 6. Physical consequence

An accepted hit is not proof that the target moved as intended. Recover which assembly was affected, existing velocity/constraints, anchored state, mass, physics owner and any simultaneous movement/recovery state. A bot-only result is not evidence of equivalent player-character behavior. Roblox's [network ownership guide](https://create.roblox.com/docs/physics/network-ownership) explains distributed simulation and responsiveness tradeoffs; no ownership change is prescribed here.

Do not solve a missing impulse with a stronger number until acceptance, target assembly and simulation ownership are known. That would mix a reliability problem with balance and may hide the failure.

### 7. Feedback and recovery

Separate the user's own input acknowledgment from accepted-hit feedback, victim response and bystander information. A large hit flash before confirmation can lie; no visible response after acceptance can make a working attack feel broken. The server/client [blaster flow](https://create.roblox.com/docs/en-us/tutorials/curriculums/gameplay-scripting/implement-blasters.md) provides a concrete example of local presentation, server validation and replication being separate steps, not a required architecture for every item.

Then trace unequip, death, respawn, repeated use and interruption. Ensure the current review does not confuse a stuck cooldown/effect lifetime with a hit failure. Use the existing [ability-lifetime study](LESSON_ABILITY_LIFECYCLE.md) and [resource source reviews](START_HERE.md) only for the relevant owner/cleanup question. Do not install them to obtain a diagram.

## Diagnose by evidence, not by how the symptom sounds

- **No input callback:** investigate routing, device/UI conflict and equipped-instance lifetime before hit math.
- **Input received, eligibility denied:** inspect the reason and readiness communication before projectile or knockback tuning.
- **Accepted action, wrong target point:** inspect coordinate and camera/attack-origin contracts before larger hitboxes.
- **Correct target point, obstruction/query rejects:** compare actual geometry, filters and timing. Do not turn a blocked route into an unconditional hit.
- **Hit accepted, consequence missing:** inspect assembly/ownership/state application before more particles.
- **Consequence correct, owner still dislikes it:** reliability has not answered visual fit, response timing or whether the decision is enjoyable. Move to feel/design evaluation, not a false "fixed" label.
- **No reproducible failure:** keep the complaint open with its uncertainty. Do not invent a cause just to complete a table.

## Minimum later-review record

Use an approved disposable review context, not player save data. This is a proposed recording contract, not installed logging:

- Build/version and item identity, family, device and scenario.
- Expected behavior under the existing rules, with source of that expectation.
- Observed behavior, exact step where expected and observed diverge, and whether reproducible.
- Attempt identity scoped to the review, equip/character lifetime and relative event times. No account tokens, persistent identifiers or private player data.
- Client intent versus server acceptance versus consequence versus presentation, each unknown if not measured.
- Rejection reason or error evidence, not just "failed."
- Source paths actually inspected, one candidate explanation, an alternative explanation and a falsifying observation.
- Smallest proposed change, protected systems touched, authority still needed and rollback proposal. These remain proposals.

Do not add telemetry by default. First use existing errors, state inspection and a narrowly scoped observation. Any later logging plan needs its own purpose, privacy boundaries and cleanup.

## A bounded scenario ladder, not an instruction to run tests tonight

After separate approval, use the same existing item and change one condition at a time:

1. Known ordinary target at a clear distance with a clear route, no simultaneous ability.
2. Correctly blocked route and genuinely out-of-range attempt. These should not be counted as registration failures.
3. Close target and near-edge cover, so camera/muzzle parallax is exposed.
4. Moving target, then attacker moving, with actual device/camera context recorded.
5. Repeated legitimate attempts, unequip/re-equip and interrupted recovery.
6. Bot target versus consenting human target in the same controlled situation, with physics-owner differences observed rather than assumed.
7. Representative lower-end device/network condition only once the simpler failure is understood.

Do not create a huge cross-product matrix before one ordinary attempt works and denial is understandable. Do not alter protected pillars, rounds, data or item-selection distributions to manufacture scenarios. No tests were executed for this document.

## Worked diagnostic example, deliberately fictional

An imagined item plays a launch animation and draws a beam, but the target does not move. The first hypothesis is weak knockback. An alternative is a server-denied hit while the local beam still plays. A third is correct acceptance but motion constrained by an active state.

A useful next observation is the accepted-hit/consequence boundary for that same attempt. Increasing impulse or adding a brighter hit flash would not distinguish those explanations. If the server rejected the shot because the muzzle was behind cover, the right result is not "force a hit." Review aim truthfulness and denial readability instead.

This is not a reported SOP event or code finding. It shows what evidence would change the recommendation.

## Return to the owner

Tab's useful report is: **which existing item was reviewed, the first proven broken contract, what remains unverified, the smallest proposed response, and whether the item is still unpleasant after correctness is separated from feel.** Include real before/after evidence only after a separately approved trial. If the evidence says the existing behavior is correct and clearly communicated, say so.

A source review, a compiling patch or a successful bot hit is not enough to call the core loop good. The owner's judgment and representative play remain separate from code correctness.

## Sources and scope

Roblox official engine documentation and teaching examples linked above were fetched November 8, 2026. Relevant sections: raycast hit/filter/streaming behavior; weapon-targeting and input-validation guidance; client/server blaster flow and cooldown; network ownership/responsiveness. Teaching sample values are not SOP defaults. No current game files were audited for these claims, no example code was copied or executed, no new dependencies/assets were acquired, and no gameplay outcome was observed.
