# FOR TAB: displacement can change a decision, not only a position

> Teeworlds combat source study, November 8-9, 2026. A real-time 2D arena game offers a closer combat comparison than the earlier turn-based lessons, but it is not a Roblox movement recipe. No game, source build or tests were run. No current SOP code was inspected or changed. [Workbench](OVERNIGHT_FOR_TAB.md) · [Knockback](KNOCKBACK_CONTRACT.md) · [Competitive choices](LESSON_COMPETITIVE_CHOICES.md).

## The useful question

The owner's report connects seeking a player, using an item and knocking someone off, but also describes dull items and easy AIs. Reliable displacement is one requirement. A second is whether the action changes the next decision in a readable, interesting way. Stronger force, more particles or stronger bots cannot answer that automatically.

Teeworlds is useful here because the inspected source connects aim-relative contact, position-relative push, damage, timing and feedback without treating them as a single event. Study those relationships, not its hook, double jump, team rules or weapon roster. None of those is proposed for SOP.

## Source and context

[Teeworlds' official site](https://www.teeworlds.com/) describes a retro multiplayer shooter with several arena modes. The selected repository revision is `5d682733e482950f686663c129adc4b751c8d790`, dated July 12, 2025 in returned commit metadata. It is the revision returned by the public master endpoint during this November 8 read, not a claim about the newest release or a running server.

The central source pages are pinned [character.cpp](https://github.com/teeworlds/teeworlds/blob/5d682733e482950f686663c129adc4b751c8d790/src/game/server/entities/character.cpp), [gamecontext.cpp](https://github.com/teeworlds/teeworlds/blob/5d682733e482950f686663c129adc4b751c8d790/src/game/server/gamecontext.cpp) and [projectile.cpp](https://github.com/teeworlds/teeworlds/blob/5d682733e482950f686663c129adc4b751c8d790/src/game/server/entities/projectile.cpp). Coverage is listed below. No force, range, delay, damage or projectile constant is a suggested SOP value.

## 1. Where a swing can connect is not necessarily where it pushes

In `CCharacter::FireWeapon`, normalized aim affects a forward-offset `ProjStartPos`. The hammer branch searches a bounded region around that point, skips the attacker and skips candidates blocked by a collision line from that point to the target.

The push then uses a different vector: target position minus attacker position, normalized with an upward bias. A coincident-position case has an explicit fallback. Thus **aim affects the contact region**, while **relative position affects the consequence direction**. Those can be related without being identical.

This is a concrete contrast with the tiny Roblox reference module's attacker-LookVector push. Neither source establishes the right contract for every item. A slap, blast and aimed projectile may need different relationships between aim, source and target. Copying a formula before deciding the intended relationship can create motion that works technically but feels arbitrary.

**Decision created:** approach angle can matter after a hit, rather than merely satisfying a distance check. If current SOP already has a positional consequence, explain and preserve it before adding another mechanic.

**Cost:** if the animation/preview implies a different push direction, geometry-dependent movement can be hard to predict. Don't add automatic facing or aim assistance to conceal that disagreement.

## 2. Contact, displacement and health change are separate outcomes

The hammer branch creates a hammer-contact effect, calls `TakeDamage` and increments its local Hits count. It does not inspect `TakeDamage`'s returned boolean before counting that contact.

Inside `TakeDamage`, the core velocity is changed **before** friendly-fire policy may return early. Health/armor handling and damage feedback occur later. The function can also return false after death. Therefore this boolean is not a clean universal "nothing happened / successful hit" signal.

This is source ordering, not a claim that the order is a bug or that all modes permit the same policy. Controller policy, full movement application and the complete client renderer remain outside this selected trace.

### Why this matters for item feel

A single success label can hide important distinctions:

- The swing occurred.
- The contact region found an eligible geometry candidate.
- A physical consequence was applied.
- Health/armor changed, if that rule exists.
- An elimination occurred.

Different feedback may be appropriate for each. A contact spark should not silently promise an elimination. An input response should not pretend to be accepted damage. A death-path return value should not be read as a failed attack merely because it is false.

**Hypothetical SOP transfer:** describe current item outcomes in gameplay words before deciding how to observe or present them. This does not propose a new event bus, remote schema, analytics system, health model, team mode or API rewrite.

### Follow the feedback far enough to know what it means

The selected client [`ProcessEvents`](https://github.com/teeworlds/teeworlds/blob/5d682733e482950f686663c129adc4b751c8d790/src/game/client/gameclient.cpp) handler dispatches different received event types. [`CEffects::HammerHit` and `DamageIndicator`](https://github.com/teeworlds/teeworlds/blob/5d682733e482950f686663c129adc4b751c8d790/src/game/client/components/effects.cpp) then produce different presentation requests. This source trace distinguishes the signals without claiming how a running game sounds or looks:

| Signal | Observed source meaning | What it cannot prove alone |
| --- | --- | --- |
| Hammer swing sound | Requested in the hammer firing branch before its target search | Contact, displacement, health loss or elimination |
| Hammer-contact particle and sound | Client consumer of the hammer-hit event requested for a candidate that passed self/obstruction filters | Health change, elimination or the victim's eventual movement |
| Damage indicators | Client consumer uses recorded health plus armor change; zero amount returns without an indicator | That no physical consequence occurred when no indicator is seen |
| Attacker hit sound | Requested later in the health-handling path for an eligible non-self source, with an attacker/spectator audience mask | A universal global confirmation or guaranteed elimination |

There is another separation: the server [`eventhandler.cpp`](https://github.com/teeworlds/teeworlds/blob/5d682733e482950f686663c129adc4b751c8d790/src/game/server/eventhandler.cpp) can refuse event creation when its count/data capacity is reached. Its snapshot path filters by audience mask and distance, and only copies when snapshot allocation succeeds. The sampled client event handler also has a suppression gate. These are concrete presentation-path conditions, not observed dropped effects, a networking reliability audit or evidence about SOP.

**Interpretation:** a missing cosmetic cue is not sufficient proof that the gameplay consequence failed. Conversely, a swing/contact cue is not sufficient proof that every desired consequence succeeded. Investigate the semantic boundary instead of adding a second duplicate flash. The [truth sheet](ONE_ITEM_TRUTH_SHEET.md) keeps these observations together.

## 3. A hit can change the attacker's timing too

The hammer branch sets a reload timer when its local Hits count is nonzero. The shared tail supplies the weapon's ordinary fire delay only when no timer has already been set. `HandleWeapons` decreases an active timer and returns before trying another fire operation; `FireWeapon` also guards against an active timer.

The exact default hammer configuration was not traced into an effective runtime value here. The useful source fact is the **conditional hit-timing branch**, not an invented numerical comparison between hit and miss. A historical [2014 newbie thread](https://www.teeworlds.com/forum/viewtopic.php?id=10766) also discusses a longer delay on a hammer hit, but that is a dated player explanation, not current runtime verification.

**Decision lens:** an action can change the attacker's next available opportunity as well as moving the victim. The consequence of committing matters, even when the opponent is not a difficult bot.

**Cost/counterexample:** a hit-dependent pause can feel like punishment for success if the reason and recovery are unclear. It can also make miss-spamming attractive under some rules. The presence of this branch does not prove balanced counterplay. Don't add a pause, stun, cooldown or cancel window to SOP on this basis.

## 4. Independent parameters can still have a coupled execution gate

`CGameContext::CreateExplosion` reads an explosion maximum-force field separately from its maximum-damage argument. Both use a distance falloff factor. However, the call to `TakeDamage` is gated by the integer-converted damage result. In this selected path, separate force and damage parameters do **not** mean force is applied independently of every damage condition.

A [September 2013 commit](https://github.com/teeworlds/teeworlds/commit/c9bdc32fc086be241f4be420566d7a02a49f203f) says explosion force was made independent from damage. Its message is evidence of that historical parameter change, not a stronger guarantee that the current consequence path is fully uncoupled. Read the gate as well as the parameter names.

`CProjectile::Tick` separately evaluates the previous/current segment, terrain collision, character intersection and lifetime. On an ending condition it can create an explosion or apply a direct consequence, then destroys the projectile. `GetPos` selects weapon-specific curvature/speed and calls `CalcPos`; this study did not trace `CalcPos` or the client predictor. No full swept-collision, tunneling or prediction guarantee is claimed.

**Decision lens:** a blast can have spatially varying consequences and a different use near geometry than a direct shot. But "make it an explosion" is not automatically a meaningful new decision, and SOP is not authorized to gain one here.

**Transfer:** distinguish independently named settings from independently governed outcomes. If a later approved proposal intends displacement without damage, prove that the actual call/eligibility path supports it rather than setting a damage number to zero and hoping.

## 5. Simple rules can still be hard to learn

The [October 2015 MMOs review](https://mmos.com/review/teeworlds) describes initial confusion under crossfire, then enjoyment as movement and controls became familiar. The [April 2014 Blowing up Bits review](https://blowingupbits.com/2014/04/teeworlds-retro-multiplayer-shooter/) instead emphasizes room to move, learn and escape before committing. Both are individual historical accounts, not population evidence or current feature inventories. The latter's license shorthand is not used here; the repository license owns that question.

A [2009 weapon/movement discussion](https://www.teeworlds.com/forum/viewtopic.php?id=3779) is useful because participants explain situations rather than a single universally best weapon. They discuss distance, pursuit, routes, self-risk and when to switch, while disagreeing about camera settings and preference. Those are dated, mode-specific player judgments. Their team/flag examples do not authorize teams or flag play in last-one-standing SOP.

**Interpretation:** a compact input set can support many decisions, but it can also leave novices unable to explain what happened. A wider skill gap is not itself an improvement. The owner reporting easy AIs and the source reviewer reporting confusion can both be real experiences without requiring one universal difficulty solution.

## An original core-loop comparison for Tab

Use **one current, existing SOP action**, not a new weapon. Fill facts from current permitted evidence when a later review is approved. Compare these decision situations on paper first:

| Situation | Meaningful question | What must not be silently assumed |
| --- | --- | --- |
| Approach | Does a different legal approach position change the action's existing consequence or exposure? | That all angles are reachable or equally safe |
| Commit | Is acting now preferable to waiting, and what current opportunity is given up? | A new wind-up, cooldown or collapse schedule |
| Resolve | Does the actual result match the preview, direction and existing rule? | That a visible hit means every consequence occurred |
| Recover | What can attacker and victim do next, and can they recognize it? | A new stun, immunity, counterattack or movement ability |
| Repeat | Does the next situation ask a different decision, or merely repeat an easy hit? | That harder AI or more items automatically creates depth |

### A design signature, not a balance sheet

Ask Tab to complete this short statement for the selected item:

> "This item makes **[current decision]** interesting because **[existing spatial/timing consequence]**. The opponent can respond through **[actual current opportunity]**. The preview explains **[supported world-space information]**. After the action, **[current readable next choice]** changes."

If the blanks cannot be filled, identify whether the gap is evidence, readability or design. Don't invent a reply that the victim cannot actually take. If the statement reads the same for every item, compare their actual decision differences before adding cosmetic varieties.

**Positive target:** the player can intentionally create a situation, recognize the consequence and choose what to do next. **Failure case:** a reliable launch plus a bright effect still leaves both people doing the same obvious thing until someone falls. Neither case is claimed as current SOP behavior.

## Coverage, rights and limits

Read: repository README identity/scope and root [license](https://github.com/teeworlds/teeworlds/blob/5d682733e482950f686663c129adc4b751c8d790/license.txt); character.cpp `FireWeapon` and `HandleWeapons` around 248-445 and `TakeDamage` around 714-802; gamecontext.cpp `CreateDamage`, `CreateHammerHit` and `CreateExplosion` around 98-153; full short projectile.cpp; selected client gameclient.cpp ProcessEvents around 1058-1100 and effects.cpp DamageIndicator around 52-88 / HammerHit around 279-293; full short server eventhandler.cpp. Other downloaded files, configuration generation, gamecore physics, all controller policies, complete client prediction/rendering and network/security behavior were not fully studied. Downloaded text is not audited or executed code.

The root source notice permits use/modification subject to origin, alteration and notice conditions, while data/datasrc content has separately stated CC-BY-SA 3.0 terms and font/external-library exceptions. This document republishes only original analysis and links, not source or media. Do not apply the source permission to every asset. Reviews/forums and the old commit are contextual evidence, not current player counts, retention, measured success or compatibility proof.

For a later proposal, keep current data, round, pillar, purchase, roll, odds and HUD boundaries untouched. No imported combat system, hook, controller rewrite, stat change, test session or merge is approved by this lesson.
