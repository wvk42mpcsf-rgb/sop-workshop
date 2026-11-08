# Lesson: teach the next useful action, and let people learn again

> **FOR TAB:** Unciv source-and-feedback study, 2026-11-08. Read-only learning about discovery, tutorial timing, returning players and limited screen space. No UI, data, game or tutorial implementation was changed. [Short study path](TEACH_BACK_PATH.md).

## The question this answers

A game can contain enough help and still leave someone unable to act. A player who understands the objective may not know the control. A returning player may have dismissed the explanation years ago. A hint may be correct but cover the thing it explains.

Unciv offers concrete evidence for all of those design questions: historical user reports, a repository discussion about contextual tasks, a sampled current implementation and separate in-game reference material. It is an Android/desktop strategy game built with LibGDX, not a real-time Roblox round game. The lesson is not to reproduce its interface or turn structure.

No download, review or retention measure here establishes that these tutorial choices caused audience growth. This case is about a **testable barrier to learning**, not another popularity story.

## 1. "Help exists" is different from "I can use it"

In [issue #1295](https://github.com/yairm210/Unciv/issues/1295), dated November 2019, a user reports getting lost after the welcome tutorial and not knowing where to restart or find beginner information. A maintainer points to the in-game Civilopedia. In a separate [September 2020 community thread](https://www.reddit.com/r/Unciv/comments/im32bn/turn_back_on_the_walkthrough_tutorial/), a returning player distinguishes explanations of concepts from the concrete sequence of controls needed to do something.

Those are individual, historical accounts. They establish that **those people reported those problems**, not that every newcomer had them or that the current game still does. They suggest two useful observation questions:

- Can a player describe what they want to do but fail to find the next action?
- Can they find reference text but still not translate it into action?

For SOP, watch the current build before proposing another panel. If a player knows the goal but cannot locate a control, a longer explanation of the goal may add work without removing the barrier. If they can operate the control but do not understand its consequence, a button highlight alone may not help.

## 2. Separate contextual tasks from reference explanations

At revision `92915aeca560c1d51d04f74ee579bfff295ca620`, [Events.json](https://github.com/yairm210/Unciv/blob/92915aeca560c1d51d04f74ee579bfff295ca620/android/assets/jsons/Civ%20V%20-%20Gods%20%26%20Kings/Events.json) gives the floating tasks conditions and short action sequences.

Examples in the first seven task entries read:

- Move-unit instruction is available when a unit exists and unavailable after that tutorial is complete.
- Found-city instruction needs a settler, rather than asking for an action without its required piece.
- Pick-technology instruction depends on the found-city tutorial being complete.
- Pass-turn instruction has an early-turn limit.

The [task table's getCurrentTask](https://github.com/yairm210/Unciv/blob/92915aeca560c1d51d04f74ee579bfff295ca620/core/src/com/unciv/ui/screens/worldscreen/TutorialTaskTable.kt) checks tutorial enablement and defeated state, then selects the first available floating event. It also recognizes a trade-route completion condition. That sampled code makes **eligibility, ordering and completion** different things.

The [Tutorials.json opening](https://github.com/yairm210/Unciv/blob/92915aeca560c1d51d04f74ee579bfff295ca620/android/assets/jsons/Tutorials.json) separately keeps an optional introduction and a longer new-game explanation as Civilopedia material. A source comment says the latter was moved because players considered it too much text; that is an author-maintained comment, not a measured usability result. The [README](https://github.com/yairm210/Unciv/blob/92915aeca560c1d51d04f74ee579bfff295ca620/README.md) points people to the in-game tutorial reference.

**Interpretation:** use a short contextual prompt for what is actionable now and an accessible reference for why/how it works in more detail. Do not squeeze the whole design manual into every hint.

**Tradeoffs:** first-available selection can keep attention focused, but priority/content order deserves review. A long-lived task can crowd out another. Conditions can prevent impossible instructions, but stale or overly narrow conditions can hide needed help. More conditional logic also creates more states to test. The sample is not a universal optimal hint scheduler.

## 3. Dismissing text is not demonstrating understanding

The sampled [BaseScreen.displayTutorial](https://github.com/yairm210/Unciv/blob/92915aeca560c1d51d04f74ee579bfff295ca620/core/src/com/unciv/ui/screens/basescreen/BaseScreen.kt) returns if tutorials are disabled, already shown, blocked by autoplay, or fail an optional condition. It then asks the [TutorialController](https://github.com/yairm210/Unciv/blob/92915aeca560c1d51d04f74ee579bfff295ca620/core/src/com/unciv/ui/screens/basescreen/TutorialController.kt) to queue one. The controller avoids showing multiple tutorial dialogs at once, steps through the text, and records that tutorial as shown after its close sequence finishes.

That is **exposure/dismissal state**, not proof the player performed or understood the action. Floating task completion has a separate state/path: the sampled [GameSettings tutorial fields and addCompletedTutorialTask](https://github.com/yairm210/Unciv/blob/92915aeca560c1d51d04f74ee579bfff295ca620/core/src/com/unciv/models/metadata/GameSettings.kt) around lines 55-58 and 246-250 expose that distinction. These two notions should not silently become one "tutorial complete" metric.

**SOP paper trace:** distinguish "hint offered", "hint dismissed", "action attempted", "valid action accepted" and "player can explain the outcome". Some are UI states, some are authoritative gameplay states and one requires observation or a question. Do not create persistent fields or analytics merely because this list exists. Current data-layer locks remain unchanged.

A game can also intentionally allow people to skip. Mandatory instruction is not always better instruction, especially for experienced players or urgent real-time play.

## 4. Returning players need a recovery path

[Issue #8366](https://github.com/yairm210/Unciv/issues/8366), from January 2023 and subsequently closed, requested a way to replay tutorials. The issue links a reset-button change. That history alone would not prove the present UI.

The sampled current [DisplayTab.addResetTutorials](https://github.com/yairm210/Unciv/blob/92915aeca560c1d51d04f74ee579bfff295ca620/core/src/com/unciv/ui/popups/options/DisplayTab.kt) supplies a reset action with a confirmation. Its callback clears both shown-tutorial and completed-task sets, changes the button label and removes its listeners. Nearby code has a separate show-tutorials toggle. The distinction matters: showing tutorials again and forgetting which were completed are not the same operation.

This source supports the existence of that UI callback at the sampled revision, not a runtime test of persistence, every screen or every modded task. It also prevents repeating the 2023 report as an unresolved current bug.

**Conditional transfer:** if SOP already has instructions, can a returning player reach them without a new account, losing progress, or asking a friend? Investigate that first. A replayable help route is a possible answer, not an approved addition or a reason to clear real player data.

## 5. Help competes with play for space and attention

In [discussion #11690](https://github.com/yairm210/Unciv/issues/11690), opened in June 2024, a contributor describes floating-task limitations, portrait-layout awkwardness and interference from popup tutorials. This is a historical proposal/discussion, not the exact current implementation or a user-population survey.

The sampled current [TutorialTaskTable](https://github.com/yairm210/Unciv/blob/92915aeca560c1d51d04f74ee579bfff295ca620/core/src/com/unciv/ui/screens/worldscreen/TutorialTaskTable.kt) addresses concrete constraints:

- A click collapses the task card to an icon and back.
- Width takes the flanking button groups into account. When the available strip becomes too narrow to read, it deliberately prefers a wider card with some overlap rather than a column of single words.
- Height considers bottom widgets that overlap its horizontal span; long content uses scrolling instead of growing without limit.
- Content/width identity limits rebuilding. The click handler is installed once, with a comment explaining that repeated registration would stack toggles. This is a source-maintenance detail with visible interaction consequences, not an onboarding-growth mechanism.

**Tradeoff:** the code explicitly does not promise zero overlap at every size. A readable compromise, collapse behavior and scrolling still need actual device testing. A strategy-game task card can tolerate a different cost from a real-time survival game's controls or sight lines.

**SOP check:** any later approved hint must be checked with the current phone layout, input method, active gameplay, existing HUD, reduced-motion needs and urgent feedback. Test the most cramped real case, not only a clean desktop screenshot. No new GUI framework is implied.

## A small innovation exercise, not a feature backlog

Work with one action that the current game already supports. Do this on paper or in a separately approved mockup, without changing the game.

1. **Current evidence:** write what a player tried, what they believed and where they stopped. If there is no observed barrier, keep current behavior.
2. **Instruction contract:** write one sentence with the player's immediate goal and the existing action that advances it. Avoid invented controls, rewards or mechanics.
3. **Eligibility:** specify when the instruction is actually usable and when it should not interrupt play. Do not claim a current condition is missing without checking.
4. **Proof boundary:** state whether it ends on dismissal, a valid action, or an observed understanding check. Do not call a close button learning.
5. **Recovery:** write how someone who skips, returns later or changes input method can find help again.
6. **Alternative:** compare a prompt with changing an existing label, feedback or affordance. The smallest answer may be no tutorial at all.
7. **Reject condition:** name what would make the proposed help worse: obstructed controls, repeated interruption, misleading timing, new state complexity or no observed benefit.

This exercise can produce a useful idea without a new library, another progression system or an engagement trick. A later trial still needs the owner, current-build checks and the appropriate permissions.

## What this does not establish

- That Unciv's onboarding is universally good or caused its audience size.
- That historical complaints are unresolved today or representative of all users.
- That a tutorial shown/dismissed means comprehension, retention or satisfaction.
- That SOP needs this feature, or that data, UI, control, purchase or round-system changes are approved.
- That code licenses clear media rights or permit copying Firaxis assets. No source, screenshots, art or text assets from the game were redistributed here.

## Coverage and rights

Sampled commit `92915aeca560c1d51d04f74ee579bfff295ca620`, dated 2026-11-08 in GitHub metadata. Fully read TutorialController.kt, TutorialTaskTable.kt, TutorialTrigger.kt and the small ruleset Tutorial.kt. Read selected BaseScreen tutorial gate, DisplayTab enable/reset regions, GameSettings tutorial fields/completion method, first seven Events.json tasks and opening Tutorials.json sections. README/license scope and the linked historical reports/discussion were read. Downloaded files outside those regions were not fully reviewed. No build, tests or game was run; event-condition engine, all completion call sites, translations and persistence are not audited.

README states source MPL-2.0 except noted exceptions, with mixed separately credited media licenses. LICENSE was retrieved. This packet contains original analysis and links only, not repackaged game code or assets. Repository legal commentary is not a legal clearance for SOP.
