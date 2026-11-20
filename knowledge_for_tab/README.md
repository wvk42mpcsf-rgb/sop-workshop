# Game Design Library for Tab

> **FOR TAB:** SOP resource-library reference. Check its status, source and license terms, current project state, and owner approval before acting; this page alone does not approve running or importing anything.

Added by [Instinct] for Nguyen on 2026-11-08. Private repo. This is a **study library**: distilled techniques from well-known Roblox and game-design videos, organized so Tab (or anyone working here) can learn each topic and see how it maps to Survive On Pillars (SOP).

**Nothing here is a game change.** Every application in `07-SOP-APPLICATIONS.md` is a recommendation only. The owner approves what goes into SOP, and the locked systems and rejected-ideas lists in `INSTINCT/09-DESIGN-PHILOSOPHY.md` still win over anything written here.

## Where this came from

Nguyen sent this TikTok and asked for its method to be followed: ["Make Claude Learn Game Design (10/10 method)" by @momentumcash](https://www.tiktok.com/@momentumcash/video/7705619523206106399) (20 s, posted 2026-11-08). His exact words in the video:

> "Tell your Claude agent to research GitHub for the best repos to study YouTube videos, then have it study the top 20 videos on Roblox development and game design, then player retention, then gameplay loops, then UI design, then monetization, then what makes a game fun, then have it identify the best techniques and figure out how to apply them to your Roblox game."

What was actually done, step by step:

1. **Tooling research** - GitHub repos for pulling YouTube transcripts/captions are listed in `SOURCES.md` (section "Tools for studying videos"). They are documented for reference only; none were installed or run here, per repo rules on unvetted code.
2. **Video study** - 20 videos across the six topics were actually read (full caption transcripts, working copies only - transcripts are *not* committed here for copyright reasons), plus 3 Roblox Creator Docs as supplements. The corpus table is below. **Coverage:** all 20 were studied from full caption transcripts; the 7 videos whose teaching is frame-dependent were also visually spot-checked at their exact teaching moments in a browser (marked **[visual-verified]** in the topic files). One video (Sequelitis) is age-gated and stayed transcript-only; the rest are talking-head/data content where the captions carry the teaching. Exact per-video accounting is in `SOURCES.md`. Three more candidate videos could not be transcribed (mirror/bot-wall limits) and are listed as gaps in `SOURCES.md`.
3. **Distillation** - each topic file lists the techniques with their source. Claims are labeled: **[creator]** = what the video says (their experience, not proven fact), **[docs]** = Roblox's own documentation, **[instinct]** = my judgment applying it.
4. **Application** - `07-SOP-APPLICATIONS.md` maps the strongest techniques onto SOP as of the **v635 repo snapshot, 2026-11-02** (`INSTINCT/00-START-HERE.md`, `02-GAME-OVERVIEW.md`, `09-DESIGN-PHILOSOPHY.md`, `10-ROADMAP.md`) - the live game is newer (v747 on 2026-11-06), so every "SOP has X" means "the v635 snapshot had X" and must be re-checked before acting.

## How to use this library (Tab)

1. Read the topic file for whatever you are working on (e.g. UI work -> `04-UI-DESIGN.md`).
2. Treat each technique as a pattern to reason with, not a rule. The source link is on every section - watch the video when a technique matters to your task.
3. Before proposing anything for SOP, check `07-SOP-APPLICATIONS.md` first (it already filters for the owner's taste and the rejected-ideas list), then the philosophy page.
4. Labels matter: a **[creator]** claim is one developer's experience. Numbers like "3% CTR is good" are that creator's benchmarks, not guarantees.

## Corpus (what was studied)

| # | Topic | Video | Channel | Link |
|---|---|---|---|---|
| 1 | Roblox dev & design | How I Designed My Most Successful Game | Simple Games | https://www.youtube.com/watch?v=dMpcKopx61o |
| 2 | Roblox dev & design | I Made a Successful Roblox Game to Prove It's Not Luck | (solo dev, "Dodger" game) | https://www.youtube.com/watch?v=RIWPfMJyVhQ |
| 3 | Roblox dev & design | Don't Make a Roblox Game Before Watching This | (beginner guide) | https://www.youtube.com/watch?v=9GgAGcTZr_Q |
| 4 | Roblox dev & design | How to Make Your Roblox Game BLOW UP | (algorithm/metrics) | https://www.youtube.com/watch?v=SjSWCIGN5PM |
| 5 | Retention | The Retention Playbook: Turning Players into Fans - RDC 2025 panel (Jailbreak, Bee Swarm, Evade, Gunfight Arena devs) | Roblox | https://www.youtube.com/watch?v=YgyfcMfxQcI |
| 6 | Retention / Fun | How to Keep Players Engaged (Without Being Evil) | Game Maker's Toolkit | https://www.youtube.com/watch?v=hbzGO_Qonu0 |
| 7 | Gameplay loops | How Games Use Feedback Loops | Game Maker's Toolkit | https://www.youtube.com/watch?v=H4kbJObhcHw |
| 8 | UI design | Roblox UI Tutorial: Clean GUI Menu in Luau | (tutorial) | https://www.youtube.com/watch?v=BJea3LJJWww |
| 9 | UI design | How To Scale UI Across Devices In Roblox Studio | (tutorial) | https://www.youtube.com/watch?v=1B46XsUvi2E |
| 10 | Monetization | Design a Fun and Sustainable Game Economy - RDC 2019 | Roblox | https://www.youtube.com/watch?v=OSgIQSLRwtQ |
| 11 | Monetization | How I Made $10M Robux in 30 Days | (solo dev) | https://www.youtube.com/watch?v=xqHXDYbuF2w |
| 12 | Fun | Secrets of Game Feel and Juice | Game Maker's Toolkit | https://www.youtube.com/watch?v=216_5nu4aVQ |
| 13 | Fun | What Makes a Game Feel Mysterious? | Game Maker's Toolkit | https://www.youtube.com/watch?v=ilnq1ZNmhoM |
| 14 | Retention | What are retention metrics on Roblox? | Roblox (official) | https://www.youtube.com/watch?v=LpAU6TheAZ4 |
| 15 | Gameplay loops | What are loops in game design? | Game Design with Michael (verified on the video page) | https://www.youtube.com/watch?v=PMj8Q4ViKzs |
| 16 | Gameplay loops | What We Can Learn From DOOM | Game Maker's Toolkit | https://www.youtube.com/watch?v=yuOObGjCA7Q |
| 17 | UI design | The Power of Video Game HUDs | Game Maker's Toolkit | https://www.youtube.com/watch?v=4Bv45aPMGyI |
| 18 | Onboarding/design | Can we Improve Tutorials for Complex Games? | Game Maker's Toolkit | https://www.youtube.com/watch?v=-GV814cWiAw |
| 19 | Design/feel | Sequelitis - Mega Man Classic vs. Mega Man X | Egoraptor | https://www.youtube.com/watch?v=8FpigqfcvlM |
| 20 | Roblox dev & design | How I made a FRONT PAGE game in 30 Days! | (solo dev) | https://www.youtube.com/watch?v=4-ge-E9WvM4 |
| D1 | Retention (docs) | Retention analytics | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/analytics/retention |
| D2 | UI (docs) | UI and UX design | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/game-design/ui-ux-design |
| D3 | Design (docs) | Design for Roblox | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/game-design/design-for-roblox |

## Version snapshot warning

Everything labeled "verified in repo" was checked against the **sop-workshop repo snapshot at v635 (2026-11-02)**. The live private test place was at **v747 as of 2026-11-06** (owner's own publish) and may be newer now. The repo is therefore *older* than the game: treat every "SOP currently has X" as "SOP had X at v635", and every recommendation as conditional on re-checking the current game. Nothing here claims a feature is missing from the current game.

## Repository implementation studies

The [source-grounded repository study path](../free_models_for_tab/REPOSITORY_STUDIES.md) adds three code-based lessons to the video/design library: Celeste for feel and ordered behavior, GDQuest for state boundaries and scope, and WCS for ability lifetimes. It includes pinned source paths, why the designs differ, counterexamples and paper exercises for current SOP. The [full-game philosophy comparison](../free_models_for_tab/PHILOSOPHY_AND_SUCCESS.md) adds Shattered Pixel Dungeon and Mindustry, separating audience evidence from design interpretation and source facts. The [short teach-back path](../free_models_for_tab/TEACH_BACK_PATH.md) helps Tab choose one lesson without making a reading backlog, and the [OpenTTD longevity case](../free_models_for_tab/LESSON_LONGEVITY_AND_COMMUNITY.md) studies core identity, community requests and evidence quality. Read [coverage and limits](../free_models_for_tab/STUDY_SOURCES.md) before treating a source as a template. No game, dependency or framework was run/imported.

## Index

- [01-ROBLOX-DEV-AND-DESIGN.md](01-ROBLOX-DEV-AND-DESIGN.md) - how successful solo Roblox devs actually build: prototyping, playtesting, launch, iteration
- [02-PLAYER-RETENTION.md](02-PLAYER-RETENTION.md) - D1/D7 retention, onboarding, update cadence, LiveOps
- [03-GAMEPLAY-LOOPS.md](03-GAMEPLAY-LOOPS.md) - core loops, positive/negative feedback loops, snowball control
- [04-UI-DESIGN.md](04-UI-DESIGN.md) - concrete Luau UI technique: UDim2, anchor points, scaling across devices
- [05-MONETIZATION.md](05-MONETIZATION.md) - economy design, sources/sinks, cohorts, fair monetization
- [06-WHAT-MAKES-A-GAME-FUN.md](06-WHAT-MAKES-A-GAME-FUN.md) - game feel, juice, pacing, mystery, challenge
- [07-SOP-APPLICATIONS.md](07-SOP-APPLICATIONS.md) - the point of the library: ranked recommendations for SOP, filtered for the owner's taste
- [08-PERFORMANCE-AND-DEVICES.md](08-PERFORMANCE-AND-DEVICES.md) - frame rate, memory and load time: Roblox's own optimization docs distilled, with an SOP audit checklist (added in the second pass, 2026-11-08; docs-grounded, not part of the video corpus)
- [09-MEASURE-AND-PLAYTEST.md](09-MEASURE-AND-PLAYTEST.md) - instrumenting SOP with Roblox analytics events and running real playtests; includes the fresh-eyes log template (added in the second pass, 2026-11-08)
- [SOURCES.md](SOURCES.md) - full citations, rights notes, tooling repos, study gaps
