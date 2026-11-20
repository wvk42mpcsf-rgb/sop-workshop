# Repository-study evidence and limits

> **FOR TAB:** Evidence ledger for [the learning set](REPOSITORY_STUDIES.md), checked 2026-11-08. Source reading only. No game, upstream tests, package manager, build hooks or external developer tools were executed. This is not a ranking by stars or a framework-adoption audit.

## Revision pinning

Public GitHub repository/commit/tree metadata was read, then selected files were fetched from those exact revisions as text. Important source pages were also fetched as readable pages to verify their identities and links. This avoids mixing a current tutorial with an unidentified historical source file. It does not prove upstream authorship beyond the observed repository, security, compatibility or reproducible builds.

| Repository | Observed selected revision | Commit date returned by GitHub | Code license read | Use here |
|---|---|---|---|---|
| [NoelFB/Celeste](https://github.com/NoelFB/Celeste) | `1b0ce45c75e05649ae91b44a8bb6b196684e4352` | 2021-08-05 | MIT; README excludes commercial game/assets | Commentary and selected player-code regions |
| [gdquest-demos/godot-platformer-2d](https://github.com/gdquest-demos/godot-platformer-2d/) | `0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef` | 2021-02-23 | MIT | Educational scope and selected state/character/hook files |
| [wad4444/WCS](https://github.com/wad4444/wcs) | `091a53e2e82be74fa8792f1023dab73d650ff597` | 2025-11-12 | MIT | Skill lifetime, holdable variant, selected character/status behavior and docs/tests |

Old commit dates are deliberate context, not a claim these projects have current engine compatibility, active support or no newer releases elsewhere. WCS is studied at the returned repository revision; release packaging/generated Luau equivalence was not checked. Celeste and GDQuest are valuable historical teaching material, not automatically current platform recipes.

## Claim-to-source map

### Celeste: order, intent and the cost of splitting behavior

- [Repository README](https://github.com/NoelFB/Celeste): learning excerpt and explicit commercial-asset license boundary. Read in full.
- [Authors' Player commentary](https://github.com/NoelFB/Celeste/blob/1b0ce45c75e05649ae91b44a8bb6b196684e4352/Source/Player/Readme.md): intentional sequential player logic, shared components, animation/cutscene refactor regrets, context-specific testing choices. Read in full. These are author explanations, not this study's guesses about their motives.
- [Player.cs](https://github.com/NoelFB/Celeste/blob/1b0ce45c75e05649ae91b44a8bb6b196684e4352/Source/Player/Player.cs): constants 20-135; registration 305-348; timer update 690-760; Jump around 1659-1692; NormalUpdate around 2784-3016; dash begin/update/coroutine around 3442-3632. Selected regions were read; not the whole file. Jump-grace constant, consume/reset behavior, variable jump and staged dash feedback support the lesson.
- PICO-8 README was read to distinguish Classic from commercial-game excerpts. Classic.cs was downloaded as text but **not fully studied** and no design claim relies on a full review of it. No claim that either source folder is a complete standalone game.

### GDQuest: explicit states and bounded educational scope

- [Pinned README.org](https://github.com/gdquest-demos/godot-platformer-2d/blob/0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef/README.org): mission, education before breadth, control quality and small scope. Read in full. Its old build instructions were treated as data, not followed.
- [StateMachine.gd](https://github.com/gdquest-demos/godot-platformer-2d/blob/0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef/game/src/Main/StateMachine/StateMachine.gd): callback forwarding and exit/assignment/enter transition order. Read in full.
- [State.gd](https://github.com/gdquest-demos/godot-platformer-2d/blob/0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef/game/src/Main/StateMachine/State.gd): parent lookup, interface and explicit parent-delegation comment. Read in full.
- [Move.gd](https://github.com/gdquest-demos/godot-platformer-2d/blob/0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef/game/src/Player/States/Move.gd): shared movement and matching signal connect/disconnect ownership. Read in full, along with Player.gd, Idle.gd, Run.gd, Air.gd, Skin.gd and Hook.gd/Aim.gd/Fire.gd at the same revision.
- [Stagger.gd](https://github.com/gdquest-demos/godot-platformer-2d/blob/0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef/game/src/Player/States/Stagger.gd): timer/yield/transition path prompts an async ownership question. Read in full. No reproduced stale callback or complete scene-lifetime audit claimed.
- Other AI states, level systems, scene resources, native heatmap extension and engine internals were not fully reviewed. No Godot build or import.

### WCS: an ability's lifecycle, not a promise of safe combat

- [skill.ts](https://github.com/wad4444/WCS/blob/091a53e2e82be74fa8792f1023dab73d650ff597/src/source/skill.ts): lines 1-420 and 480-642 read, including two cleanup lifetimes, Start policy gates, ordinary callback completion/End, thread cancellation, Destroy, cooldown and state replication hooks. Metadata/damage helper middle section and registration tail were not fully studied. No claim all skill code was audited.
- [holdableSkill.ts](https://github.com/wad4444/WCS/blob/091a53e2e82be74fa8792f1023dab73d650ff597/src/source/holdableSkill.ts): read in full. Separate hold timer, callback and end behavior support the ordinary-vs-holdable contrast.
- [character.ts](https://github.com/wad4444/WCS/blob/091a53e2e82be74fa8792f1023dab73d650ff597/src/source/character.ts): selected damage/status subscription region around 280-340 and property application 765-823 read, plus ownership searches. Not the full character class. Initial 160 lines of statusEffect.ts read for data/ownership shape, not its full behavior.
- [Skill tests](https://github.com/wad4444/WCS/blob/091a53e2e82be74fa8792f1023dab73d650ff597/src/tests/skill.spec.ts): read in full as examples of contract questions. No tests executed; presence of a test does not prove it passes or covers networking races.
- [Replication tutorial](https://github.com/wad4444/WCS/blob/091a53e2e82be74fa8792f1023dab73d650ff597/docs/docs/tutorial/skills/replication-explained.md): server-start/request distinction. Read in full, along with same-revision behavior, ability-state, holdable, client/server setup and argument-validation tutorials.
- [Humanoid-data tutorial](https://github.com/wad4444/WCS/blob/091a53e2e82be74fa8792f1023dab73d650ff597/docs/docs/tutorial/statuses/humanoid-data.md): intended Set/Increment/priority semantics. Read in full and compared with sampled calculateAppliedProps. Documentation intent is not silently substituted for implementation; mixed ordering/ties remain questions, not verified outcomes.
- [Author's Roblox forum thread](https://devforum.roblox.com/t/25-wcs-a-combat-system-framework/2843521): community-facing positioning and tutorial context. It is not independent proof of safety, performance or suitability. The source, not promotional claims, supports the lesson.
- Networking handlers/serializer, all dependencies, generated release artifacts, mobile integration and SOP compatibility remain unverified. No WCS source copied into SOP.

## Quick source-trace routine

Use this when explaining a lesson, rather than browsing an entire repository:

1. Open the lesson's pinned file and find its named method/data entry. Line ranges are navigation aids, not proof of complete-file review.
2. Read the call/condition before the claimed behavior and the completion/cleanup after it. If either is outside sampled coverage, keep it an open question.
3. Record separately what the implementation shows, what an author says, and what this library infers.
4. Read the explicit gaps before transferring a pattern. A successful file fetch is not a verified behavior, security audit or runtime test.

A 2026-11-08 source-trail check re-fetched the **34 unique pinned file URLs** that existed across the seven substantive lesson files and this ledger before the citation additions below. All were retrievable as UTF-8 text and byte-matched the corresponding local source files used for the studies. This checks file identity, not every claim, all external articles, moving repository homepages, UI layout, engine behavior or source authorship. The later added links were separately opened and read.

Citation improvements from that pass:

- Mindustry's [Control.java](https://github.com/Anuken/Mindustry/blob/1a22b880576d2f8f97550280f76bfdd0d0069543/core/src/mindustry/core/Control.java): named UnlockEvent/SectorCaptureEvent handlers around 160-180 and requirement-checking around 349-357, now linked in the philosophy lesson rather than only named in coverage prose.
- GDQuest's [Fire.gd](https://github.com/gdquest-demos/godot-platformer-2d/blob/0ea6cb6056dceeba4b1eeca73bddd9e037e0a7ef/game/src/Player/Hook/States/Fire.gd): bounded enter/cooldown callback, now linked at the claim. Stagger's timer question also links directly to its pinned file.
- Unciv's [GameSettings.kt](https://github.com/yairm210/Unciv/blob/92915aeca560c1d51d04f74ee579bfff295ca620/core/src/com/unciv/models/metadata/GameSettings.kt): selected tutorial fields and completion method now directly linked for the shown-vs-task distinction; the rest of the settings class is not thereby reviewed.

These are source-navigation improvements, not newly discovered game features or evidence that SOP requires them.

## Cross-checking the ideas

Robert Nystrom's [State chapter](https://gameprogrammingpatterns.com/state.html) was checked for invalid boolean combinations, entry/exit, concurrent dimensions and hierarchy. Relevant sections of [Event Queue](https://gameprogrammingpatterns.com/event-queue.html) were checked for delayed-world-state and complexity tradeoffs. These are explanatory sources, not evidence that SOP needs a global event bus. No book text/code bundle was republished.

This set combines actual implementation, author decision commentary/tutorials and community context. There is no independent benchmark of these three against all alternatives. "Best" here means the selected set is especially useful for the stated learning questions, with evidence and limits exposed.

## What is interpretation rather than source fact?

The proposed SOP exercises, lesson order, selection criteria and transfer questions are authored analysis. No source establishes that current SOP has a weak action, conflicting statuses or poor state organization. Those hypotheses must be checked against Tab's current build. No retention/revenue/performance increase is predicted.

## What would change the recommendation?

- Current SOP already has clear lifecycle/order/presentation ownership: explain and preserve it, rather than replacing it.
- A proposed adaptation touches a locked system: keep it as a study exercise until separately authorized.
- A source revision/license changes: re-read the affected source and preserve the existing audience/credits before copying anything.
- A trial would require new uploads, external dependencies or controller/data/round migration: treat it as a different proposal, not a consequence of reading this set.

## Follow-up: rounds and reset

[LESSON_ROUNDS_AND_RESET.md](LESSON_ROUNDS_AND_RESET.md) adds two deliberately contrasting sources. Repository metadata and selected pinned files were fetched as text; important file-page identities were also checked. No builds, tests or multiplayer session.

- **boardgame.io**, revision `47adef2b46e375999931209ba7b41e9654c506e1`, commit dated 2026-10-26, MIT license read. [Phase tutorial](https://github.com/boardgameio/boardgame.io/blob/47adef2b46e375999931209ba7b41e9654c506e1/docs/documentation/phases.md) read in full. [flow.ts](https://github.com/boardgameio/boardgame.io/blob/47adef2b46e375999931209ba7b41e9654c506e1/src/core/flow.ts) read at 1-165, 199-480, 483-598 and 690-770, supporting selection, processing priority, transition order, stale-turn check and phase-loop detection. Hook-order tests around 2280-2455 in flow.test.ts read as specifications, not executed. Reducer, server/master, storage, all plugins and full tests were not audited. Turn-based JavaScript is not a physical Roblox simulation replacement.
- **godotengine/godot-demo-projects**, revision `b761b4cd5718a7118f2c95eb55f181d0a5f004f1`, commit dated 2026-10-08, root MIT license read. In multiplayer_bomber, README, gamestate.gd, lobby.gd, player_spawner.gd, bomb_spawner.gd, score.gd, player.gd and bomb.gd read in full. [Gamestate](https://github.com/godotengine/godot-demo-projects/blob/b761b4cd5718a7118f2c95eb55f181d0a5f004f1/networking/multiplayer_bomber/gamestate.gd), [player](https://github.com/godotengine/godot-demo-projects/blob/b761b4cd5718a7118f2c95eb55f181d0a5f004f1/networking/multiplayer_bomber/player.gd) and [score](https://github.com/godotengine/godot-demo-projects/blob/b761b4cd5718a7118f2c95eb55f181d0a5f004f1/networking/multiplayer_bomber/score.gd) support the lesson. Scene resources, input/control implementation, rock behavior, all replication settings and engine internals were not fully studied. No production networking/security claim or source/media redistribution.

The comparison is authored analysis. It does not establish SOP's current round states, reset flaws, exploit resistance or need for a new controller.

## Full-game philosophy and success

[PHILOSOPHY_AND_SUCCESS.md](PHILOSOPHY_AND_SUCCESS.md) includes its own claim-to-source links, exact revisions/coverage and dated outcome-evidence table. Shattered Pixel Dungeon's historical developer-reported downloads/sales are not current active players; Mindustry's observed Steam English/recent review categories are not sales. Author rationale and source implementation are separated from success hypotheses. Both repositories are GPL-3.0 and remain reading/link-only, not redistributed with the earlier MIT packets. No tests/builds/games executed.

## Longevity/community and navigation synthesis

[OpenTTD lesson](LESSON_LONGEVITY_AND_COMMUNITY.md) includes pinned paths/coverage and historical audience/survey measures with denominators and opt-in caveats. Reading-only GPLv2 core with third-party exceptions, no code or data collection copied. [Teach-back path](TEACH_BACK_PATH.md) is original synthesis/navigation across the studies, not additional experimental evidence or an implementation backlog.

## Onboarding and returning-player discovery

[Unciv lesson](LESSON_ONBOARDING_AND_RETURN.md) carries exact revision/paths/coverage, historical report dates, present-source reconciliation and rights. MPL-2.0 source with exceptions and separately credited media; original notes/links only. Community reports are individual experiences, not current population-level evidence or a growth-causation result.

## Signals, viewers and attention

[OpenRA beacon lesson](LESSON_SIGNALS_AND_AUDIENCES.md) carries revision/paths/coverage. Full four-file beacon/order/radar trace plus sampled relationship/draw consumers; official guide, dated release explanation and historical request. Presentation policy is not a transmission/security guarantee. GPL3-or-later source remains links/analysis only. No team mode or spectator feature is assumed for last-one-standing SOP.

## Competitive choices and commitment

[Wesnoth lesson](LESSON_COMPETITIVE_CHOICES.md) carries selected source regions, historical creator reasoning, official strategy/help and independent positive/critical interpretations. It studies reply categories, spatial commitment and alignment/time interaction, not chance tuning or current SOP balance. GPL2-or-later code/media boundaries preserved; original analysis/links only.

## Discovery, audience fit and representative samples

[Shapez discovery/promise lesson](LESSON_DISCOVERY_AND_PROMISE.md) compares the August 2021 creator interview/data account, current Steam copy, independent June 2020 preview, pinned later demo restrictions/goals/HUD/text and historical Veloren expectation-setting. Historical reports are not audited attribution, present source is not the launch build, clicks/purchases/returns are distinct and no current SOP audience defect is established. Exact revision and selected coverage are in the lesson. GPLv3 source remains links/original analysis only; no demo execution, save-transfer test, telemetry, outreach or advertising.

## Generated situations and access contracts

[Shattered generation lesson](LESSON_GENERATED_SITUATIONS.md) uses three dated creator posts plus selected RegularPainter, Room, RegularLevel and full Graph at the existing Shattered pin. Coverage is explicit in the lesson. Historical visible-path intent is reconciled with current secrets-level and later intro overrides, not repeated as an unconditional guarantee. No full generator audit, seeded output, fairness test, chance tuning or SOP generator proposal. Source headers GPLv3-or-later; original explanation/links only.


## Overnight item / visual / displacement workbench

[Overnight route](OVERNIGHT_FOR_TAB.md) starts from the owner's November8 reports, not a reproduced current-code diagnosis. [Aiming](AIMING_CONTRACT.md) preserves confirmed world-space preview preferences and sources coordinate/query contracts. [Knockback](KNOCKBACK_CONTRACT.md) adds official assembly/impulse/ownership semantics and a concrete mass-counting issue in the pinned Ic35k reference, not SOP. [Truth sheet](ONE_ITEM_TRUTH_SHEET.md) is an original later-review template, not passed testing.

[Visual fit studies](VISUAL_FIT_STUDIES.md) records official Riot explanations, historical Supercell changes, a GDC overview, historical Nani player debate and independent Pratt critique. Four source images were privately inspected; imagery/assets are linked, not redistributed. Its original semantic SVG is a conceptual illustration with arbitrary geometry, not a gameplay screenshot, trajectory prescription or selected art direction. Embedded source videos were not fully reviewed.

[Displacement and decisions](LESSON_DISPLACEMENT_AND_DECISIONS.md) studies Teeworlds at `5d682733e482950f686663c129adc4b751c8d790` (July12 2025 returned metadata): selected character.cpp FireWeapon/HandleWeapons and TakeDamage; gamecontext.cpp CreateDamage/CreateHammerHit/CreateExplosion; full short projectile.cpp; a later selected client ProcessEvents / DamageIndicator / HammerHit trace and full short server eventhandler.cpp separate swing/contact/damage cues from presentation capacity/audience gates. Source pins, ranges, license distinctions, historical reviews/forums and the 2013 parameter-change commit are in the lesson. It distinguishes contact, displacement, health change, death and hit-dependent timing. Separate force parameters still share an integer-damage execution gate in the sampled explosion path. No tests, client prediction/security audit, full controller/config trace or source/media copy.

All overnight material is original explanation, links, worksheets or conceptual illustration for Tab. No code, game, protected systems, source archive, visibility or merge changes.


## Preview geometry continuation, November 8, 2026

- [Beam API](https://create.roblox.com/docs/reference/engine/classes/Beam.md) and [Beams guide](https://create.roblox.com/docs/effects/beams), Roblox Creator Hub, fetched November 8: cubic control-point definitions, attachment-X directions, ribbon projection in 3D, FaceCamera and straight-segment resolution. Primary API/tutorial sources. No claim that beam geometry is collision or that it matches SOP.
- [Pinned Teeworlds gamecore.h](https://github.com/teeworlds/teeworlds/blob/5d682733e482950f686663c129adc4b751c8d790/src/game/gamecore.h), CalcPos lines 87-94, and the already-pinned server projectile GetPos/Tick/FillInfo regions: speed-scaled time, curvature term, weapon-dependent tuning, time origin and segment collision. Primary source reading only. Source equation is not reused as SOP physics.
- [Preview geometry lab](PREVIEW_GEOMETRY_LAB.md), [original Python](preview_geometry_lab.py), [recorded synthetic output](PREVIEW_GEOMETRY_RESULT.json): our own constant-acceleration derivation and unitless fixtures. 984 sampled comparisons, endpoint/zero-acceleration/zero-initial-velocity, Euler-order/step-size, equal-time chord midpoint and time-mismatch checks ran offline. These validate only the authored fixtures, not Roblox rendering/collision, upstream simulation or current game code. No third-party code executed.


## Recovery and next-attempt continuation, November 8, 2026

- [Tool API](https://create.roblox.com/docs/reference/engine/classes/Tool.md), official Roblox, fetched November 8: Enabled activation/deactivation suppression, ManualActivationOnly, equipped requirement for activation methods, missing-handle event caveat, invisibility sample connecting release and unequip. Selected property/event/sample regions read. The Superjump prose reverses the Enabled values relative to its displayed code; the clinic explicitly records the discrepancy instead of copying it as a rule. No sample executed.
- [Scheduler guide](https://create.roblox.com/docs/en-us/scripting/scheduler.md), official Roblox, fetched November 8: task.delay resumes after the duration on a Heartbeat and actual delay varies. This supports a delayed-completion lifetime question, not a claim about existing SOP scheduler code.
- [In-game tools](https://create.roblox.com/docs/en-us/players/tools.md), official Roblox, fetched November 8: input event overview read as tutorial context. Broad tutorial wording about client-side events is not used to diagnose current replication behavior. Current consumer/call context remains to be checked.
- The clinic overlap trace is original and deliberately fictional. It demonstrates distinct presentation, eligibility and accepted-consequence lifetimes, not an observed stale-write bug or selected cooldown policy. No new framework, instrumentation or current-game test is implied.


## Real-time bot/challenge contrast, November 8, 2026

- [id Software Quake III ai_dmq3.c](https://github.com/id-Software/Quake-III-Arena/blob/dbe4ddb10315479fc00086f08e25d968b4b43c49/code/game/ai_dmq3.c), pinned repository revision dbe4ddb10315479fc00086f08e25d968b4b43c49, commit date2012-01-31: selected BotWantsToRetreat2268-2313, BotAttackMove2631-2760, BotAimAtEnemy3299-3455, BotCheckAttack3555-3655 read as source. Distinct attack movement, aim/prediction, reaction/fire gates and objective/disengagement. Not a complete bot profile or engine/difficulty test. ai_main.c and ai_dmq3.h downloaded, not studied for claims.
- Pinned [README](https://github.com/id-Software/Quake-III-Arena/blob/dbe4ddb10315479fc00086f08e25d968b4b43c49/README.txt) and [COPYING](https://github.com/id-Software/Quake-III-Arena/blob/dbe4ddb10315479fc00086f08e25d968b4b43c49/COPYING.txt) read in full. GPLv2/source exceptions, old-build caveat. No game/source/media redistribution or execution.
- [OpenArena community personality guide](https://openarena.fandom.com/wiki/Bot/Personality_file), read as a discovery/terminology source, not verified values for the different pinned Quake revision. [June2019 OpenArena discussion](https://openarena.ws/board/index.php?topic=5458.0), historical player opinions about ledge movement/retreat and human-like behavior, with disagreement retained. Not population evidence, current behavior verification or SOP diagnosis.
- Original paper contrast and later observation rubric are in the competitive-choice lesson. No bot values, win rates, balancing, current game audit or human session tested.


## Spatial-query contract continuation, November 9, 2026

- [WorldRoot API](https://create.roblox.com/docs/reference/engine/classes/WorldRoot.md), [RaycastParams](https://create.roblox.com/docs/reference/engine/datatypes/RaycastParams.md), [OverlapParams](https://create.roblox.com/docs/reference/engine/datatypes/OverlapParams.md), official current reference fetchedNov9: initial-intersection exclusion, swept travel distance vs contact position, occupied-volume vs bounds queries, eligibility/filter policy, Margin/SizeGradient/Tolerance and BruteForceAllSlow warning. API read, no engine call or installed-runtime availability test.
- [January2024 generalized-shapecast announcement](https://devforum.roblox.com/t/introducing-generalized-shapecasts/2804272), historical release context, contrasts then-future margin/override with current fetched reference. [September2025 IncludeInitialInstances request](https://devforum.roblox.com/t/new-raycastparams-parameter-includeinitialinstances/3966520), feature request and community discussion only, not evidence of an implemented API.
- Original close-range thought experiment in reliability clinic is fictional; no current query choice, duplicate application defect, radius tuning or policy recommendation is asserted for SOP.


## Visual meaning without optional motion, November 9, 2026

- [Roblox accessibility guide](https://create.roblox.com/docs/production/publishing/accessibility), [GuiService reference](https://create.roblox.com/docs/reference/engine/classes/GuiService.md), [original settings announcement](https://devforum.roblox.com/t/introducing-accessibility-settings/2723187), official, fetchedNov9: redundant color/symbol and audio/visual communication; UI reduced-motion/transparency preferences. Guide publicly recommends properties marked hidden on API page, so actual runtime access remains a later check, not assumed verified. Guide examples are UI, not automatic world/camera-effect management.
- [Celeste1.4 changelog](https://maddymakesgamesinc.itch.io/celeste/devlog/237097/v1400-changelog), primary historical patch note:50% screenshake option/default. [January2018 Steam discussion](https://steamcommunity.com/app/504230/discussions/0/1692659769951781925/), player motion-sickness requests/replies, not prevalence/medical evidence. No numeric transfer or source-code setting trace asserted.
- Visual-fit continuation contains original low-motion semantic-baseline directions and fictional comparison, no SOP render/runtime/comfort/accessibility test. Existing camera-shaker source review reused only within its documented scope.


## November 9 continuation: aiming and time-contract distinctions

Existing AIMING_CONTRACT section deepened, not a networking implementation. Fetched/read current Roblox [server authority model](https://create.roblox.com/docs/en-us/projects/server-authority.md) in full: configured-model scope, prediction/rollback/resimulation, setup dependencies, incomplete Tool support and effect correction. Re-read [Detect hits](https://create.roblox.com/docs/en-us/tutorials/curriculums/gameplay-scripting/detect-hits.md) and [client-server boundary](https://create.roblox.com/docs/en-us/scripting/security/client-server-boundary.md), emphasizing instant/physical checks and static-obstruction example limits. Historical [Source Multiplayer Networking, September 2020 archive](https://web.archive.org/web/20200910022723/developer.valvesoftware.com/wiki/Source_Multiplayer_Networking): prediction/interpolation/lag-compensation sections, represented time, cover paradox and precision limits; Source-specific values not transferred. Read [Yahn Bernier's protocol paper, third-party PDF mirror](https://www.gamedevs.org/uploads/latency-compensation-in-client-server-protocols.pdf), especially interpolation, lag compensation, design implications and projectile footnote. Historical primary explanation, not current Roblox guidance. Read [September 2024 Roblox discussion](https://devforum.roblox.com/t/how-do-i-fix-latency-with-my-gun-system/3159842) as community evidence of uncertainty/self-correction, not a validated recipe.

Authored synthesis separates local prediction, remote interpolation and historical hit validation; fictional event-order comparison for attacker/victim; changing-cover/target-state policy boundary; narrow later observation questions. No code/media copied, constants adopted, network/physics/game tests, timestamps/logging installed or authority/Tool migration recommended. No current SOP temporal policy identified. Other searched framework advertising was not adopted or treated as production-readiness evidence.


## November 9 continuation: contact-event versus overlap contract

Read [Roblox collision guide](https://create.roblox.com/docs/workspace/collisions.md) contact events, repeated-event/debounce sample and surrounding filtering context; [BasePart reference](https://create.roblox.com/docs/reference/engine/classes/BasePart.md) Anchored, CanTouch, CanCollide, CanQuery and CFrame properties; [Workspace reference](https://create.roblox.com/docs/reference/engine/classes/Workspace.md) TouchesUseCollisionGroups property. Official documentation fetched November 9. The separate collision-summary API visible in the guide was not selected or tested as a replacement. HTML method anchors lacked substantive method descriptions in fetched text; no GetTouchingParts behavior claim rests on them.

Deepened existing item clinic: physical contact events vs explicit transform/overlap, both-part touch eligibility, listener disconnection, group-policy gate, repeated part contacts vs gameplay target, shared debounce scope and fictional two-target tradeoff. No SOP use of Touched established, no event/property/game tests or implementation, no sample copied/executed. Source examples support API/scope reasoning, not current-item diagnosis or security clearance.
