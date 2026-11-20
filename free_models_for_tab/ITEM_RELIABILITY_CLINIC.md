# FOR TAB: item reliability clinic before more polish

> Overnight study, 2026-11-08 to 2026-11-09. Research and review plan only. No current SOP code, real client session, item, hit, input or physics was tested. Nothing is fixed or import-ready. The owner reports items sometimes not working, dull item feel, poor visual fit and unsatisfying aiming/knockback. Those are the reason to investigate, not reproduced diagnoses. The v635 repository export is historical and cannot identify the current failing item or script.

## The useful target

Start with **one existing item and one complete attempt**, from intending to act through recovery. The owner has not selected a favorite or a reference item, so do not invent that choice. For a later approved review, select an item with a reproducible complaint and understandable existing rules, record why, and keep the selection provisional until the owner judges it.

The goal is not to make every failed attempt hit. It is to make a legitimate attempt either produce the intended accepted result, or have a truthful, understandable reason not to. A real miss, blocked shot, cooldown denial, canceled activation, failed hit registration and accepted hit with invisible feedback must not all become the same symptom: "the item did nothing."

No wider roster change is justified by fixing one case. Other item families need their own contracts.

## Read one branch, then stop

This is reference depth, not a reading assignment. Start from one observed attempt or one clearly labeled unknown. Pick the row that matches the **first unresolved boundary**, read only that section, and return one observation or missing fact to the [truth sheet](ONE_ITEM_TRUTH_SHEET.md). A symptom chooses where to look; it does not establish the cause. If the row already has a supported answer, move to the next actual disagreement rather than repeating the study.

| First question you cannot answer | Jump to one section | Stop with |
| --- | --- | --- |
| Did the intended input reach an eligible action? | [Intent-to-recovery chain](#trace-the-first-broken-link) | The first known/unknown boundary, not a rewrite |
| What did the hit query actually ask, especially at close range? | [Sweep, overlap and bounds](#no-hit-depends-on-what-the-query-asked) | Actual query family, starting condition and current target rule |
| Why would visible contact differ from a callback or repeat hit? | [Physical contact events](#physical-contact-events-are-not-a-general-overlap-test) | Movement/event/target-policy distinction, only if this item uses contact events |
| Did interruption or late work interfere with the next use? | [Recovery and lifetimes](#recovery-can-break-the-next-attempt) | Ended presentation versus persistent eligibility and accepted consequence |
| What evidence is enough to classify this complaint? | [Diagnosis categories](#diagnose-by-evidence-not-by-how-the-symptom-sounds) | One supported category or explicitly unresolved gap |
| What would a later bounded comparison need? | [Minimum record](#minimum-later-review-record) and [scenario ladder](#a-bounded-scenario-ladder-not-an-instruction-to-run-tests-tonight) | One proposed comparison, with permission still separate |

For a known aiming/preview mismatch, use the [aiming contract](AIMING_CONTRACT.md). For accepted-hit motion, use the [knockback contract](KNOCKBACK_CONTRACT.md). For a correct result that still feels dull or looks wrong, leave this diagnostic branch and use the [visual studies](VISUAL_FIT_STUDIES.md) or [competitive-choice lesson](LESSON_COMPETITIVE_CHOICES.md). Do not read every technical branch before answering a taste or challenge question.

## Trace the first broken link

This is an authored diagnostic model, not a description of SOP's current architecture:

**Intent → input routed → action eligible → aim sampled → request received → server decision → hit/resolution → physical consequence → feedback → recovery/cleanup.**

### 1. Intent and input

Record the action the player meant to take, active input device, equipped item, camera mode, and whether UI or another action could be consuming input. Distinguish input not received from received-but-ineligible. A touch fire button, mouse location and controller center aim are not automatically the same intent source.

Evidence to recover later: which callback actually ran, with which equipped-instance identity and input state. An animation playing proves at most that a presentation path ran.

#### Held input: release, cancel and interruption are different evidence

November 9 official-API follow-up, not a current-item diagnosis. For an existing hold/charge/block action, an ordinary press/release is only one path:

| Existing input route | Documented contract | Diagnostic trap to check, not a claim about SOP |
| --- | --- | --- |
| `UserInputService.InputEnded` | Fires when input ends while the client window is in focus; the docs say it does not fire while minimized. `gameProcessedEvent` describes engine/UI processing. | A hold cannot assume an ordinary End callback always arrives. A blanket UI-processed early-return can also discard the end of an attempt that this action already owns. Inspect that actual path before changing filters. |
| `ContextActionService` binding | A binding can receive `Cancel` when an in-progress input is rebound over or unbound. That callback's `InputObject` can be `KeyCode.Unknown` / `UserInputType.None`. Bindings can pass or sink input. | Filtering by the original key/type before handling Cancel can discard the cancellation. End-only cleanup and Cancel-only cleanup are different coverage. |
| Window focus versus Roblox menu | `WindowFocusReleased` signals client-window focus loss; `GuiService.MenuOpened` signals opening the CoreGui escape menu. | Opening a menu is not proof that the OS window lost focus. They need separate observations and an explicit local interruption policy. |
| An existing `InputAction` route | `Pressed`/`Released` apply only to Bool transitions. Other types use state changes; disabling the action resets its state. | Do not assume every action type emits a Bool release, or transfer ContextActionService callback fields to this API. |

A fictional sequence: a legitimate Begin starts local charging, UI takes over, cancellation arrives with Unknown/None, a key-only filter drops it, and the old charge flag survives. That is a conditional control-flow explanation, not an executed reproduction. First recover the selected item's actual API, attempt identity and handled state; do not add every event as a competing stop handler.

For a separately approved comparison, use ordinary release then the first relevant interruption: menu, focus loss, rebind or unequip. Explain what ends local hold/preview state and what happens on the next legitimate attempt. Ending a local hold must not silently refund a charge, bypass cooldown or undo an already accepted projectile. No event listeners, telemetry or test sessions were added.

Sources read November 9: [UserInputService](https://create.roblox.com/docs/reference/engine/classes/UserInputService.md), [ContextActionService](https://create.roblox.com/docs/reference/engine/classes/ContextActionService.md), [InputAction](https://create.roblox.com/docs/reference/engine/classes/InputAction.md), [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService.md). The current ContextActionService page recommends the Input Action System for new work; this note diagnoses the API already in use, not a migration request or permission to rewrite input.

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

## 'No hit' depends on what the query asked

The [WorldRoot API](https://create.roblox.com/docs/reference/engine/classes/WorldRoot.md), [RaycastParams](https://create.roblox.com/docs/reference/engine/datatypes/RaycastParams.md) and [OverlapParams](https://create.roblox.com/docs/reference/engine/datatypes/OverlapParams.md), fetched November 9, 2026, expose a useful distinction: a path query, an occupied-volume query and a bounding-box candidate query answer different questions. Do not swap them solely because one finds more targets.

| Question | Documented query meaning | Why the distinction matters |
| --- | --- | --- |
| What eligible surface is first along this swept volume? | `Blockcast`, `Spherecast` and `Shapecast` return the first collision along their cast. The API explicitly says they do not detect parts that initially intersect the shape. | A close target already inside the initial shape is a different case from a shape traveling into the target. Increasing sweep distance does not make those the same question. |
| What is overlapping this part now? | `GetPartsInPart` checks shared occupied space using a geometric collision check. The query part must exist in the same WorldRoot. | Useful to investigate an initial-overlap contract, but not evidence of what happened along an earlier path. This is not a recommendation to create query parts or run the check every frame. |
| Which parts' bounds overlap this box or sphere? | `GetPartBoundsInBox` and `GetPartBoundsInRadius` consider target bounding boxes rather than their full occupied geometry. | Candidate overlap is not automatically an exact hit. Hollow/concave or non-block geometry can make the distinction visible. |
| Which parts are eligible? | Both parameter types include collision-group/filter policy; `RespectCanCollide` can favor CanCollide over CanQuery. | A visible part, a physically collidable part and a query-eligible part are not interchangeable. Compare the actual existing settings on both paths. |

For a shapecast result, documented `Distance` is how far the shape travels before the hit; `Position` is the intersection point causing the hit. **Do not automatically treat the contact point as the cast shape's center.** For a fixed-orientation straight sweep, translating the original shape by normalized direction times travel distance is a different geometric operation from placing its center at the contact point. Zero-length directions and the actual engine/geometry tolerances still need their own checks. No placement code or current-game behavior was tested here.

### The tempting close-range 'fix' that changes the rules

A deliberately fictional example: an item uses a forward swept shape. A target can begin outside it or already overlap it. The distant approach produces a query result, while the initial-overlap case does not. Calling both 'the same attack at a shorter distance' conceals the different starting condition.

The next question is not automatically 'add every overlapping target'. Recover the item's intended existing rule:

- Is a target already inside the initial shape eligible at activation?
- Does a blocker overlapping the launch volume deny the action, constrain its preview, or have another specified effect?
- If an overlap result and a later sweep refer to the same character, what existing per-attempt rule prevents an unintended duplicate consequence?
- If multiple parts belong to one target, does the current consumer resolve target identity rather than applying a consequence once per part?

Those are policy/consumer questions. They do not establish that SOP has this query type, lacks duplicate protection, or should get a larger hitbox. A same-attempt comparison of **initially separate versus initially intersecting**, with existing filters and intended rules recorded, is more informative than changing radius, range and hit rules together.

### Historical tutorial versus current API

The [January 2024 generalized-shapecast announcement](https://devforum.roblox.com/t/introducing-generalized-shapecasts/2804272) described collision margins and a CFrame override as future work. The current fetched API documents `Margin` and optional Shapecast overrides. Treat the old announcement as historical context, not a current capability list.

The current RaycastParams page describes `Margin` as expanding the cast shape, including making a nonzero-margin ray behave as a sphere cast; it also documents `SizeGradient`. OverlapParams' `Tolerance` is a separately documented bounded expansion. **These are geometry changes, not neutral reliability switches.** Do not set them as a workaround before knowing the selected item's actual intended volume, preview and acceptance rule. Documentation availability is not verification that a particular Studio/runtime build exposes or behaves identically with those members.

A [September 2025 forum feature request](https://devforum.roblox.com/t/new-raycastparams-parameter-includeinitialinstances/3966520) proposes `IncludeInitialInstances`. Its requested property is not an API contract or evidence the feature exists. The fetched WorldRoot method descriptions still explicitly exclude initial intersection. Keep proposals, historical release notes and current reference text separate.

`BruteForceAllSlow` is not a fallback for making an item work: both current parameter pages warn against live-experience use because of performance. No performance benchmark or query was executed for this study.

## Physical contact events are not a general overlap test

The [collision guide](https://create.roblox.com/docs/workspace/collisions.md), selected [BasePart properties](https://create.roblox.com/docs/reference/engine/classes/BasePart.md) and [Workspace touch-group property](https://create.roblox.com/docs/reference/engine/classes/Workspace.md), fetched November 9, describe another boundary that a query-only review can miss. This matters **only if the selected current item actually uses contact events**. No such SOP use was established here.

| Source contract | Distinguish in a later review | Do not infer |
| --- | --- | --- |
| `Touched` and `TouchEnded` arise from physical movement, not explicit Position/CFrame changes that create or remove intersection | Physically moving into contact versus placing a part into overlap | A visible intersection must emit a touch event |
| Two anchored parts do not fire Touched on each other | Actual assembly anchoring, not just whether the mesh visibly moved | A part moved by script is therefore unanchored or physics-driven |
| `CanTouch` must permit the event on both touching parts | Event configuration on the actual pair, plus whether the listener still exists | Non-colliding parts cannot touch; `CanCollide` controls a different behavior |
| Setting `CanTouch` false after connection disconnects the event and removes its TouchTransmitter | A later property toggle and the actual connection lifetime | Setting it true again recreates a previously disconnected listener |
| `TouchesUseCollisionGroups` can make a non-colliding group pair ignore touch events too | Current Workspace setting and group pair, not a remembered default | Enabling touch alone overrides every collision-group policy |
| Touched can fire repeatedly from settling or multiple parts in one model | Contact pair versus gameplay target and per-attempt consequence | One callback equals one unique eligible character hit |

These event contracts are separate from the [occupied-volume and sweep questions above](#no-hit-depends-on-what-the-query-asked). `CanTouch`, `CanCollide` and spatial-query eligibility are not interchangeable switches. The BasePart reference says parts with CanTouch/CanCollide disabled can still be hit by ray/overlap queries; the actual query parameters still govern eligibility. Do not change any of these properties merely to make a callback appear.

### A debounce also chooses who can act

The official collision guide's small debounce example sets one attribute on the subscribed part, waits and clears it. Read what that demonstration means before copying it into combat: while that shared gate is set, another target can be suppressed too. A per-part gate, a per-character rule and a per-attempt rule answer different gameplay questions. This is a consequence of the sample's scope, not a claim the sample is defective or SOP uses it.

A fictional comparison: target A causes one physical contact, then target B reaches the same volume before a shared gate clears. If the existing rule intentionally allows only one consequence per activation, suppressing B may be correct. If it permits one consequence for each distinct eligible target, the same gate expresses a different policy. Replacing it with a separate gate per limb could instead repeat the consequence on one character. First recover the current rule and target identity. No cooldown value, multi-target mode or new state manager is selected.

### Missing end events and extra start events need different evidence

A contact ending because of an explicit transform is not the same event contract as a physically simulated separation. Cleanup must also respect the already documented action/equip/character lifetime; a contact end is not a universal 'restore everything' signal. Conversely, repeated start events do not authorize repeated consequences. Neither observation establishes a broken physics engine.

For one later approved current-item comparison, record the movement route, actual pair's properties/groups, connected-listener lifetime, target identity and intended repeat rule. Keep touch emission, query overlap, server acceptance and consequence as separate unknown-or-observed fields. An event firing is not a security or acceptance verdict. No current item, event, property toggle, collision-group change or test session was run for this study.

## Recovery can break the *next* attempt

The earlier chain includes cleanup, but cleanup is not merely cosmetic. It can decide whether the next input is allowed, which character receives a delayed response, and whether an old callback undoes a newer action. This is a **source-grounded review lens**, not a claim about current SOP code.

### Small API details with large diagnostic consequences

Roblox's [Tool API](https://create.roblox.com/docs/reference/engine/classes/Tool.md), fetched November 8, specifies these boundaries:

| Source fact | Review consequence | What not to assume |
| --- | --- | --- |
| `Enabled = false` prevents `Activated` and `Deactivated` events, as well as activation/deactivation methods. | If an existing design disables a Tool during an action, check whether its cleanup depends only on `Deactivated`. | A release callback is not a universal cleanup path. This does not prove such a pattern exists in SOP. |
| `Activate()` and `Deactivate()` require the Tool to be equipped. | Trace an interruption while unequipped separately from an ordinary release. | Calling `Deactivate()` is not a general replacement for explicit interruption handling. |
| `ManualActivationOnly = true` requires explicit `Activate()` and suppresses `BindActivate`. | Distinguish intentionally manual activation from a stuck disable flag or missing input. | It is not equivalent to `Enabled = false`; scripted activation remains a separate path. |
| `Equipped` and `Unequipped` do not fire when `RequiresHandle` is true and no handle is present. | Inspect the actual existing Tool configuration if the selected item uses one. | Do not infer every SOP ability is a Tool, or that missing equip/unequip callbacks establish a hit failure. |

The API's invisibility teaching sample connects **both** `Deactivated` and `Unequipped` to the restoration function. That is a concrete example of separating release from interruption. It is not a complete lifetime manager: its presentation writes and fixed transparency restoration are not a recipe for concurrent SOP effects.

There is also a source discrepancy worth noticing: the Superjump example's prose says Enabled is set true for the jump and false afterward, while the displayed code sets it **false during the wait and true afterward**. The property contract and displayed sample code agree with each other, not that prose sentence. Do not copy a sentence or sample without reading its state transitions. No sample was executed here.

Roblox's [scheduler guide](https://create.roblox.com/docs/en-us/scripting/scheduler.md) says `task.delay()` resumes after the duration has elapsed on a Heartbeat step and actual delay can vary. A delayed function reaching its scheduled time is not evidence that its old equip, character, action or target is still current.

### A deliberately fictional overlap trace

No item, timing or state below comes from SOP. Times are arbitrary relative markers, not proposed cooldown values.

| Time | Imagined event | Question before the write counts |
| --- | --- | --- |
| `0.0` | Attempt A starts on equip lifetime E1 and schedules a later restoration. | What object/state does A own, and what lifetime makes it valid? |
| `0.2` | E1 ends. The player unequips or the character is replaced. | Which action/effect ends now? Which rule, such as cooldown, intentionally persists? These are separate policy choices. |
| `0.4` | Attempt B begins in E2 under the existing rules. | Is B on the same Tool, a new instance, the same character, or a replacement? Names alone cannot establish identity. |
| `1.0` | A's delayed function resumes. | Does it still own the state it wants to clear, restore, unlock or display? If not, an old write could undo B. |
| Later | A's acceptance/result arrives after E1 ended. | Does the existing contract reject, finish or reconcile that result? A late cosmetic must not silently become a new authoritative action. |

The useful invariant to inspect is **a completion may finish only the state it still owns**. Attempt identity, equip lifetime, character lifetime and effect lifetime can differ. A single boolean named `busy` cannot explain those distinctions by itself, but that does not mean it must be replaced before current consumers are read. Existing code may already enforce the invariant another way.

### Three lifetimes, not one reset button

1. **Presentation:** an aim preview or held pose may need to end immediately on interruption.
2. **Eligibility:** the existing cooldown or use rule may need to remain in force. Clearing it on every unequip could permit a swap exploit; retaining it accidentally could create a stuck item. The current intended policy decides, not this document.
3. **Accepted consequence:** a projectile or already-accepted effect may intentionally outlive the equip that created it, or may be canceled by design. Do not cancel all accepted work merely because a preview ends.

Likewise, restoring an old movement value can erase a newer effect that now owns movement. Look for the current composition/ownership rule before recommending a cached-value restore, universal reset or new state framework.

### The narrow later comparison

For a separately approved investigation of one selected item, record one ordinary attempt, then one interruption at the first relevant boundary. Observe existing input/eligibility, release or interruption, delayed completion and the next legitimate attempt together. Include a same-name replacement instance or respawn only if the simpler case points there. Record:

- Which lifecycle event actually occurred and which current object/action it refers to.
- Which presentation ended, which eligibility rule persisted, and which accepted consequence remained valid.
- Whether a late callback/result wrote to state owned by a newer action.
- Whether the next legitimate attempt is accepted, denied for the intended reason, or remains unresolved.

First inspect existing code/errors/manual timing evidence. This is not approval to add identifiers to network payloads, install logging, cancel tasks, rewrite cooldowns, change tool settings or run a session tonight. A proposed fix must preserve both **no stale write into a newer lifetime** and **no bypass of the existing use rule**. The desired result is a correct next attempt, not merely a cleared boolean.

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
