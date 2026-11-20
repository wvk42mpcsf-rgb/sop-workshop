# FOR TAB: knockback is an accepted consequence, not one force number

> Overnight research, November 8-9, 2026. The owner reports bad knockback feel. No current SOP knockback code, physics owner, rig or hit was inspected or tested. This is an engine/source study and a later-review plan, not a balance change, fix or recommendation to replace movement. [Workbench](OVERNIGHT_FOR_TAB.md) · [Reliability clinic](ITEM_RELIABILITY_CLINIC.md).

## Separate the problem before choosing the API

A complaint that knockback "doesn't work" could mean an unaccepted hit, a missing physical response, an unexpected direction, a response overwritten by another state, late replication, poor victim feedback, excessive helplessness or simply an uninteresting decision. Those require different evidence.

For an accepted hit, record the **intended consequence under existing rules**, the actual target assembly, the physical operation, who simulates it, its lifetime and the visible response. Don't increase force until that chain is understood. No numbers below prescribe SOP strength, height, duration or recovery.

## One instantaneous impulse is different from maintained velocity

The official [assemblies guide](https://create.roblox.com/docs/physics/assemblies) treats a connected assembly as one rigid body. Its properties include mass, center of mass and assembly velocity. An impulse applied to a part affects its assembly, not just the visible piece that was hit.

The [BasePart API source, pinned here](https://github.com/Roblox/creator-docs/blob/ccc2b01d9bf8b85dee2905d1aaff3444fcbd01c5/content/en-us/reference/engine/classes/BasePart.yaml), describes:

- `ApplyImpulse`: an instantaneous impulse at the assembly center of mass, producing linear motion; its resulting velocity depends on assembly mass.
- `ApplyImpulseAtPosition`: an impulse at a world-space position, which can add rotation when applied away from the center of mass.
- `AssemblyLinearVelocity`: current assembly velocity; the docs caution that setting it directly can produce unrealistic motion.
- `AssemblyMass`: assembly-wide mass. Massless non-root parts don't contribute; an anchored part makes the assembly's mass effectively infinite.

The [LinearVelocity guide](https://create.roblox.com/docs/physics/constraints/linear-velocity) instead describes a constraint applying force to maintain a desired velocity. [Mover constraints](https://create.roblox.com/docs/physics/mover-constraints) identify it as a modern alternative covering most deprecated BodyVelocity uses.

**Interpretation:** choosing between an impulse, direct velocity assignment and a temporary velocity constraint changes semantics. An impulse is not a promise to keep the same speed despite collisions or gravity. A maintained constraint is not simply a cleaner spelling of a one-time push. Replacing one with another can alter control, cancellation and environmental interaction, not merely fix reliability.

A useful physics identity is impulse equals mass times change in velocity. It explains why applying the same impulse to different assembly masses need not produce the same velocity change. It does not establish equal travel distance, equal airtime or fairness: gravity, collision, grounding, existing velocity and other forces still matter. This document performs no SOP parameter calculation.

## A real reference correction: summing assembly mass per part

The library already includes [Ic35k's small Knockback_Module.lua](https://github.com/Ic35k/Knockback-Module/blob/8ff73ba5fe991bb876b13a357b4f229071fc5d94/Knockback_Module.lua), MIT, pinned at `8ff73ba5fe991bb876b13a357b4f229071fc5d94`. The whole short file was reread for this phase. It is not a production system or a current SOP implementation.

Its `CalculateMass` loops over every BasePart descendant of a Model and adds each one's **AssemblyMass**. Its `Construct` applies the resulting scalar to an impulse on the target's PrimaryPart. That is not automatically the mass of the affected assembly.

If several descendants belong to the same rigid assembly, each reports that assembly's mass, so this loop counts the same assembly repeatedly. If the Model contains disconnected assemblies, their masses are also combined even though the impulse is applied to the PrimaryPart's assembly. The error depends on the actual assembly structure, not merely the number of visible parts. No particular rig outcome was tested.

This is a concrete reason not to treat the earlier "tiny readable knockback example" description as adoption approval. No upstream file was changed. A later implementation should first identify the assembly it actually intends to affect and inspect its existing mass policy, not copy the helper or mechanically replace every mass calculation in SOP.

### Other limits in this exact source

- Direction is the attacker's PrimaryPart LookVector, not necessarily a horizontal attacker-to-victim vector, aim vector or surface normal. Which is appropriate is an item-design contract, not an API fact.
- The parameters named Range and Height multiply impulse components. The module does not enforce a hit distance or guarantee travel distance/height.
- It directly uses both PrimaryParts, without a valid-current-character/assembly eligibility contract.
- It calls `SetNetworkOwner(nil)` and does not restore automatic or previous ownership in the file. Any recovery outside the module is unreviewed.
- It has no accepted-hit validation, rate/use policy, interruption handling or current state compatibility policy.

These findings concern this reference source only. They do not establish that SOP uses it or has any of these defects. A full archive or matching hash would not change that distinction.

## Physics ownership: neither blanket answer is safe

The official [network ownership guide](https://create.roblox.com/docs/physics/network-ownership) explains that clients can have more responsive simulation of owned objects, while server ownership can be important for gameplay-critical objects. It specifically cautions that `SetNetworkOwner(nil)` should be used conservatively because client interactions may become jittery. Anchored parts cannot be reassigned this way.

The pinned BasePart API describes call-context behavior: server-owned parts require server-side impulse calls; parts under **automatic client ownership** permit calls from either client or server; a client call on a server-owned part has no effect. The exact automatic-ownership qualification matters. Do not generalize this to every manual ownership arrangement.

A [June 2024 community thread](https://devforum.roblox.com/t/applyimpulse-doesnt-work-on-basepart-network-owned-by-a-player/3024130) contains conflicting observations and advice about server calls on player-owned parts. It is a useful reminder to reproduce the actual owner/call context; it is not authority to replace current engine documentation with "always send the force to the victim" or "always move every character to the server." No claim in that thread was reproduced here.

Server validation of an accepted hit and simulation ownership are different questions. A valid server decision does not itself make every client-physics result trustworthy. Conversely, changing ownership does not create correct hit eligibility, good direction, fair recovery or attractive feedback. The [security ownership guide](https://create.roblox.com/docs/scripting/security/network-ownership) discusses that broader risk; its description of new server-authority capabilities is time-sensitive and is not verified as enabled, supported or appropriate for SOP. No architecture migration is proposed.

## Ownership changes have a lifetime too

If a later separately approved design uses temporary ownership changes, Tab should explicitly answer:

- Is the assembly eligible to change ownership? The API's `CanSetNetworkOwnership` reports eligibility and a reason if not.
- What exact target character/assembly lifetime does this action belong to?
- What is supposed to restore ownership, and should it restore a previous explicit owner or resume engine automatic handling through `SetNetworkOwnershipAuto`? These are not the same policy.
- What happens on a second hit before the first recovery finishes? Could an old delayed callback restore state during a newer effect?
- What happens when the target dies, respawns, is replaced, becomes anchored, or is removed before recovery?
- Could cleanup accidentally act on a new character instead of the original one?

This is a review contract, not proposed ownership code. Do not add delayed tasks or permanently take ownership because a short module did so. Do not alter protected freeze, round, pillar or avatar behavior.

## Direction, existing motion and control need separate judgments

For a later approved observation, distinguish a push relative to attacker facing, attacker-to-target position, item aim or contact normal. Each can be coherent for a different item; a mismatch between preview/animation and actual push direction can feel arbitrary even when the API succeeds.

Record existing target velocity and any movement controller, constraint or recovery transition that may write afterward. Do not assume an observed small displacement proves the impulse was too weak. A wall, ground interaction, anchored connection or subsequent state can produce a different result.

Likewise, a large launch can be reliable and still unpleasant if the victim has no readable warning or understandable recovery. The [competitive-choice lesson](LESSON_COMPETITIVE_CHOICES.md) supplies a decision/counterplay lens, not permission to add stun, invulnerability, stronger launches or a new defense system.

## A controlled later-review ladder

All cases below are plans, not executed tests or permission to run them:

1. Prove the same attempt's hit was accepted, then identify the target assembly and owner.
2. Compare intended direction to the actual operation, without changing values.
3. Compare one ordinary target state with another: grounded/airborne, moving/still, ordinary/recovery, one change at a time.
4. Compare bot and consenting player targets with owner/call context recorded. Do not label AI results as networking proof.
5. Inspect repeated accepted hits and interrupted cleanup on the same original character lifetime.
6. Only after the simpler case is understood, evaluate representative device/network conditions and the owner's desired feel.

Keep gameplay truth separate from camera shake, a hit pop and particles. Good effects can explain an accepted consequence; they cannot supply one that never occurred. No real player data, new assets or modified protected systems are required for the paper review.

## Tab's decision output

Return one causal chain with evidence: **accepted hit → existing consequence specification → target assembly/mass/owner → physical operation → competing motion/state → observed victim result → recovery**. Mark unknown steps as unknown. Name a smallest proposal and what evidence would make it wrong. Include a no-change option when the current operation is correct and the actual problem is elsewhere.

Do not return a larger universal knockback constant, an imported helper or an untested ownership rewrite as the answer to "bad feel."

## Scope and rights

Read November 8, 2026: full pinned Knockback_Module.lua/README/license; official assemblies, network ownership, mover constraints and LinearVelocity pages; selected pinned BasePart mass/velocity/impulse/ownership methods; one historical community thread. Source headers/license preserved in the existing reference archive; this new document is original analysis and links only. No upstream execution, current-code audit, rig/physics test, exploit test or performance measurement. Findings about reference code are not current SOP bug reports.
