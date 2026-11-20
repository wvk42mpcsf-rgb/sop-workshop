# Lesson: a result screen is not a finished round

> **FOR TAB:** Comparative reading, 2026-11-08. SOP's round/pillar/data systems remain untouched and locked. This is a paper exercise in ownership, not a replacement round controller. No upstream project, test or network session was run. [Study map](REPOSITORY_STUDIES.md) · [Coverage](STUDY_SOURCES.md).

## Why compare a board-game engine with a multiplayer action demo?

[boardgame.io](https://github.com/boardgameio/boardgame.io/) makes phase transitions and legal move sets explicit. [Godot's Multiplayer Bomber demo](https://github.com/godotengine/godot-demo-projects/tree/master/networking/multiplayer_bomber) makes world creation, local lobby presentation, input/simulation and result display easy to trace across a few files. They teach complementary boundaries.

Neither is a "best round system for Roblox". The first is JavaScript/turn-based; the second is a small Godot networking example, not a production match service. They were chosen for visible contracts and counterexamples, not popularity or a promise to copy them into SOP.

## 1. A phase changes which actions mean anything

Read [the pinned phase tutorial](https://github.com/boardgameio/boardgame.io/blob/47adef2b46e375999931209ba7b41e9654c506e1/docs/documentation/phases.md), then [flow.ts](https://github.com/boardgameio/boardgame.io/blob/47adef2b46e375999931209ba7b41e9654c506e1/src/core/flow.ts), especially `GetMove`, `Process`, `StartPhase`, `EndPhase` and `EndTurn`.

The tutorial's card example starts with two moves that are always available. Adding draw/play phases changes the available moves, not merely the label displayed above the table. A phase-specific move set replaces the global set during that phase; a phase without one uses global moves. `GetMove` implements that selection with stage/phase/global lookup and returns null if no applicable move is found.

**Design lesson:** game phase is part of an action's meaning. "The countdown is on screen" and "actions are currently permitted" are different facts. A UI button being hidden is not the rule owner.

**Conditional SOP exercise:** inspect one already-existing item action. Write whether it is allowed during the current game's actual lobby/countdown/play/result/reset states, using Tab's current names and rules. Do not invent a new state list or change eligibility. The table is useful even if existing checks are already correct.

The complete reducer/server authorization path was not audited here. A move lookup is evidence of a design boundary, not a claim of complete exploit resistance.

## 2. Transition order is an explicit contract

The sampled boardgame.io flow processes lifecycle events and checks game-end before phase-end, then turn-end for relevant events. `EndPhase` forces the current turn to end first, runs phase cleanup and clears the phase. A subsequent update selects/starts the next phase. `StartPhase` runs phase setup before scheduling the first turn.

Its sampled hook-order tests record the expected call sequence rather than merely asserting that the last screen has changed. The tests were read, not executed.

**Why this matters:** if two conditions become true together, order decides what is applied, what is skipped and which cleanup owns the end. "Eventually everything resets" is not enough when a late attack can race a result calculation.

**SOP paper trace:**

```text
last relevant gameplay event
  → current owner decides whether round can end
  → invalidate new actions under existing rules
  → resolve/display the result from an agreed snapshot
  → current owners clean round-scoped work
  → next round becomes eligible only through its existing start path
```

This is an analysis checklist, **not SOP's confirmed execution order or an instruction to edit it**. Tab should replace it with the current trace and explain any difference. Reward/data changes are outside this work.

## 3. Stale events need an identity, not just an "ended" flag

In sampled `EndTurn`, boardgame.io compares the event's original turn with the current turn and returns without doing work when they differ. `Process` also detects cycles of automatic phase endings and leaves the phase when a loop repeats.

Those are concrete examples of two different safeguards:

- **Old intent:** the event belongs to an earlier lifetime and must not end a later one.
- **Self-triggering loop:** transitions keep generating more transitions without a useful stable point.

**Transferable question:** does a timer/projectile/effect belong to this character, this activation and this round, or just to a reusable player table? A later approved design might use lifetime identity, but the lesson does not prescribe a new round token API or authorize replacing existing owners.

The earlier [grapple review](HOOK_SYSTEM_REVIEW.md) illustrates the same question at a smaller scale: reusing one cancellation boolean is not the same as giving each in-flight action a distinct lifetime.

## 4. World, session and UI are different lifetimes

Read [Bomber gamestate.gd](https://github.com/godotengine/godot-demo-projects/blob/b761b4cd5718a7118f2c95eb55f181d0a5f004f1/networking/multiplayer_bomber/gamestate.gd).

The demo's begin path asserts the host/server role, calls world loading through RPC, sets up score participants and uses a MultiplayerSpawner for player instances. `load_world` adds a World node, hides the lobby and unpauses the tree. The local lobby script listens to game/session signals to update its controls.

Its `end_game` queues the World node for removal, emits `game_ended` and clears the players dictionary. During an in-progress game, its server disconnect handler reports an error and ends the game. Outside a game, it unregisters the player.

**Lesson:** a visible match world can have one bounded owner, while the connection/session and local lobby have different owners. Resetting the world is easier to reason about when resources are placed under its lifetime instead of scattered globally.

**Important limit:** those few operations are not proof of a complete reusable session reset. The shown `end_game` does not itself demonstrate closing/recreating every peer, readiness list or external callback. Scene resources, replication configuration and engine teardown were not fully reviewed. This is a teaching trace, not a promise the demo handles all reconnect/restart cases.

**SOP transfer:** do not destroy or rebuild pillars, avatars, data or sessions because a demo removes its World node. Make a paper inventory of what the current game already considers character-scoped, round-scoped, session-scoped and persistent. The right cleanup belongs to the current owner of each lifetime.

## 5. Input, simulation and presentation are separate responsibilities

Read [Bomber player.gd](https://github.com/godotengine/godot-demo-projects/blob/b761b4cd5718a7118f2c95eb55f181d0a5f004f1/networking/multiplayer_bomber/player.gd).

The owner client updates input state. The intended authoritative branch updates synchronized position, advances the bomb cooldown and spawns bombs when permitted; clients use synchronized position and also run local physics to predict motion. Animation is derived from the latest input/stun state.

That is a useful explanation of why a multiplayer action can have immediate local response without making every local response authoritative. It is **not** a recommendation to replace Roblox's movement/network ownership, copy Godot RPCs or assume the demo's prediction is sufficient for SOP. Scene authority configuration, input sanitization, reconciliation quality and malicious-peer behavior were not audited.

**Paper exercise:** for one current action, label each output `intent`, `authoritative outcome`, `predicted presentation` or `confirmed presentation`. If the same variable means two labels, explain how denial/correction works. Do not delay all feedback until a round trip, and do not let cosmetic prediction decide damage or recovery.

## 6. Announcing a winner does not end gameplay by itself

Read [Bomber score.gd](https://github.com/godotengine/godot-demo-projects/blob/b761b4cd5718a7118f2c95eb55f181d0a5f004f1/networking/multiplayer_bomber/score.gd). Its process method checks the remaining Rocks children, picks the highest score above its initial value and shows Winner text. That method does not itself call `gamestate.end_game` or disable every player action. Exiting is a separate button path.

This is a small demo, so do not call that separation a proven bug. It is an excellent teaching question: **what exactly is the result display promising?** Has gameplay ended, is the result provisional, or is it only a banner?

Ask about ties, no positive score, disconnect during the final event and a late score update. These are untested design cases, not evidence that SOP currently mishandles them. A final result should use an explicitly chosen snapshot/ownership rule; a label alone cannot supply one.

## Return card: teach the current system back

Use current SOP evidence and leave code untouched:

| Boundary | Explain | Interruption case to reason through |
|---|---|---|
| Eligibility | Which current owner accepts or denies action? | Result screen appears while a request is in flight |
| Result | What data is final, and who says so? | Tie or last participant disconnect |
| Activation | Which action lifetime owns delayed work? | Projectile finishes after elimination |
| Round cleanup | What ends now, and what must survive? | Restart overlaps an old timeout |
| Session | What remains between rounds? | Client loses connection during reset |
| Presentation | What can respond immediately without changing rules? | Prediction is denied/corrected |

The result of this exercise is an explanation plus any evidence-backed open question, not automatic implementation work. Respect current locked systems and owner rejects. No spending, account changes, imports, new Roblox uploads or upstream execution follows from reading it.
