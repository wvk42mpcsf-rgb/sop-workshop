# Lesson: game feel is a sequence of decisions

> **FOR TAB:** Study of the Celeste player excerpt, not a controller port or an approved SOP rules change. Source revision `1b0ce45c75e05649ae91b44a8bb6b196684e4352`. No Celeste code or game was executed here. [Study map](REPOSITORY_STUDIES.md) · [Coverage](STUDY_SOURCES.md).

## What to learn

A satisfying action is rarely one velocity assignment followed by "add shake". It has eligibility, intent handling, motion, feedback and recovery, each with an owner and an order. The code's value is showing that sequence in a real game, together with the authors' explanation of why they kept much of it together.

## Read the source in this order

1. [Authors' player-code commentary](https://github.com/NoelFB/Celeste/blob/1b0ce45c75e05649ae91b44a8bb6b196684e4352/Source/Player/Readme.md).
2. [Player.cs](https://github.com/NoelFB/Celeste/blob/1b0ce45c75e05649ae91b44a8bb6b196684e4352/Source/Player/Player.cs): constants at lines 20-135; callback registration 305-348; grace/timer update 690-760; `Jump` 1659-1692; `NormalUpdate` 2784-3016; dash region 3442-3632. Line ranges are navigation aids; named methods are the durable anchors.
3. [Repository boundary](https://github.com/NoelFB/Celeste): this is a learning excerpt, not source for the whole commercial game or rights to its art/audio.

Only these selected regions and commentary were studied, not the entire 5,000-plus-line player class, its collision engine or full state-machine implementation.

## Trace one jump

### 1. Preserve intent briefly, without granting a different rule forever

The source defines `JumpGraceTime = 0.1f`. While grounded, it refreshes `jumpGraceTimer`; after leaving the ground it counts down. `NormalUpdate` accepts a pressed jump if that timer is positive. That is a concrete implementation of a small ledge forgiveness window.

`Jump()` consumes the input buffer, clears the grace timer and sets the variable-jump timer. This prevents the accepted intent from simply being reused as a second jump through the same path. The input-buffer implementation itself is outside this excerpt review, so this study does **not** claim a measured early-input buffer duration.

**Design inference:** the game preserves the player's likely intent across a narrow boundary. It is not lowering every obstacle or letting a client claim an arbitrary success.

**SOP transfer:** first ask whether a current action misses because of input timing, server rejection, unreadable feedback or an actual eligibility rule. A visual response to a rejected/accepted input may be appropriate without changing the rule. Coyote time or input buffering would be gameplay changes with fairness implications; they are not approved here.

### 2. Separate "pressed" from "held"

`Jump()` initializes vertical speed and `varJumpSpeed`. While `varJumpTimer` is positive, `NormalUpdate` keeps the upward speed condition while jump is held (or AutoJump applies), otherwise it ends the variable-jump window. A separate gravity multiplier applies near the top of a jump under held-jump/AutoJump conditions.

**Lesson:** input duration can control the shape of an action, not merely trigger it. The useful distinction is between initial intent, continuing intent and release. Do not collapse all three into one boolean named `UsingItem`.

**Counterexample:** a competitive item whose strength is meant to be fixed should not quietly gain hold-to-charge behavior. Borrow the clarity of the phases, not the mechanic.

### 3. Couple feedback to the actual event

The same `Jump()` path changes speed, plays appropriate sound, adjusts sprite scale and emits dust. The dash path has its own begin/coroutine/update/end stages. `DashBegin` sets cooldown/refill timers, zeros speed/direction and requests a brief freeze and rumble; the coroutine yields once, establishes direction/speed, shakes, emits trails and later returns toward normal motion.

The exact constants belong to Celeste's own physics, pixels, camera and audience. They are **not** Roblox studs/second or SOP balance recommendations.

**Lesson:** communicate one clear event with a coordinated response. Random camera shake from every script is weaker than one presentation owner responding to a confirmed outcome.

**SOP transfer:** if Tab finds an existing item's successful hit difficult to read, draft a timeline such as `intent → server decision → confirmed cosmetic response → fade`. Preserve current aim, damage and charges. A small cosmetic camera/spring response can be considered only after current behavior is inspected. Respect reduced motion and prevent stacked effects from obscuring pillar positions.

**Important mismatch:** Celeste is single-player here. Its global freeze is not a pattern for pausing a shared Roblox server, delaying authoritative cooldowns or giving one client a private advantage. Study emphasis and pacing, not global time control.

## Why the authors did not split every state into a class

Their commentary says tightly interdependent movement and strict ordering were easier for their team to follow sequentially in one file. Shared things were components; behavior unique to this player stayed in the player. They also name choices they would change: animation should be more data-driven, and intro/dummy/chaser responsibilities could be separated.

That is more valuable than "big file good" or "big file bad":

- Keep tightly ordered mechanics together when splitting creates a web of references and hides causality.
- Move a responsibility out when it has a genuinely different owner/lifetime, such as cutscene-only behavior.
- Do not use a successful game to excuse every local mess. The authors themselves distinguish conscious coupling from historical compromises.

They report not unit-testing the nuanced player class, while testing other systems. That is their context, **not** a reason to skip tests for deterministic SOP rules, malformed requests, cleanup or data. Use controlled playtests for feel and focused tests for contracts.

## A paper exercise for Tab

Take one existing SOP action. Do not change it yet.

| Stage | Write down | Failure to look for |
|---|---|---|
| Intent | pressed, held, released or server-triggered? | Same input consumed twice, or release never observed |
| Eligibility | which current server rule allows it? | Cosmetic animation looks like success before denial |
| Main action | what changes once, what updates over time? | Competing scripts change the same property |
| Feedback | what tells user and opponent what happened? | Shake hides danger; sound/visual imply different outcomes |
| Recovery | who ends it and restores ownership? | State persists after elimination, respawn or cancellation |

Then explain one *ordering dependency*: "B must happen after A because ...". If rearranging the code would change the action, keep that dependency visible in any later refactor.

A useful outcome can be **keep the current behavior** plus clearer explanation. A source study is successful when it improves judgment, even if no new package enters the game.
