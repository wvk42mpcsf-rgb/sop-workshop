# Lesson: a long-lived game needs a stable promise, not endless features

> **FOR TAB:** OpenTTD case study, checked 2026-11-08. Game philosophy, community process and one concrete measurement path. Reading only; no game/source execution, community contact or player-data collection. This is not permission to change SOP's systems, release process or analytics. [Study map](REPOSITORY_STUDIES.md).

## Why this case adds something different

[OpenTTD](https://www.openttd.org/about) has a long public history, explicit project goals and a repository that shows how its contributors make decisions. It is useful for understanding how a game can support different play styles without making every preference a permanent change to the core.

That is a different lesson from Celeste's ordered player code, WCS's ability lifetime, or Mindustry's progression graph. A game can be healthy because it keeps a recognizable experience maintainable and understandable over years, not because every update adds a new mechanic.

This is a design interpretation. It is not a controlled explanation of OpenTTD's audience size.

## Evidence for longevity, carefully scoped

- The project's [20th-birthday history](https://www.openttd.org/news/2024/03/06/happy-birthday), dated 2024-03-06, recounts its public release in March 2004, community contributions, ports, add-ons and yearly major releases since 2008. This is a project participant's account, not independent attribution of which activity caused growth.
- The [2024 infrastructure/survey article](https://www.openttd.org/news/2024/03/16/survey-https-infra) reports almost two million unique Steam installations over the preceding three years and concurrent-player growth from roughly 600 to roughly 1,000. Those are **historical developer-reported platform measures**, not current active-player counts, total lifetime players or proof of a retention rate.
- The same article reports substantial wiki use, especially tutorials. That is a reason to care about learning support, but visits do not prove understanding or identify every visitor as an active player.
- A [2026 distribution update](https://www.openttd.org/news/2026/03/19/steam-changes-update) describes changes for new Steam/GOG access while retaining free downloads from the website. Therefore the 2024 "free on Steam" context must not be repeated as a current universal distribution fact. No purchase or account action is part of this study.

The case has historical audience evidence and an ongoing public development process. It does not expose a guaranteed formula for making SOP popular.

## 1. Protect what players came for

Read the pinned [CONTRIBUTING.md project-goals section](https://github.com/OpenTTD/OpenTTD/blob/5b268c46676c62ce7063db2f5d36773d48bea38b/CONTRIBUTING.md). It names fidelity to Transport Tycoon Deluxe gameplay, UI improvement, supported content APIs and a relatively stable core. Altering the base gameplay is not the preferred route.

It then names different interests: model-railway building, economic challenge, transport efficiency, competitive goals, fine control and automation. Its answer is not to choose one player caricature and erase the rest. It keeps a shared core and prefers add-on boundaries for many extensions.

The document also explains a real cost: optional features created complicated corner cases, and new features must coexist with existing features. A toggle is not free. Every combination can become another behavior to understand and support.

**Teaching point:** a design identity is useful when it helps say "not in this core", not only when it generates more ideas.

**Conditional SOP exercise:** define the current game's central promise and name one attractive feature that would dilute it or require too many unrelated systems. Use the owner's actual taste, rejects and current build. Do not add mod APIs, game modes or settings to imitate OpenTTD. The lesson is a boundary decision, not a platform migration.

## 2. Permit legitimate experimentation, explain its risks

The same goals section favors allowing actions that do not violate basic rules while warning about potentially poor decisions. Its example is starting a vehicle without orders: the player may have a self-imposed challenge in mind, so the game can warn without forbidding every unconventional strategy.

This is **not** an excuse to accept malformed client data, illegal actions, cheating, unsafe purchases or griefing. Server authority and the game's actual rules still define what is possible. The distinction is between a *legal but strategically questionable choice* and an invalid request.

**SOP question:** when current players make an unexpected but legal play, is that part of the fun or genuinely outside the rules? Does feedback explain the risk without removing agency? Answer from actual play, not from a hypothetical exploit or the assumption that every mistake needs a new restriction.

## 3. Community feedback is not a vote to implement everything

The project's [development diary](https://www.openttd.org/news/2024/03/09/how-its-made) explains human review, project-goal checks, testing, beta/feature-freeze/release-candidate stages and maintenance releases. The pinned [review guide](https://github.com/OpenTTD/OpenTTD/blob/5b268c46676c62ce7063db2f5d36773d48bea38b/REVIEWING.md) separates:

1. Does it work as described?
2. Is the code suitable and maintainable?
3. Does the change fit the project's goals?

A technically correct feature can fail the third question. A great idea can fail the first two. Reviews can contribute to one part without pretending expertise in every part. The guide discourages feature creep and requests actionable feedback.

Its [proposal template](https://github.com/OpenTTD/OpenTTD/blob/5b268c46676c62ce7063db2f5d36773d48bea38b/.github/PULL_REQUEST_TEMPLATE.md) asks for motivation/problem, intended audience, description and limitations. That is a useful structure for teaching Tab to distinguish "this sounds cool" from a change with a reason to exist.

**SOP transfer:** write a proposal that says who benefits, what current problem exists, what is deliberately excluded and what could break. This does not create a task, approve a merge, recruit collaborators or contact a community. Existing SOP approval and locked-system rules are unchanged.

A volunteer project's process is not automatically the right release cadence for a Roblox team. Borrow the distinction between experiment, review and stable release, not every ceremony.

## 4. Replace "most players do this" with a defined question

The 2024 survey article describes disagreement where people asserted that 90% of players shared their preferred style. The project introduced an opt-in survey of game settings to replace some guesses with evidence.

Its [2024 Q4 version-14 summary](https://survey.openttd.org/summaries/2024/q4/14) explicitly explains the denominator: settings are weighted by **seconds played**, not by how many people or games selected an option. It also warns that willing survey participants may not represent the whole audience. The page reports 558,692 hours across 184,969 submitted games, averaging 3.02 hours per game for that summary. These are not unique users, D1 retention or proof that a setting makes people stay.

**Teaching point:** a percentage without a denominator and sampling rule is not a design answer. Long-game weighting answers a different question from player weighting. Opt-in evidence is still useful if its limitations stay attached.

**SOP paper exercise:** before proposing measurement, write:

- What decision are we trying to make?
- Would a fresh-player observation, a question or a metric answer it better?
- What is the denominator: players, sessions, rounds, actions or time?
- Which people/events would be missing from the sample?
- What evidence would contradict our favorite explanation?

Do not collect real player data, add telemetry or change the data layer for this exercise. Any later measurement needs separate permission and the proper privacy/data review.

## 5. The source shows a consent gate, not a blanket privacy guarantee

Read [network_survey.cpp](https://github.com/OpenTTD/OpenTTD/blob/5b268c46676c62ce7063db2f5d36773d48bea38b/src/network/network_survey.cpp) at the sampled revision.

The transmission path checks whether survey participation is explicitly Yes and returns without transmission otherwise. Payload creation is a distinct method; it groups session, build/configuration and game information. A preview mode formats the payload for reading. The optional blocking transmission path has a bounded wait rather than an unlimited stall.

That source trace connects a declared opt-in philosophy to a concrete control point. It is **not** a full privacy/security audit: every settings table, operating-system-specific collector, server, retention policy, consent UI and transmission call site was not reviewed. Do not infer anonymous/no-sensitive-data guarantees from one gate or from the word "survey".

The transferable lesson is procedural: define the question, minimize what is needed, make participation/behavior understandable and validate the actual path. Copying this collector or its fields into SOP is outside scope and would not answer SOP-specific questions automatically.

## A compact comparison with the other full-game studies

| Case | Stable promise | Pressure it manages | Useful boundary |
|---|---|---|---|
| Shattered Pixel Dungeon | Demanding, learnable traditional roguelike | More item complexity vs usable interface | Remove repeated interaction work without erasing meaningful risk |
| Mindustry | Connected production, defense and expansion decisions | Large content graph vs understandable progress | Make prerequisites and outcomes explainable |
| OpenTTD | Recognizable transport sandbox/challenge with varied play styles | Community requests and feature combinations vs a stable core | Keep core goals explicit; distinguish preference, evidence and approved change |

These are interpretations of selected evidence, not a league table or a claim that one system caused an audience. All three also benefit from history, distribution, community work and other factors not isolated here.

## Teach it back before adding something

Explain one current SOP proposal using four sentences:

1. "The player experience we are protecting is ___."
2. "This idea addresses the observed problem ___, not merely a request for more features."
3. "We would keep ___ unchanged, and the main tradeoff is ___."
4. "We would reject the idea if ___, even if the code worked."

If those sentences are empty, the useful next step is investigation, not a new framework. If they are clear and show no problem, keeping current behavior is a valid result.

## Source coverage and rights

OpenTTD revision `5b268c46676c62ce7063db2f5d36773d48bea38b`, commit dated 2026-11-08, was selected from GitHub metadata. Read full REVIEWING.md, PR template, network_survey.cpp/h and the relevant project-goals/feature-request portions of CONTRIBUTING.md; selected survey.cpp settings serialization around 105-183 was read. Other downloaded collector source was not fully studied. The public articles/summary above were fetched, not inferred from search highlights.

The README/COPYING identify GPL version 2 with separately licensed third-party exceptions; GitHub's metadata said NOASSERTION, so the actual files, not that shorthand, establish the stated code-license scope. No source/assets/dependencies were redistributed or run. No broad rights, networking, privacy or SOP-compatibility verdict.
