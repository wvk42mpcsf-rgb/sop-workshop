# FOR TAB: truthful world-space aiming previews

> Overnight research, 2026-11-08 to 2026-11-09. The owner dislikes current aiming/crosshair feel and has already requested world-space preview language. No current UI, camera, aim code or gameplay was observed here, so no particular failure cause or implementation is selected. Read-only geometry/input review and later-review worksheet. No GUI, camera, item, hitbox or server changes made. [Item reliability clinic](ITEM_RELIABILITY_CLINIC.md).

## Confirmed visual direction comes first

The owner rejected per-item center-screen crosshair shapes on November 5 and asked for BedWars/Brawl Stars-style world-space previews instead. He specifically asked for a continuous straight 3D Longbow aim line, not dots or a flat 2D shape, that follows free aim up/down/left/right and accounts for projectile drop where appropriate. Throw arcs/landing circles and area lanes/cones are the desired reference language. Existing world-space indicators were reported historically; their current coverage/quality is not verified here.

This newer complaint about the "crosshair system" does not revoke that direction. Do not interpret this review as a request for prettier center-screen reticles, aim assist or forced camera-center aim. Those would change the requested approach. Reticle/GUI terms below describe coordinate contracts that may still exist in current code, not the recommended visual centerpiece.

For a world-space preview, the important contract is between the displayed path/area, actual attack origin and trajectory, obstruction, and accepted gameplay result. A continuous line should not imply a straight flight when the actual item drops. A landing circle should not promise a reachable landing the attack cannot produce. Do not invent trajectory values from the reference screenshots.

## Five points that must not be silently treated as one

1. **Intent coordinate:** where this device tells the game the player aims.
2. **Displayed preview:** the world-space line/arc/landing or area shape, plus any existing screen indicator and its GUI inset/anchor/scale context.
3. **Camera query:** the ray or projection used to choose a world point.
4. **Attack origin and path:** where the item actually launches or reaches from, and what can block it.
5. **Accepted result:** the target and outcome allowed by the current server rules.

A prettier line, arc or landing marker fixes none of the disagreements automatically. A mathematically aligned legacy screen indicator also does not prove the input feels good or the world-space preview agrees with the action.

## Coordinate systems: preserve the contract from source to projection

The current [Camera API](https://create.roblox.com/docs/reference/engine/classes/Camera.md) says:

- `ViewportPointToRay` takes **device-safe viewport** coordinates. It accounts for device-safe insets, but not the core-UI-safe inset.
- GUI `AbsolutePosition` uses a different core-UI-safe coordinate system. The API directs callers using core-UI coordinates to `ScreenPointToRay` instead.
- `ScreenPointToRay` accounts for the GUI inset.
- The ray is a **unit ray**, so its direction needs the intended distance when used for a longer query.
- These methods require the current workspace camera; an unrelated camera may have an inappropriate viewport size.
- `WorldToViewportPoint` and `WorldToScreenPoint` differ in inset treatment too. A projected marker must use the matching GUI convention.

The [UserInputService API](https://create.roblox.com/docs/reference/engine/classes/UserInputService.md) says `GetMouseLocation` returns a top-left-relative screen position without accounting for `ScreenInsets`, and that its value is undetermined offscreen or on a device without a mouse. It is not a universal touch/controller aim source.

[ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui.md) documents `ScreenInsets` and the relationship with `IgnoreGuiInset`. Device cutouts and Roblox's top-bar safe area are not necessarily the same offset. Do not assume an arbitrary constant top offset works on every device.

### Practical review, not a universal conversion patch

For the current implementation, write down the source of each coordinate and the destination API's coordinate system. Where current code uses a screen indicator, include that indicator's actual center, not only its top-left anchor. For the desired world-space preview, compare the displayed origin/path/area in world coordinates with the actual action. Inspect whether any required screen-to-world conversion occurs exactly once, in the correct direction, with the current camera and GUI insets.

Do not blindly subtract an inset from every point, switch every call to another projection method, or use the viewport center because it is simpler. That can fix one device while misaligning another or silently change the owner's aiming style. Verify the actual coordinate contract first.

The official [laser tutorial](https://create.roblox.com/docs/tutorials/use-case-tutorials/scripting/intermediate-scripting/hit-detection-with-lasers) demonstrates `GetMouseLocation` with `ViewportPointToRay`. Its lesson is useful, but this is not permission to assume any GUI coordinate is interchangeable with that sample. API details, chosen input source and UI context govern a real implementation.

## Camera visibility is not muzzle clearance

The [same laser tutorial](https://create.roblox.com/docs/tutorials/use-case-tutorials/scripting/intermediate-scripting/hit-detection-with-lasers) demonstrates two operations: obtain a world target from a camera ray, then cast from the tool toward that target. That is a useful conceptual distinction even when SOP uses a different attack family.

Imagine a camera over a character's shoulder. The camera sees a target around a corner, but the item is still behind the wall. The first ray may reach the target while the second hits cover. Neither mathematical result is necessarily wrong. Letting the projectile originate at the camera would create a different gameplay rule, not merely improve crosshair alignment.

### Review these cases separately

- **Far, unobstructed target:** does the attack aim toward the intended world point?
- **Very close target:** does parallax produce a large visible difference between camera and attack-origin routes?
- **Camera clears cover, muzzle blocked:** what does the indicator promise, and what route does the actual attack follow?
- **Muzzle clips through a wall:** does any current origin-validation policy prevent attacks starting beyond cover?
- **Empty sky/no camera hit:** is there a finite fallback point at an existing range, or does direction/target generation become invalid?
- **Target at or behind the attack origin:** can a zero-length or inappropriate backward direction arise? This is a geometry check, not a suggestion to extend range.

No current SOP reproduction or solution is claimed. Do not make attacks ignore cover, widen hit volumes or change item reach to hide an aiming mismatch.

## Query filters are part of aim truthfulness

[Roblox raycasting](https://create.roblox.com/docs/workspace/raycasting) supports query filters/collision groups and distinguishes eligible results from visual appearance. It also warns that client streaming can leave distant geometry absent, and visual imposters are not raycast targets. The [hit-detection curriculum](https://create.roblox.com/docs/tutorials/curriculums/gameplay-scripting/detect-hits) notes that `Raycast` does not respect `CanCollide` by default.

For a later review, compare camera-target, attack-path and server-validation queries. They need not have identical filters, because they answer different questions, but differences need a reason. For example, a decorative local effect should not accidentally become the aim target; a visual indicator should not imply that a gameplay-critical obstacle is absent simply because one query excluded it.

A miss can come from the wrong length, wrong origin, wrong target eligibility, stale target point or different world information. Do not diagnose it as "crosshair too small" before separating those cases.

## Input device is a contract, not a layout breakpoint

**Mouse:** identify whether the game uses free cursor, locked center, camera-relative aim or another approved mode. The indicator and sample point must agree with that mode. Do not replace it with auto-aim or forced center aim without a separate decision.

**Touch:** distinguish aiming gestures from movement and fire UI. Establish which coordinate represents aim when the fire button is pressed and what happens when no aim gesture is active. A finger covering the target and an input consumed by UI are different problems. Do not infer mouse location on a device with no mouse.

**Controller:** establish the current intended aim convention and dead-zone/rotation ownership. A thumbstick controlling the camera does not inherently define a separate cursor position. No new controller aiming behavior is selected here.

These are questions for Tab's current design and code. They are not instructions to add three new systems, remap controls or change locked HUDs.

## The world preview must match the actual attack contract

For a later authorized review, compare the rendered preview against the same existing item parameters and time convention used by the actual action: launch origin, direction, initial travel, drop where present, duration/range, collision and terminal surface. This is a comparison to recover, not a new trajectory model or balance recommendation. A curved preview sampled with one set of parameters and a projectile launched with another can be attractive but misleading.

For area or placeable actions, separate geometric display from eligibility: the lane/cone/landing shape may show intended reach while placement, clearance, support, target state or server acceptance still reject the action. Preserve current rules and communicate their result rather than turning preview color into authority. A ground-flat preview is not a substitute for the owner's requested freely aimed 3D Longbow line.

## Existing indicators can tell different truths

If an existing center reticle remains in the current code, it might mean camera orientation, projected target selection, estimated attack impact or confirmed hit. Those are different meanings. Do not use one symbol/color as all of them without an explicit rule.

A predicted target marker should not impersonate confirmed success. An accepted-hit marker should not fire just because the client played a launch animation. A blocked-origin indicator is a possible design option only if a current observed problem and existing visual language support it, not a feature requirement.

The [blaster flow](https://create.roblox.com/docs/en-us/tutorials/curriculums/gameplay-scripting/implement-blasters.md) distinguishes local visuals, server checks and replicated visuals. It is an example of separating stages, not a requirement to delay every local response until a server round trip. Preserve responsiveness without claiming an unaccepted hit occurred.

## Server validation and temporal disagreement

The official [security guide](https://create.roblox.com/docs/en-us/scripting/security/client-server-boundary.md) covers checking origin/hit plausibility, action state and obstruction while allowing for latency. Its static-obstruction advice is about avoiding latency-based false rejection in that example. SOP has a supplied collapsing-space premise, so a current moving-obstacle policy cannot be inferred from that static example. This study does not propose rewind, lag compensation or changed obstruction rules.

Record which time the intent, target position and authoritative query refer to. Client camera alignment can be correct and a server decision can still disagree because the world moved, a target left, an action became ineligible or the request was invalid. Which disagreements are expected and how they are communicated are current-design questions, not proof either side is broken.

### Three different operations often called 'latency compensation'

A spatially correct line can still describe a different moment from the accepted query. The [current Roblox server-authority guide](https://create.roblox.com/docs/en-us/projects/server-authority.md), fetched November 9, describes prediction, correction and resimulation for **that configured authority model**. The historical [Source networking explanation, archived September 2020](https://web.archive.org/web/20200910022723/developer.valvesoftware.com/wiki/Source_Multiplayer_Networking), separates local prediction, remote interpolation and server hit validation against history. These are not three names for the same operation:

| Operation | What it tries to make usable | What it cannot establish by itself |
| --- | --- | --- |
| Local prediction | Respond to the local player's input before its authoritative outcome returns | That another player's future action, accepted hit or final consequence is already known |
| Remote interpolation | Render other entities smoothly between received states; the Source explanation deliberately renders a historical view | That the rendered target is at the server's present position, or that a ping measurement alone identifies the rendered moment |
| Historical hit validation | Judge an action against a selected past state under a server policy | That the victim's present view agrees, that changing cover was evaluated at the same time, or that a traveling projectile has the same policy |

The historical Source example accounts for both packet latency **and** view interpolation. Its particular equation, history duration and defaults are not Roblox constants or recommendations. The Roblox guide uses rollback/resimulation to correct predicted simulation; this is not evidence that every existing Roblox item automatically rewinds target hitboxes. No current SOP authority mode, history store, interpolation behavior or clock relationship was inspected.

### A fictional two-view disagreement, not a lag diagnosis

Use event order first. No values below are measured delays or proposed windows:

1. The attacker sees a target exposed and acts using a truthful local world line.
2. Before the request is judged, the target reaches cover in the victim's view.
3. A server decision using present state can differ from a decision using the attacker's represented past state.
4. A later confirmation arrives. The attacker may call a rejection a missing hit; the victim may call a historical acceptance a hit after safety.

The Source explanation explicitly describes the latter cover paradox. It is a fairness tradeoff, not a proof that every historical acceptance is preferable. [Yahn Bernier's Valve protocol paper](https://www.gamedevs.org/uploads/latency-compensation-in-client-server-protocols.pdf), read as a historical primary explanation hosted by a third party, also distinguishes instant-hit weapons from autonomous projectiles. Its projectile footnote says that Half-Life avoided compensating those projectile objects. That is an explanation of their choice, not a universal solution or current engine inventory.

For a drop-aware Longbow preview, **predicted flight geometry**, **the target's represented state**, **the server's acceptance time** and **the eventual consequence** therefore remain separate questions. Matching a cubic to a motion equation does not settle fairness, hit validation or network time. Do not turn a traveling attack into an instant hit merely to make its preview always come true.

### Changing cover adds a policy question, not a tolerance number

The Roblox [security guide](https://create.roblox.com/docs/en-us/scripting/security/client-server-boundary.md) explicitly limits its example obstruction check to static geometry to avoid latency-based rejection. The [hit tutorial](https://create.roblox.com/docs/en-us/tutorials/curriculums/gameplay-scripting/detect-hits.md) likewise presents one laser-tag validation flow, not an all-item temporal contract. Neither settles when SOP's gameplay-critical changing space should count as cover or support.

If a later approved review encounters this disagreement, recover the existing rule for the target, attack origin and relevant blocker **together**. Testing a historical target against a present blocker mixes moments unless that mixture is the deliberate rule. What happens when cover moves, support disappears or a target is replaced must be stated, not repaired by ignoring the obstacle, enlarging a volume or trusting a client timestamp. This study does not select a past-state policy or touch pillar/round rules.

A [September 2024 Roblox help discussion](https://devforum.roblox.com/t/how-do-i-fix-latency-with-my-gun-system/3159842) is a useful counterweight to confident recipes: a respondent flags uncertainty about interpolation and explicitly corrects part of their earlier timing assumption. Treat the thread as a record of confusion and self-correction, not verified networking guidance. A constant 'velocity times assumed delay' cannot by itself recover a target's actual historical path through a turn, stop or interruption.

### The smallest useful output before any networking change

For one later approved observed attempt, add these questions to the existing truth sheet rather than installing another framework:

- Which local preview/input state was sampled, and what moment does it represent? Mark unknowns rather than subtracting unrelated device clocks.
- Which state/time did the existing authoritative decision use for origin, target, blocker and eligibility? If historical, where is that policy actually defined?
- Which cue was only predicted, which result was accepted, and what did the victim see before and after it?
- Is this a geometry mismatch, expected temporal disagreement, undocumented policy or still unresolved? What observation separates those explanations?

Return one supported distinction, not a recommendation to 'add lag compensation'. No timestamp payload, rewind buffer, remote, logging, authority-mode switch, Tool migration or current-session test is authorized by this reading. The current server-authority guide itself requires several engine settings and documents incomplete Tool support plus prediction-aware effect handling; it is not a drop-in item fix. Runtime availability and migration compatibility remain unverified.

## A review worksheet Tab can fill without inventing evidence

For each selected attempt, record:

- Build and existing item; input device; camera mode; GUI inset policy.
- Intended coordinate source and units/space.
- Displayed world-space preview origin/path/area and the information it promises. Only if an existing screen indicator participates: its center and coordinate conversion.
- Camera origin/direction/length and selected target or finite no-hit fallback.
- Attack origin/path/query and its separate filters.
- Server's accepted/rejected outcome, with reason if available.
- Actual consequence and displayed response.
- Difference classification: coordinate mismatch, parallax/clearance, query eligibility, timing/state, or unknown.

This is a specification for a separately approved review, not installed logging or a tested diagnostic tool. Avoid private player identifiers and persistent data.

## Paper counterexample

In a fictional third-person scene, a reticle remains exactly centered while the camera sees a target past a wall edge. The muzzle ray hits the wall. Moving the reticle downward until this one shot reaches the target is not a general fix: at another distance or camera offset the relationship changes. The useful first decision is what the indicator promises and whether the attack-origin path can satisfy it. Then consider a bounded explanation/presentation adjustment or keep the correct block behavior, rather than bypassing geometry.

This is a paper example, not an SOP screenshot, hit result or prescribed redesign.

## Evidence, limits and next output

Official API/docs sections above fetched November 8, 2026. No source sample code was imported or executed. Confirmed preference is grounded in the owner's November 5 feedback, not a verified implementation. No current aiming-preview art, camera position, touch flow, target query or server rule was inspected. No assertion is made that a particular inset bug, muzzle bug, replication error or visual defect exists in SOP.

Tab's useful output is a short **actual current aiming contract**, one observed mismatch if any, and the smallest proposal consistent with existing input style and protected-system boundaries. If the contract already agrees, investigate timing/feedback or item appeal instead of forcing a crosshair rewrite.


## Optional geometry teach-back

The [original synthetic preview lab](PREVIEW_GEOMETRY_LAB.md) separates the motion equation, time origin, integration rule and rendered segmentation. It derives an exact cubic for constant acceleration only, with deterministic offline checks and Beam API references. Use it to ask better questions about one existing item, not to assume that item is ballistic or copy fixture values into SOP.
