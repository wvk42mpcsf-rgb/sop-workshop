# Game Design Library for Tab

Added by [Instinct] for Nguyen on 2026-11-08. Private repo. This is a **study library**: distilled techniques from well-known Roblox and game-design videos, organized so Tab (or anyone working here) can learn each topic and see how it maps to Survive On Pillars (SOP).

**Nothing here is a game change.** Every application in `07-SOP-APPLICATIONS.md` is a recommendation only. The owner approves what goes into SOP, and the locked systems and rejected-ideas lists in `INSTINCT/09-DESIGN-PHILOSOPHY.md` still win over anything written here.

## Where this came from

Nguyen sent this TikTok and asked for its method to be followed: ["Make Claude Learn Game Design (10/10 method)" by @momentumcash](https://www.tiktok.com/@momentumcash/video/7705619523206106399) (20 s, posted 2026-11-08). His exact words in the video:

> "Tell your Claude agent to research GitHub for the best repos to study YouTube videos, then have it study the top 20 videos on Roblox development and game design, then player retention, then gameplay loops, then UI design, then monetization, then what makes a game fun, then have it identify the best techniques and figure out how to apply them to your Roblox game."

What was actually done, step by step:

1. **Tooling research** - GitHub repos for pulling YouTube transcripts/captions are listed in `SOURCES.md` (section "Tools for studying videos"). They are documented for reference only; none were installed or run here, per repo rules on unvetted code.
2. **Video study** - 15 videos across the six topics were actually read (full caption transcripts, working copies only - transcripts are *not* committed here for copyright reasons). The corpus table is below. Three planned videos could not be transcribed (YouTube bot-wall for datacenter fetches) and are listed as gaps in `SOURCES.md`.
3. **Distillation** - each topic file lists the techniques with their source. Claims are labeled: **[creator]** = what the video says (their experience, not proven fact), **[docs]** = Roblox's own documentation, **[instinct]** = my judgment applying it.
4. **Application** - `07-SOP-APPLICATIONS.md` maps the strongest techniques onto SOP's real, current state (verified against `INSTINCT/00-START-HERE.md`, `02-GAME-OVERVIEW.md`, `09-DESIGN-PHILOSOPHY.md`, `10-ROADMAP.md` at v635). Existing features are named as existing; nothing is pitched as missing without checking.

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
| 14 | Retention (docs) | Retention analytics | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/analytics/retention |
| 15 | UI (docs) | UI and UX design | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/game-design/ui-ux-design |
| 16 | Design (docs) | Design for Roblox | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/game-design/design-for-roblox |

## Index

- [01-ROBLOX-DEV-AND-DESIGN.md](01-ROBLOX-DEV-AND-DESIGN.md) - how successful solo Roblox devs actually build: prototyping, playtesting, launch, iteration
- [02-PLAYER-RETENTION.md](02-PLAYER-RETENTION.md) - D1/D7 retention, onboarding, update cadence, LiveOps
- [03-GAMEPLAY-LOOPS.md](03-GAMEPLAY-LOOPS.md) - core loops, positive/negative feedback loops, snowball control
- [04-UI-DESIGN.md](04-UI-DESIGN.md) - concrete Luau UI technique: UDim2, anchor points, scaling across devices
- [05-MONETIZATION.md](05-MONETIZATION.md) - economy design, sources/sinks, cohorts, fair monetization
- [06-WHAT-MAKES-A-GAME-FUN.md](06-WHAT-MAKES-A-GAME-FUN.md) - game feel, juice, pacing, mystery, challenge
- [07-SOP-APPLICATIONS.md](07-SOP-APPLICATIONS.md) - the point of the library: ranked recommendations for SOP, filtered for the owner's taste
- [SOURCES.md](SOURCES.md) - full citations, rights notes, tooling repos, study gaps
