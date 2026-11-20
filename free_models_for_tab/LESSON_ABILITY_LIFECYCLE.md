# Lesson: an ability is a contract with a lifetime

> **FOR TAB:** Study selected WCS source at `091a53e2e82be74fa8792f1023dab73d650ff597`, not an installation recommendation or a complete audit. No tests/builds were run. [Study map](REPOSITORY_STUDIES.md) · [Coverage](STUDY_SOURCES.md).

## What to learn

Many item bugs are ownership bugs disguised as combat bugs: a callback continues after the item ends, cooldown is confused with active duration, or two effects both restore the same property. WCS is useful because its source makes these contracts explicit. You can borrow the questions and lifetime model without adopting the framework.

## Architecture in one trace

Read [skill.ts](https://github.com/wad4444/WCS/blob/091a53e2e82be74fa8792f1023dab73d650ff597/src/source/skill.ts), especially `Start`, `stateDependentCallbacks`, `End`, `Destroy`, `ApplyCooldown` and the two Janitors.

```text
Player intent
  → client requests Start
  → server-side Start checks skill/status policy and ShouldStart
  → server changes skill state
  → start callback runs; replicated state can drive client presentation
  → ordinary server callback returns, or an explicit End occurs
  → active state ends, execution is cancelled if applicable, end callback fires
  → per-use cleanup runs
Character/skill removal is a separate, longer lifetime.
```

This is a trace of sampled methods. The complete networking dispatcher, serializer, dependency internals and all authorization/rate-limit behavior were not audited. A framework with a server callback is not automatically an anti-cheat solution.

## Three time values that should not share one variable

| Concept | What it answers | WCS evidence | SOP paper example, conditional only |
|---|---|---|---|
| Active interval | Is the action currently running? | `IsActive`, callback dispatch and `End` | A currently active shield presentation |
| Cooldown | When may another activation be accepted? | `Debounce`, server `ApplyCooldown`, server-time end timestamp | Existing item cannot be reactivated yet |
| Maximum hold | How long may continuing intent keep it alive? | [holdableSkill.ts](https://github.com/wad4444/WCS/blob/091a53e2e82be74fa8792f1023dab73d650ff597/src/source/holdableSkill.ts) and HoldTimer | An already-approved held action must end on release or cap |

**Ordinary skill:** returning from `OnStartServer` leads to `End`. A callback that launches detached work and immediately returns can therefore outlive the action unless that work is explicitly owned/cancelled. This is why the docs connect active state to the executing server callback.

**Holdable skill:** its start callback returning does not itself end the hold. A separate timer or End controls lifetime. This is a different contract, not just a larger cooldown number.

**Lesson:** UI showing "ready", a gameplay action being active, and a visual fading out can all be different states. Give each a name and a source of truth.

## Separate object lifetime from activation lifetime

The sampled skill has two cleanup collections:

- An internal lifetime Janitor owns things that exist while the skill object exists, such as signals/timers/subscriptions.
- The exposed per-use Janitor is cleaned when the action ends.

That split explains where a temporary effect listener belongs versus a long-lived skill-state observer. `Destroy` changes state, removes replicated skill data on the server, signals destruction and cleans the object lifetime.

**SOP transfer without WCS:** write two boxes on paper, "this character/item instance" and "this activation". Place every connection, timer, force and cosmetic object in one box. Anything with no box is probably relying on an accidental lifetime. Water elimination, death, respawn, target loss and round reset must end the appropriate box through current owners. This study does not approve changing those systems.

Cancellation is still a semantic decision. A stopped callback cannot undo damage already applied. End cleanup must know which resources it owns, not reset arbitrary character state to defaults.

## Checks are policy, not boilerplate

`Start` checks disable state, active/cooldown state, optional parameter validators, mutually exclusive statuses, required statuses, other active skills and a `ShouldStart` hook before the server sets active state. Client-side checks can reduce needless requests; they cannot replace server decisions.

Why centralize repeated checks? It gives every ability the same vocabulary and reduces the chance that one item forgets a shared condition. Why not install a framework for that alone? Existing SOP code may already own those rules; a second policy owner can introduce contradictions, migration cost and hidden coupling.

**Exercise:** for one current item, make a table of each existing start condition and its owner. Distinguish a structural parameter check from game policy. "This is a Vector3" does not mean "this hit is in range, current, permitted and on a valid target". Keep position/target/time/round eligibility server-owned under the existing design.

## Status stacking: make the conflict rule explicit

Read [character.ts](https://github.com/wad4444/WCS/blob/091a53e2e82be74fa8792f1023dab73d650ff597/src/source/character.ts), `calculateAppliedProps`, alongside the repository's humanoid-data tutorial.

The design idea is valuable: derive properties from defaults and active effects instead of each effect remembering an old value and restoring it later. WCS documents `Increment`, `Set` and priority. The sampled implementation iterates active effects, adds increments and accepts higher-priority sets. That makes evaluation order and ties important questions. It does not show a separate final pass that unconditionally ignores every increment after a Set, so do not assume the prose alone proves order-independent results. No result was runtime-tested here.

**SOP transfer:** if current slow/boost/stun effects conflict, first define an algebra on paper: does hard stun override boosts? Do slows add or multiply? What resolves ties? Which current system owns the final value? Borrow that explicit contract, not WCS's specific implementation or values. An enforced combat disable must not be cancelled by a cosmetic or client-owned effect.

## Use tests as readable specifications

The inspected `src/tests/skill.spec.ts` contains cases for malformed starter parameters, active-skill exclusion, execution cancellation, per-use cleanup, metadata, cooldown timestamp and holdable configuration. They were read, **not executed**, and this is not a claim that the current tests pass or cover all network races.

A useful lesson is the style of question:

- After the action ends, can its old execution still change the character?
- After a rejected start, did state or resources change?
- Does cleanup run once for this activation without destroying the next one?
- Do observers receive a consistent state, including cooldown timing?

These are contract checks. Pair them with playtesting for feel; one cannot substitute for the other.

## What Tab should return

A one-page lifecycle of an existing item, no framework installation:

1. Intent, accepted start, active period, cooldown, release/cancel and instance destruction.
2. Current server rule owner and client presentation owner.
3. Resource ownership in object-lifetime vs activation-lifetime boxes.
4. Interruption cases: eliminated, target removed, character replaced and round ended.
5. One real ambiguity found, or a clear statement that current ownership is already adequate.

Do not replace current combat, data, round, movement or avatar systems to satisfy this exercise. The win is a contract Tab can explain and inspect.
