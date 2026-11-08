# Lesson: a clear promise needs a fitting way to try it

> **FOR TAB:** Discovery/acquisition study, 2026-11-08. This asks how people decide to try a game before learning or returning to it. Shapez is the main case, with a historical Veloren counterexample about expectations. No marketing was posted, no one was contacted and no ads, accounts, analytics or game changes were made. SOP is last-one-standing on collapsing pillars; its current presentation, audience and conversion are not established here. [Study path](TEACH_BACK_PATH.md).

## The different question

An enjoyable game can still be hard to describe or hard for the right person to encounter. Equally, a widely clicked description can attract people who do not want the actual game. More exposure, a clearer first action and a reason to return are different problems.

This case connects three things that can be checked separately: **the promise before play, the route to a relevant audience, and the playable sample that makes the promise believable**. It is not a formula for popularity. Source code shows how a sample is bounded, not why someone discovered or bought it.

## 1. Describe an activity and a difference, not a list of content

The current [shapez Steam page](https://store.steampowered.com/app/1318690/shapez/) describes an easy-going factory game about extracting and processing shapes. Its longer description gives verbs: extract, cut, combine, stack, deliver and automate. It also states an exclusion: no enemies, timers or resource limits. That distinguishes it from some of the pressures a factory-game audience may expect.

In Simon Carless's [August 18, 2021 interview/data case](https://newsletter.gamediscover.co/p/deep-dive-how-shapezio-went-from), creator Tobias Springer says he loved Factorio but found it stressful and wanted something more approachable. The account describes his historical pitch as a "Zen Mode" edition of Factorio. That gives a familiar audience a reference point and a reason the alternative exists.

An [independent June 3, 2020 preview](https://www.gamingonlinux.com/2020/06/shapezio-an-open-source-factory-building-sim-about-making-shapes/) by Liam Squires-Hand explains the same difference through manipulating shapes instead of emphasizing defense towers. It identifies a free web demo and reports testing the Linux build. This is evidence that one writer could convey the activity, not a measurement of every visitor's understanding or a proof that the phrase caused sales.

**Interpretation:** a useful promise helps someone answer both "What will I do?" and "Why might this be for me?" An exclusion can clarify fit as much as a feature. The tradeoff is that comparison language relies on knowing the reference game and may create expectations the new game cannot meet. A calm-game promise can also correctly turn away someone seeking combat. That is not automatically a failure.

The current store description and a 2021 account are different dated artifacts. The present wording is not assumed to be the exact launch copy. Nor does a store claim prove every implementation detail.

## 2. A low-friction route was not a cold start

Springer describes releasing a free browser game in May 2020, collecting feedback, and then launching on Steam on June 7. His prior browser games had already given him experience with portals and distribution. The account says the itch.io version arrived alongside the web release and that Steam collected wishlists while awaiting review.

It reports **958 Steam wishlists at launch**, but also an existing web/itch audience and some repeat purchases by people who already liked the game. Reading this as "wishlists do not matter" would erase the earlier audience. Reading it as "publish any free demo and traffic will appear" would erase the creator's prior experience, portal relationships and playable appeal.

The same historical case describes posts in communities around factory/base-building/incremental games, streamer coverage and later sponsored creator videos. These are different routes. A useful explanation is that a recognizable activity could travel through people already interested in that activity. It is not evidence that copying the channel list, posting to a large community or using a famous game's name guarantees permission, attention or results.

**Cost/counterexample:** broad access can bring the wrong audience, support work and public expectations before a project is ready. A desktop browser game's path is not a Roblox acquisition plan. Existing platform discovery, device fit, social play, audience age and how long it takes to reach the promised situation could all change the relevant route. None of those current SOP facts were checked.

## 3. Cheap clicks, purchases and returning players are not interchangeable

The 2021 case includes failures as well as wins. The following are **historical developer-reported figures through the interviewer**, not independently reproduced attribution or current prices:

- Purchased traffic from other .io games: about 8,000 clicks and four purchases. Low click cost did not establish valuable demand.
- YouTube video ads: a reported 9-10% click-to-sale ratio, but around $28 per conversion. A better ratio did not make the campaign worthwhile for that game's price and economics at the time.
- The free web version: Springer attributed roughly 2,500-3,000 monthly unit sales to 100,000-200,000 monthly users. Those are his reported estimates, not a controlled experiment or an equivalent active-player count on Steam.

The article separately discusses sponsored creator coverage that worked for him. Do not flatten a paid playthrough, an ordinary video ad, a community post and platform featuring into one "marketing" bucket. Different audience, presentation and costs can produce different outcomes. The article's explanations of why Steam showed the game more are interpretations, not verified platform algorithm rules.

### A paper evidence ladder

A visit means the page or game was reached. A start means someone tried. Reaching the central situation means the sample actually exposed the promised activity. A purchase is a commercial decision. Understanding the activity and returning later are further questions. A person may do one without the next.

A GitHub star is none of these measurements. Average playtime is not a day-by-day retention curve. A click count does not tell us whether the visitor was a good audience match. Even a sales spike beside a video cannot isolate that video's contribution when discounts, featuring and other coverage overlap.

This is a way to read evidence, **not a proposal to install tracking**. No cohort analysis, paid campaign or collection of player identifiers was performed.

## 4. The repository makes the sample boundary inspectable

The main source is [tobspr-games/shapez.io](https://github.com/tobspr-games/shapez.io), pinned at `8a79de5255fb6756f3a1d26579b1e9bc36e0c811`, commit dated 2026-09-05. This source is later than the 2020 launch and 2021 account. It cannot establish which demo rules caused the historical outcomes. The README now says the repository is no longer actively maintained and points contributors toward a Community Edition. This is a study case, not a new framework recommendation.

### A sample of the actual activity

Selected [levels.js](https://github.com/tobspr-games/shapez.io/blob/8a79de5255fb6756f3a1d26579b1e9bc36e0c811/src/js/game/modes/levels.js) contains separate web-demo, Steam-demo and full-version level lists. The demo lists include shape-delivery goals and rewards for processing tools before an explicit demo-end reward. Its final selector chooses between the lists using the build variant and authenticated web-full-version state.

In selected [regular.js](https://github.com/tobspr-games/shapez.io/blob/8a79de5255fb6756f3a1d26579b1e9bc36e0c811/src/js/game/modes/regular.js), the mode exposes those definitions and uses the restriction manager for freeplay availability. Selected [hub_goals.js](https://github.com/tobspr-games/shapez.io/blob/8a79de5255fb6756f3a1d26579b1e9bc36e0c811/src/js/game/hub_goals.js) defines demo end using unavailable freeplay plus the level-list boundary, and checks it before advancing another goal.

The important design relation is not a particular number of levels: the sample includes a portion of the advertised shape-processing activity, while its completion is a distinct state. A teaser with only unrelated spectacle would supply different evidence about whether someone enjoys the actual game. This trace does not establish how many visitors reach that state or understand it.

### An explicit limitation, not an invisible failure

[RestrictionManager](https://github.com/tobspr-games/shapez.io/blob/8a79de5255fb6756f3a1d26579b1e9bc36e0c811/src/js/core/restriction_manager.js) distinguishes limited and full variants and exposes predicates for saves, settings, upgrades and levels/freeplay. Selected [English text](https://github.com/tobspr-games/shapez.io/blob/8a79de5255fb6756f3a1d26579b1e9bc36e0c811/translations/base-en.yaml) names the demo, end of demo, unavailable features and the full-version offer. Text is evidence of intended explanation, not proof every current user sees it correctly.

[HUDStandaloneAdvantages](https://github.com/tobspr-games/shapez.io/blob/8a79de5255fb6756f3a1d26579b1e9bc36e0c811/src/js/game/hud/parts/standalone_advantages.js) builds an offer with listed benefits, a close action and a save-download action. Its initialization comment explicitly avoids an immediate web popup because that increases clicks needed to get into the game; Steam-demo initialization differs. It also has timed reminders and a final-state close path back to the menu. Selected regular-mode setup attaches this HUD when limited-version marketing is active.

**Interpretation and cost:** the offer explains the difference and supplies a route for saving progress, but reminders also interrupt play. The source supplies no experiment proving that the interval is optimal or the interruptions are welcome. Save-download code and a translation promising continuation do not verify end-to-end import compatibility. No save transfer was tested. These are useful tensions to reason about, not patterns to copy wholesale.

## 5. Sometimes a truthful invitation deliberately limits reach

In a [June 5, 2020 Veloren team interview](https://www.gamingonlinux.com/2020/06/interviewed-veloren-an-upcoming-foss-multiplayer-voxel-rpg/), Forest closes by describing the then-incomplete game as a fancy tech demo, inviting readers to try it while also saying it is reasonable to wait. He says the team wants to avoid a hype train. The interview distinguishes development/contributor interest from a finished-game expectation.

This is a **historical communication stance**, not a claim about Veloren's current readiness or evidence that smaller reach improved its results. It provides a counterweight to "make every message attract more people": an honest invitation can help people select the experience actually available. Overselling may gain a try while setting up disappointment. Over-cautious wording can also deter people who would enjoy an early version. The right boundary depends on the actual build and purpose.

## A paper-only SOP promise check

Do not post this copy or change the game. Treat the known premise as the limit of what can be said without inspecting the current build:

**Candidate A:** "Be the last one standing as pillars collapse."

**Candidate B:** "Loads of items, upgrades and endless fun."

A describes the supplied contest and changing space. B makes unverified content/quality claims and does not explain the situation. A is still only a paper candidate: it is not a verified current title, approved public description or demonstrated acquisition improvement. It says nothing about a particular attack, item, duration, pace or balance.

For a later authorized current-build review, Tab could ask:

1. What moment would show that exact promise without invented rewards, staged opponents or implying an unapproved mode?
2. Can the intended viewer identify the contest from the evidence, or are they responding only to effects and a title?
3. How far is a new player from that promised situation, and does an honest invitation explain any required wait or setup?
4. If people do not try, is the missing evidence reach, audience fit, explanation or access? If people try and leave, what further evidence separates expectation mismatch from learning or return problems?

No footage, playtest, account access or new measurement is authorized by these questions. Keep an already truthful presentation if the evidence supports it. Do not solve an unknown discovery problem with more progression, paid traffic or a new mechanic.

## Explain it back

Compare **promise → audience route → representative try → later decision**. Name which link each source actually supports. Give one counterexample where more clicks would be a worse result, and one reason this browser-to-Steam case may not transfer to a last-one-standing Roblox game.

The lesson is not "use a demo" or "post where Factorio players are." It is to make an honest promise testable by a fitting audience, and to keep outcome measures and causal stories separate.

## Source coverage and rights

Read November 8, 2026: the full 2021 GameDiscoverCo account; current Steam copy; June 2020 independent shapez preview; closing expectation section and surrounding context of the 2020 Veloren team interview; pinned shapez README and GPLv3 license; full RestrictionManager and HUDStandaloneAdvantages; selected English demo/offer/end text; selected levels lists/variant selector, regular-mode HUD setup/definitions/freeplay methods and hub-goal demo-end/advance checks. Other source files downloaded as text were not a full audit.

No source code, art, video or interview text bundle is redistributed here. Original analysis and source links only. No upstream builds/tests, live demo session, purchase or analytics access. Runtime behavior, current deployed variant, end-to-end save transfer, complete licensing of external media and causal growth attribution remain unverified. The [source ledger](STUDY_SOURCES.md) records the scope beside the other studies.
