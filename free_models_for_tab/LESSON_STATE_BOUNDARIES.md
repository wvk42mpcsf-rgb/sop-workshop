# Lesson: choose boundaries that keep cause and effect visible

> **FOR TAB:** Comparative source study, not a refactor order. GDQuest revision `0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef`; Celeste revision is linked below. No code was executed. [Study map](REPOSITORY_STUDIES.md) · [Coverage](STUDY_SOURCES.md).

## Two good examples disagree

[Celeste's authors](https://github.com/NoelFB/Celeste/blob/1b0ce45c75e05649ae91b44a8bb6b196684e4352/Source/Player/Readme.md) consciously kept highly interdependent player states together to preserve order and avoid references across many files.

[GDQuest's platformer demo](https://github.com/gdquest-demos/godot-platformer-2d/) uses a small generic state machine, shared parent movement and distinct leaf states. Its README explains its priority: transferable education and a short, polished demo rather than many mechanics or a large game.

Neither implies that SOP should be rebuilt. The right question is: **where can Tab follow the whole behavior with the fewest hidden assumptions?**

## Follow GDQuest's transition contract

Read [StateMachine.gd](https://github.com/gdquest-demos/godot-platformer-2d/blob/0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef/game/src/Main/StateMachine/StateMachine.gd).

The small machine forwards input/physics callbacks to its active state. On a valid transition it calls the old state's `exit`, assigns the target state, then calls `enter(msg)`. That message is a deliberate handoff channel, not an invisible global.

Its companion `State.gd` finds the parent state and machine, but **does not automatically run every parent callback**. Its comment says leaf states must call parent functions themselves. This is important: a hierarchy diagram alone does not guarantee shared movement/cleanup runs.

**Lesson:** transitions are contracts. State entry is where one-time setup belongs; exit is where that state's ownership should end. A state name does not magically cancel timers, remove listeners or restore properties.

## Share the part that actually stays the same

Read [Move.gd](https://github.com/gdquest-demos/godot-platformer-2d/blob/0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef/game/src/Player/States/Move.gd), then sibling `Idle.gd`, `Run.gd` and `Air.gd` at the same pinned revision.

- `Move` owns movement velocity/limits and reusable movement calculation. It connects hook, damage and pass-through signals on entry, and disconnects them on exit.
- `Idle`/`Run` decide when grounded movement changes state and delegate shared work to the parent.
- `Air` adjusts acceleration/snap behavior, accepts velocity/impulse/wall-jump context through the message and delegates motion. It has its own jump-delay/control-freeze timers.

This reduces repeated movement code while keeping each state's intent readable. The cost is a contract between parent and leaf: shared fields, explicit delegation, matching enter/exit calls and scene-node dependencies. The hierarchy is not free modularity.

**SOP transfer:** if several existing item states truly share a resource lifetime or eligibility check, one current owner can expose that contract. Do not create a parent state just because two scripts happen to have similar variable names.

## Do not put unrelated dimensions in one state enum

A character can be moving, holding an item and affected by a status at the same time. Combining every pair into names such as `RunningWithShieldWhileSlowed` quickly multiplies states. Robert Nystrom's [State chapter](https://gameprogrammingpatterns.com/state.html) explains concurrent and hierarchical machines as different ways to avoid duplication.

A useful paper model for an existing SOP item might separate:

- round eligibility, owned by the current round system;
- character condition, owned by the current combat/movement systems;
- item activation, owned by that item;
- visual response, owned by its presentation layer.

These are **analysis dimensions**, not instructions to create four new state machines. They still need explicit cross-boundary rules. "Separate" is not "independent": round elimination must invalidate an activation through the existing owner.

## Async work needs a lifetime, even in a tidy state system

The sampled [Stagger.gd](https://github.com/gdquest-demos/godot-platformer-2d/blob/0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef/game/src/Player/States/Stagger.gd) starts a timer, yields until timeout and then transitions to Idle. That compact expression is readable, but it prompts a review question: if another event changes state while the timer waits, is the old continuation still allowed to transition? The file itself has no exit cancellation or generation check. No stale transition was reproduced, and scene/engine lifetime details were not tested.

**Lesson:** clean file organization does not solve time ownership. Draw a line from each delayed callback to the state/character/round instance it belongs to. A future cancellation policy must ensure old work cannot become the next action's owner.

Compare this with WCS's explicit execution thread and per-use cleanup in [the ability lesson](LESSON_ABILITY_LIFECYCLE.md). They solve different parts of the same problem; neither makes arbitrary detached work safe.

## Separation can reveal a bad fit, not invite a port

The sampled GDQuest Hook has its own small Aim/Fire state machine (see [Fire.gd enter and cooldown callback](https://github.com/gdquest-demos/godot-platformer-2d/blob/0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef/game/src/Player/Hook/States/Fire.gd)), input-direction choice and cooldown. That is useful as a bounded subsystem. It also changes global `Engine.time_scale` while aiming. This is a single-player demo convention, not a multiplayer Roblox recommendation. Do not copy global slow motion or the hook's mouse assumptions into SOP.

Its Skin wrapper gives animation a small `play` interface, contrasting with the Celeste authors' regret about animation logic inside the player class. This is a concrete boundary worth discussing: can presentation be replaced or toned down without rewriting the authoritative action?

Godot's nodes, `KinematicBody2D`, signals and scene wiring are Godot 3-era APIs. These files are architecture reading, not Luau snippets or a current Godot tutorial. No engine conversion is implied.

## Design lesson: depth comes from a bounded set interacting well

The GDQuest README puts control quality and a small playable area ahead of a full world, inventory, levelling and feature creep. That is an explicit project constraint, not proof of retention or business success.

**Conditional SOP application:** if Tab is evaluating a new item, ask how it changes decisions around existing pillars, opponents and timing before adding another progression system. A useful design exercise is to list two interactions with current approved mechanics and one counterplay signal. If it needs a new controller, round model and UI just to be understandable, its scope may exceed its value.

This does not approve new mechanics or override the owner's rejected wallrun/locked systems. A lesson can end with "not worth adding".

## A comparison exercise, with an answer rubric

Choose one existing action and sketch two organizations:

**A. Ordered owner:** one small owner with named start/update/end phases, shared local context and a visible order.

**B. Explicit states:** entry/exit methods, state-specific context and one clearly documented shared parent/service.

Score both against these questions, using actual source references if a later approved change is proposed:

| Question | A good answer contains |
|---|---|
| Can I trace one activation without jumping through unrelated modules? | A short path from intent to cleanup |
| Which ordering must not change? | Named dependency, not just "it works" |
| What is shared and what only looks similar? | A real contract and a counterexample |
| What happens to delayed work after exit? | Current owner or explicit cancellation question |
| What happens if two effects touch the same property? | A single arbitration rule, not last writer wins by accident |
| How does a newcomer inspect it? | Entry points, example trace and known limits |

Pick the design with the clearer behavior, not the most classes. If the current design already satisfies the rubric, explain it and leave it alone.
