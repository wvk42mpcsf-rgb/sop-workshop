# Design lab: invent by comparing explanations, not adding features

> **FOR TAB:** Worked paper examples, 2026-11-08. Every SOP situation below is **hypothetical**, not a reported bug, verified player observation or implementation request. No game, data, UI, balance or source package was changed. Existing locks and owner rejects stay in force. [Short study path](TEACH_BACK_PATH.md) · [Source coverage](STUDY_SOURCES.md).

## What this adds to the lessons

The lessons provide patterns. This lab shows how to use them without jumping from a famous game's code to "SOP needs that feature". Start with a question, keep alternative explanations alive, compare the smallest answers, and state what would make your favorite answer wrong.

The innovative step is often a better connection between existing behavior and a player's understanding. A new framework or mechanic is only one possible answer, and often the most expensive one.

## Worked example A: "I pressed it, but what happened?"

### Starting assumption, explicitly not current evidence

Suppose a later approved current-build observation found that a player pressed an **existing action** and could not explain the result. We do not know that this happens in SOP. We also do not know its current feedback, input, eligibility or networking paths.

That uncertainty matters. The sentence "make it feel better" could refer to at least four different problems:

| Possible explanation | What would distinguish it | Wrong fix to avoid |
|---|---|---|
| Player did not discover the intended input | They can explain the goal but cannot identify/use the control | Louder effects after a control they cannot find |
| Request was correctly denied by an existing rule | Current server outcome says no; player cannot explain why | Showing a success effect or weakening eligibility |
| Action succeeded but feedback was hard to notice | Accepted outcome exists; player misses its meaning in context | New mechanics, larger rewards or longer tutorial text |
| Action succeeded and feedback is already clear | Player explains it correctly; the initial concern is not reproduced | Adding clutter to solve an unobserved problem |

These are candidate explanations, not telemetry fields to add or conclusions from one confused moment. A permitted inspection should also separate input/device mistakes, latency and interrupted/cancelled actions rather than assuming them away.

### Bring two source lessons, not a bundle

**Observed source:** Celeste's selected action paths coordinate state/motion and presentation in a known order. Its source and author commentary support the [feel-and-order lesson](LESSON_FEEL_AND_ORDER.md), not a multiplayer global-freeze technique.

**Observed source:** Unciv separates contextual task availability, shown-popup state and completed tasks. Its [onboarding lesson](LESSON_ONBOARDING_AND_RETURN.md) shows why seeing/dismissing instructions is not proof of learning.

**Interpretation:** before increasing feedback intensity, establish whether the player needed to discover an action, understand a denial, or read a successful result. Those are different information problems.

### Compare answers before choosing

**A0. Keep current behavior.** Best answer if the concern is not reproduced, current behavior is clear, or the proposed effect hides more important danger. No new owner, dependency or state is needed.

**A1. Clarify an existing instruction or label.** Candidate only if the input is the barrier. Use current approved controls and terminology. It should explain an available action, not invent an action or imply a result before it exists.

**A2. Clarify an existing outcome signal.** Candidate only if the action result is the barrier. A paper timeline might distinguish intent, pending decision, accepted/denied/cancelled outcome and presentation end. That is a design sketch, not a new protocol or approved UI. Keep current server authority, aim, damage, charges and cooldown rules unchanged.

**A3. Add a cosmetic camera effect.** This is not automatically the strongest answer. It adds ownership, stacking, reduced-motion and device-readability costs. If the player needs a reason for denial, shake may communicate the wrong thing. Reject it when a clearer existing signal would be cheaper or less intrusive.

Do not combine all candidates "to be safe". Each one should solve its own verified barrier. The final answer might use none of them.

### A completed paper decision, under a stated condition

> **If** inspection showed that the input and accepted result were already clear, but an existing denial was not understandable, **then** A3 would be rejected and a bounded A2 clarification could be proposed for owner review. **Until that condition is established**, no candidate is selected. The current game stays unchanged.

That is a useful result because it rules out the tempting but mismatched solution without pretending to know the live game.

**Rejection checks for any later approved trial:** Does it imply success before authority? Obscure pillar positions or opponents? Repeat after cancellation? Duplicate another presentation owner? Depend on an unexplained current rule? Require a locked-system change? If yes, stop and revise or keep current behavior.

## Worked example B: "More depth" versus more things to learn

### Starting assumption, explicitly not current evidence

Suppose someone proposes a new mechanic because the current game "needs more depth". This is a hypothetical design discussion. It does not establish that SOP is shallow, that players are leaving, or that an item/economy/progression change is approved.

First turn the phrase into a question: **what decision would become more interesting, for which player, in which current situation?** If that cannot be answered, a new object is not yet a design argument.

### Compare three source lenses

- [Mindustry](PHILOSOPHY_AND_SUCCESS.md) makes local production connect to defense and larger access goals. The sampled objective/tree source makes dependencies explicit. It does not say SOP should have factories, research, grind or another currency.
- [Shattered Pixel Dungeon](PHILOSOPHY_AND_SUCCESS.md) protects demanding decisions while reducing repeated interaction work. A remembered quickslot is not an extra combat system. Its six-slot/viewport source is not a Roblox layout prescription.
- [OpenTTD](LESSON_LONGEVITY_AND_COMMUNITY.md) states a core identity and acknowledges the cost of optional-feature combinations. Supported add-on boundaries suit that project; they are not an instruction to add a mod API to SOP.

**Interpretation:** depth can come from understandable consequences and counterplay inside an existing promise. More content can also dilute that promise or bury the decisions players already have.

### A paper-only chain to fill from the current build

For one existing, owner-approved action, explain:

**Situation → choice now vs later → opportunity given up → readable result → other player's response → next decision.**

Do not fill the blanks with invented damage, range, rewards, cooldowns or opponent abilities. Use current-build evidence if later review permits it. A missing answer may indicate missing explanation, an observer's lack of knowledge, or a genuine design gap. It does not prove which.

### Compare answers

**B0. Keep current behavior and document its depth.** Appropriate if the chain is already meaningful and understandable. A short explanation can help Tab see what should not be erased by a redesign.

**B1. Clarify existing consequences.** Appropriate to propose if a meaningful tradeoff exists but is hard to read. This is not approval to reveal hidden information, change targeting, redesign UI or expose opponent-private state.

**B2. Propose a bounded interaction inside the current promise.** Only after the missing decision is established and the owner chooses to explore it. Write the benefit and cost before naming a package. Consider counterplay, learnability, server ownership, cleanup and device cost. No concrete new game mechanic is approved by this lab.

**B3. Add a new progression layer or several modes.** Reject as the default response. It adds teaching, balance, compatibility and maintenance questions before demonstrating why the existing decision space cannot support the promise. It may also touch locked data, odds, purchase or round systems. A popular game having a tech tree does not settle those questions.

### A completed paper decision, under a stated condition

> **If** the current action already produces a meaningful timing choice and readable counterplay, **then** "copy Mindustry's progression" is rejected as an unsupported solution. B0 is a valid result. **If** the decision exists but its consequence is unclear, B1 is a smaller hypothesis to investigate. Neither result depends on another repository download.

## A creativity filter that does not kill ideas

Keep a promising idea as a **question**, with a clear boundary, rather than presenting it as the next task:

- Weak: "Popular games have more progression. Add progression."
- Better: "Which current choice would gain a meaningful consequence, and could we express it without changing the economy?"
- Weak: "Celeste uses freeze, so use freeze."
- Better: "Which confirmed event needs emphasis, and can existing cosmetic feedback communicate it without pausing shared simulation?"
- Weak: "Users skipped the tutorial, so force them to read it."
- Better: "Were instructions relevant, actionable and recoverable, and does the current interface already teach the action more naturally?"

These are original synthesis questions, not quotations from the authors or evidence of player preferences.

## Return one decision, not a checklist of features

A useful return to the owner/Tab should fit this structure:

**What is known:** current build/date and observed behavior, including what already works. If unavailable, write "unknown".

**What is only proposed:** one precise question and competing explanations.

**Source connection:** exact lesson/path and what it cannot establish.

**Options compared:** include no change and the smallest answer; name the cost of each, not just the benefit.

**Decision boundary:** what evidence would favor one answer and what would make you reject it.

**Permission boundary:** locked systems, current owner decisions and any further approval needed. A research note is never permission to implement.

**Next smallest step:** a permitted read, paper explanation, owner question or separately approved trial. Do not silently turn it into a build queue.

## Evidence scope

This is original synthesis of the already published [feel](LESSON_FEEL_AND_ORDER.md), [onboarding](LESSON_ONBOARDING_AND_RETURN.md), [philosophy](PHILOSOPHY_AND_SUCCESS.md) and [longevity](LESSON_LONGEVITY_AND_COMMUNITY.md) studies. Those lessons carry pinned primary sources, author-vs-interpretation labels and review limits. This lab introduces no new external factual findings, current SOP observations, success metric, test result or verified benefit. No source/game/assets were run or copied into SOP.
