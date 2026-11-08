# Lesson: the strongest action depends on the position you leave behind

> **FOR TAB:** Battle for Wesnoth rule-interaction study, 2026-11-08. Competitive decision design, not a balance proposal. SOP is last-one-standing on collapsing pillars; every transfer below is paper-only and hypothetical. No current build was accessed and no roll/odds, damage, movement, item, pillar or round rule was changed. [Study path](TEACH_BACK_PATH.md).

## The different question

The earlier lessons explain ownership, readability and learning. This one asks **why a player might reasonably choose one legal action over another**, and how the opponent's reply changes that choice.

Wesnoth is a turn-based hex strategy game. Its timing and information are unlike a real-time survival game. Yet a small set of inspectable rules connects local attack choice, spatial commitment and changing opportunity. The useful design lesson is not "add more content". It is to make current choices have understandable consequences and competing benefits.

This case does not analyze random resolution, tune probabilities or recommend an SOP chance system. It studies decisions a player controls before the outcome: where to stand, which attack category to select, and when to engage or withdraw.

## Creator intent, strategy advice and criticism are different evidence

The [Wesnoth philosophy page](https://wiki.wesnoth.org/WesnothPhilosophy) preserves David's original 2003 account. He describes wanting troop positioning and sword/bow warfare to matter, with spells mostly implicit or expressed as attacks rather than a separate growing spell interface. His KISS argument is chiefly about implementation he could understand clearly, not a theorem that fewer rules always produce a better game. Historical commentary is not a current feature inventory or proof of popularity.

The project's [Basic Strategy guide](https://wiki.wesnoth.org/BasicStrategy) explains defensive lines, enemy reach, protecting wounded units, zones of control and advancing/holding around favorable times. It is strategy instruction, not independent evidence that all players enjoy those choices.

An independent [Game Developer design essay](https://www.gamedeveloper.com/design/constraining-the-space-of-possibility) interprets terrain/cover as soft constraints that help players find meaningful options inside a large legal move space. Conversely, [a 2009 critical essay](https://isabout.wordpress.com/2009/11/05/playing-battle-for-wesnoth/) argues that static lines, no automatic retreat and campaign casualty costs can make the experience frustrating. These are analyses and personal judgments, not representative surveys. Their disagreement is useful: the same commitment that makes an attack matter can also make a loss feel oppressive.

## 1. Choosing an attack also chooses a reply channel

The pinned [in-game help](https://github.com/wesnoth/wesnoth/blob/0642abe98585fb40090db7c101533bd35c552b07/data/core/help.cfg), combat section, explains that both melee and ranged combat occur between adjacent hexes. The attacker selects a weapon; retaliation uses a matching attack category. "Ranged" here is therefore **not** a promise of shooting across several map cells.

In selected [attack.cpp choose_defender_weapon](https://github.com/wesnoth/wesnoth/blob/0642abe98585fb40090db7c101533bd35c552b07/src/actions/attack.cpp) around lines 502-547, defender candidates are filtered by matching range category and positive defense weight, then checked for disabling conditions. If no candidate remains, the path uses no defending weapon. Multiple eligible choices continue into selection logic outside this lesson's scope.

The sampled [Elvish Fighter configuration](https://github.com/wesnoth/wesnoth/blob/0642abe98585fb40090db7c101533bd35c552b07/data/core/units/elves/Fighter.cfg) contains both sword/melee and bow/ranged entries. Only the header and two attack declarations were studied here; animation assets, macros, upgrades and final effective values were not audited.

### Why this creates a decision

A weapon choice can change both what the attacker attempts and what the defender can answer **during that exchange**. The most imposing-looking attack is not automatically the best decision if it opens a more dangerous reply. But the absence of a reply in that exchange does not make the position safe on the enemy's next turn.

**Tradeoff:** an easy-to-state category rule creates matchup reasoning, but exceptions and multiple defense choices can complicate prediction. The player needs enough information to understand the relevant consequences. This source read does not verify the whole combat preview or prove that every exchange is easy to read.

**Hypothetical SOP transfer:** for an existing action, ask what opportunity it grants or removes for an opponent, not just what it does to the target. Do not add automatic retaliation, attack categories or weapon stats to SOP. In real-time play, opportunity can involve actual current positioning or commitment, but which opportunities exist is unknown until the current build is inspected.

## 2. A reachable location is not the same as a free passage

The strategy guide describes a zone of control as a way to stop enemies slipping past a line and reaching a wounded unit. The pinned help explains the basic rule and names skirmisher as an exception. This is a structured limit on movement, not just larger damage numbers.

Selected [pathfind.cpp enemy_zoc](https://github.com/wesnoth/wesnoth/blob/0642abe98585fb40090db7c101533bd35c552b07/src/pathfind/pathfind.cpp) around lines 128-147 examines adjacent **visible** enemy units that emit control. In the sampled movement expansion around 382-425, entering a controlled location reduces remaining movement to zero when the relevant unit lacks the skirmisher ability. It separately rejects visible enemy-occupied cells and has a viewing/shroud condition.

This is selected pathfinding/preview logic, not a complete trace of authoritative movement execution, invisibility or every exception. Visibility matters: a forecast based on what the viewer knows is not an omniscient guarantee that an unseen route is safe.

### Why this creates a decision

A unit's value includes **which future moves it makes costly or unavailable**, not only what it can directly attack. Formation can protect a vulnerable unit or restrict a retreat. Moving a protector away may gain an immediate attack but open another route. That is interaction among existing pieces, not another upgrade track.

**Cost/counterexample:** commitment can trap units and produce static fronts. The critical essay's preference for automatic retreat is a reminder that "more consequences" is not automatically more enjoyable agency. If positioning mistakes are hard to understand or recover from, commitment can feel punitive rather than interesting.

**Hypothetical SOP transfer:** ask how an existing action changes available safe space and escape options under current rules. Do not add zones of control, immobilization, teams or a new movement restriction. Collapsing pillars already constrain space as a premise; this study does not establish their current timing, patterns, fairness or player behavior.

## 3. Waiting can have a cost and a reason

The strategy guide describes advancing when favorable and holding when unfavorable. Selected [attack.cpp combat_modifier / generic_combat_modifier](https://github.com/wesnoth/wesnoth/blob/0642abe98585fb40090db7c101533bd35c552b07/src/actions/attack.cpp) around lines 1518-1564 reads an effective time-of-day context and maps it through unit alignment. Neutral, lawful, chaotic and liminal branches differ; a fearless condition also changes the result. The pinned help explains time-of-day categories and where a player can observe them.

No concrete bonus values are proposed here. The full illumination/time manager, damage calculation and per-scenario schedule were not reviewed. It would be wrong to say every map uses one universal cycle or every unit is affected alike.

### Why this creates a decision

A shared changing context can make a position worth holding now but not later. A player can trade immediate pressure for a better future opportunity, while an opponent may act to deny the wait. "Do nothing yet" can be an active decision if the cost of waiting and the reason to act later are understandable.

**Cost/counterexample:** if the best answer is always wait, or players cannot perceive why the situation changed, the cycle can become downtime or surprise punishment. A changing context creates decisions only when players have meaningful alternatives and can reason about the tradeoff. The source shows a mechanism, not proof it succeeds for every audience.

**Hypothetical SOP transfer:** ask whether a current player can explain what they risk by acting now versus waiting. Do not add a day/night bonus, stall incentive, collapse schedule or timing value. Real-time collapsing-space pressure is not Wesnoth's alternating turns, and an action that is sensible in one may be impossible in the other.

## Worked paper position, without inventing SOP facts

Use an abstract Wesnoth-style thought experiment rather than a claimed live match:

- A unit can choose between two existing attack categories.
- A forward location may improve immediate pressure but expose another approach.
- The shared timing context may be about to become less favorable.

Compare these **questions**, without invented unit stats or a calculated outcome:

**Attack now:** which reply category is available, what position is left after the exchange, and what can the opponent do next?

**Hold:** what is protected, what opportunity is lost, and does the coming timing change make holding worse?

**Withdraw:** what route remains, what is conceded, and can the opponent prevent the withdrawal?

There is deliberately no universal winning answer. If one option wins under every relevant condition, either the example is missing a cost or the choice may be a false choice. If players cannot understand the relevant conditions, the decision may be opaque rather than deep.

For a separate SOP paper exercise, leave the spaces blank until Tab can fill them with one current, already-approved action and actual current rules. No balance number, new mechanic or test session is authorized by this example.

## A different way to judge counterplay

Counterplay is not necessarily an instant reaction after a button press. In the sampled rules it can happen through an earlier formation, selecting a different exchange, refusing an unfavorable engagement or preserving a later route. This is authored interpretation, not a quotation or a claim about SOP's current combat.

Ask four different questions:

1. **Before:** what can an informed opponent do before commitment?
2. **During:** what relevant choice remains while the action resolves, if any?
3. **After:** what consequence or opening survives into the next decision?
4. **Knowledge:** which of those opportunities can the intended player reasonably recognize?

A designed commitment may intentionally remove a during-action response. That can still have counterplay before or after. Conversely, a visible warning is not meaningful counterplay if the opponent has no possible relevant action. No instant-dodge, cancel, invulnerability or timing change is recommended for SOP here.

## What Tab should take away

Depth can come from **reply, position and time interacting**, with a small set of understandable rules. It need not come from adding currencies, modes, progression or endless items. But simplicity of implementation does not prove readable decisions, and punishing commitment does not prove satisfying risk/reward.

The useful output is an explanation of a current decision and its costs, or a precise unanswered question. It is not an assertion that SOP needs Wesnoth's mechanics, that the current game is unfair, or that any copied system will bring players.

## Coverage and rights

Revision `0642abe98585fb40090db7c101533bd35c552b07`, commit dated 2026-11-08 in GitHub metadata. Read selected pathfind.cpp adjacency/control and movement-expansion regions; attack.cpp defender-candidate filter and alignment modifier; help.cfg movement/combat/time sections; Elvish Fighter header and two attack declarations. Full files downloaded as inert text are not full-file review. No tests, build, game, combat simulation or probability analysis was run. AI, actual movement execution, every ability/config macro, full combat resolution/preview and assets remain outside scope.

README/source headers identify GPL v2 or later with separately described media terms. Creator philosophy, official strategy/help and two independent essays were read; essays are opinions, not measured outcomes. This lesson publishes original analysis and links only, no game/source/art/audio redistribution. No claim of sales, retention, audience size or causal success.
