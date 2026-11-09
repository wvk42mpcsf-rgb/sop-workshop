# Learn from game repositories, not a pile of frameworks

> **FOR TAB:** Source-grounded study set, 2026-11-08. Read, compare and explain before adapting. No upstream code was run and nothing was imported into SOP. Current SOP behavior is unknown beyond the dated export; examples below are conditional, not a backlog or permission to change locked systems.

For the shortest usable route, use [Tab's teach-back path](TEACH_BACK_PATH.md): one question, one lesson, one current-build explanation.

## Current combat-focused continuation

The [overnight workbench](OVERNIGHT_FOR_TAB.md) connects the owner's item/aiming/knockback/visual-fit reports to practical review materials. The new [Teeworlds displacement lesson](LESSON_DISPLACEMENT_AND_DECISIONS.md) adds a pinned real-time arena trace: aim-relative contact vs position-relative consequence, separate outcomes, hit-dependent timing and parameter/execution coupling. It is original analysis/links only, not an imported controller or a current SOP diagnosis. See the lesson for selected coverage and source/media license distinctions.

## The answer in one paragraph

This library has two connected questions: **how behavior is owned** and **why a game remains worth playing**. The initial Celeste, GDQuest and WCS comparisons trace feel, state boundaries and ability lifetime; the round/reset comparison adds phase and session ownership. Shattered Pixel Dungeon, Mindustry and OpenTTD then connect selected implementation and author rationale with player promise, understandable choices and long-term coherence. Their audience evidence stays dated and separate from causal hypotheses. Choose one question for the current SOP build, not a famous game's architecture or a feature list.

## Why these, and what "best" means here

The table below describes the initial implementation trio. Later full-game and round/reset studies have their own coverage and rights notes; the MIT statement below does not apply to the GPL full-game cases.

This is a selected learning set, **not an objective ranking of all GitHub games**. Selection uses visible source, explanation of decisions, a small traceable behavior, clear license scope and a relevant contrast. Popularity, screenshots and promises of "production ready" did not decide it.

| Read first | Repository | Strong evidence for choosing it | Limit that matters |
|---|---|---|---|
| 1 | [NoelFB/Celeste](https://github.com/NoelFB/Celeste) | Real player-code excerpt plus the authors' unusually direct explanation of ordering, components and rejected refactors | Not the full commercial game; C#/Monocle/XNA, not a Roblox controller |
| 2 | [gdquest-demos/godot-platformer-2d](https://github.com/gdquest-demos/godot-platformer-2d/) | Small state-machine implementation, separate movement states and written educational scope decisions | Godot 3-era single-player teaching demo, not a networking or current Godot API template |
| 3 | [wad4444/WCS](https://github.com/wad4444/wcs) | Roblox-specific skill/status source, client/server docs and inspectable test cases | Whole combat framework and dependency/tooling cost; sampled internals are not a complete security or runtime audit |

All three sampled revisions have MIT code licenses. Celeste's README explicitly excludes commercial game/assets from that grant. This set publishes original teaching notes and links, **not copied games, assets or framework bundles**. Do not assume a repository-level license clears every external dependency/media file. See [evidence and coverage](STUDY_SOURCES.md).

## Full games: philosophy and audience success

[PHILOSOPHY_AND_SUCCESS.md](PHILOSOPHY_AND_SUCCESS.md) studies Shattered Pixel Dungeon and Mindustry with separate outcome evidence, author rationale, source mechanisms and hypotheses. It asks why people choose, learn and return to a game without claiming code patterns cause popularity. Those GPL repositories are study/link-only, not source bundles.

## Before first play: promise and discovery

[Discovery and promise](LESSON_DISCOVERY_AND_PROMISE.md) studies shapez historical creator-reported acquisition outcomes alongside a later pinned demo-boundary trace, with Veloren expectation restraint as a counterexample. Getting a fitting audience to try is separate from teaching and retaining it. No outreach, ads, tracking or causal growth claim.

## Choose the lesson by a question, not by a package

### "Why does an action feel deliberate instead of mushy?"

Read [feel and update order](LESSON_FEEL_AND_ORDER.md). Trace one Celeste jump/dash through constants, timers, state entry and presentation. Learn the difference between a rule, a forgiveness window and a visual response. Do not add Celeste jump/dash rules to SOP merely because the code is available.

Return: one current action's timeline and a single observation that would justify changing its presentation. No new mechanics required.

### "When does an ability really end?"

Read [ability lifetime](LESSON_ABILITY_LIFECYCLE.md). Trace WCS `Start → checks → state transition → callback → End → cleanup`, then contrast ordinary and holdable skills. Learn why active time, cooldown and visible effect time are separate concepts.

Return: a paper lifecycle for one existing item, with server decisions, client-only visuals and every end path. Do not install WCS to produce that diagram.

### "Should every state be a different file?"

Read [state boundaries](LESSON_STATE_BOUNDARIES.md). Compare Celeste's intentional shared file with GDQuest's parent/leaf states. Neither layout wins by default. Use the trace to judge coupling, cleanup, ordering and debugging cost.

Return: two competing designs for the same existing SOP behavior, then reject the one that hides its important ordering.

### "What actually ends when a round ends?"

Read [rounds and reset](LESSON_ROUNDS_AND_RESET.md), a follow-up comparison of boardgame.io's explicit phase contracts with Godot's Multiplayer Bomber world/session/result split. It adds stale-event identity, cleanup ownership and a paper trace for current SOP. These are learning references, not replacement round controllers.

### "How does a game keep its identity over years?"

Read [longevity and community](LESSON_LONGEVITY_AND_COMMUNITY.md), an OpenTTD case study of core goals, feature-combination costs, review boundaries and transparent evidence. It is not another controller or a telemetry implementation plan.

### "How does a new or returning player learn the next action?"

Read [onboarding and return](LESSON_ONBOARDING_AND_RETURN.md), a Unciv source-and-feedback case: actionable tasks vs reference text, dismissal vs understanding, replayable help and cramped-screen tradeoffs. It does not claim tutorials caused growth.

### "Who should receive a signal, and what does it mean?"

Read [signals and audiences](LESSON_SIGNALS_AND_AUDIENCES.md), the OpenRA beacon trace. It studies player intent, per-channel viewer policy, observer semantics and attention limits. SOP is last-one-standing: no team/ping feature is assumed or proposed.

### "Where does meaningful competitive choice come from?"

Read [competitive choices](LESSON_COMPETITIVE_CHOICES.md), a Wesnoth rule-interaction study of reply categories, spatial commitment and time. Creator reasoning and independent criticism expose both value and cost. No roll/odds analysis, SOP balance recommendation or turn-based mechanic port.

## Practice connecting lessons

[DESIGN_LAB.md](DESIGN_LAB.md) compares candidate answers to two hypothetical questions. It shows how source lessons can rule out a flashy but mismatched solution, with no-change and smaller alternatives kept visible. No current-SOP issue or implementation approval is implied.

## A practical study session

Timing below is an optional reading budget, not a scheduled task or a claim about Tab's availability.

1. **About 15 minutes:** read one lesson and open its pinned source links. State the player experience it protects in plain language.
2. **About 15 minutes:** trace one path on paper. Name who owns the state, what changes, when presentation responds and what cancels it. If you cannot trace it, do not add the package.
3. **About 10 minutes:** explain the tradeoff and a case where the pattern is a bad fit. "Famous game uses it" is not enough.
4. **About 10 minutes:** inspect a current SOP action with Tab's current build. Record what already works. Propose no implementation unless the comparison exposes a real need.

## Comparison that should survive the reading

| Decision | Celeste excerpt | GDQuest demo | WCS sampled internals | Transferable question |
|---|---|---|---|---|
| Where behavior lives | One player class with state callbacks and components | Active leaf delegates common movement to parent state | Character owns registered skills/statuses | Which owner can explain the whole action? |
| What entry means | Explicit state-specific begin logic | Exit old state, assign new, enter with a message | Change state, then dispatch start callback | Are entry effects once-only and ordered? |
| What end means | State end callback/coroutine conventions | Explicit exit and disconnection in movement parent | End state, cancel active execution, end callback, per-use cleanup | Can a late callback act after this action is over? |
| What a time value means | Distinct grace, variable-jump and dash timers | Scene timers and state-specific behavior | Active duration, cooldown and hold cap differ | Are rules and feedback using the right clock? |
| Reuse strategy | Components for shared systems; tightly related player logic kept together | Parent movement state shares code between children | Framework classes centralize repeated ability contracts | Is reuse removing duplication or hiding causality? |

These are observations of selected files, not whole-engine guarantees. Some callbacks/dependencies and all runtime behavior remain unverified.

## How to turn a lesson into a proposal

Use this short return card, not a new framework shopping list:

- **Current evidence:** build/date, existing behavior, one visible problem or reason to keep it unchanged.
- **Player promise:** what should the player understand or control?
- **One owner:** who decides start, effect and end? Which state outlives which other state?
- **Smallest change:** a presentation adjustment, clearer lifetime, or no change. Name any locked owner it would touch.
- **Counterexample:** when would this lesson harm fairness, latency, readability or maintenance?
- **Check and rollback:** one controlled case, one interruption case, one low-end/mobile case and a way back.

No new damage, recovery, movement, invulnerability, data, odds or purchase behavior is approved by this study. Do not replace SOP's current controls, round/pillar logic, data layer or art direction to imitate these games.

## Related reading already in this library

- [Start here](START_HERE.md) chooses from the earlier resource batches.
- [Camera/spring/ragdoll/path examples](MORE_FOR_TAB.md) are narrower source references, not architecture recommendations.
- [Grapple study](HOOK_SYSTEM_REVIEW.md) shows why a complete demo can be a worse integration choice than one isolated pattern.
- [Knowledge library](../knowledge_for_tab/README.md) covers design, retention, UI, performance and measurement. This study adds implementation traces and disagreement between real codebases, rather than repeating those general principles.

## Generated situations: connection versus discoverability

[Generated situations](LESSON_GENERATED_SITUATIONS.md) adds a different Shattered Pixel Dungeon trace: hidden-door mutation, the graph edge definition it checks and intentional secrets/tutorial exceptions. It separates structural validity, discoverability, fairness and enjoyment. Other-game explanation only, no SOP pillar/round/distribution/odds recommendation.
