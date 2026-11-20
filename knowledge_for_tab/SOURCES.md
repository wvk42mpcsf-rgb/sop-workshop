# Sources, rights, tooling, and study gaps

> **FOR TAB:** SOP resource-library reference. Check its status, source and license terms, current project state, and owner approval before acting; this page alone does not approve running or importing anything.

## Citations

All videos were studied from their full caption transcripts on 2026-11-08. Claims in this library are paraphrases with topic labels, not quotations; the videos remain the source of truth.

| Video / doc | Channel / author | URL | Used in |
|---|---|---|---|
| How I Designed My Most Successful Game | Simple Games | https://www.youtube.com/watch?v=dMpcKopx61o | 01 |
| I Made a Successful Roblox Game to Prove It's Not Luck | solo dev (game: "Dodger") | https://www.youtube.com/watch?v=RIWPfMJyVhQ | 01, 02, 03 |
| Don't Make a Roblox Game Before Watching This | beginner guide (channel name not verified) | https://www.youtube.com/watch?v=9GgAGcTZr_Q | 01, 02, 04, 05 |
| How to Make Your Roblox Game BLOW UP | channel name not verified | https://www.youtube.com/watch?v=SjSWCIGN5PM | 01, 02, 05 |
| The Retention Playbook: Turning Players into Fans - RDC 2025 | Roblox (panel: devs of Jailbreak, Bee Swarm Simulator, Evade, Gunfight Arena) | https://www.youtube.com/watch?v=YgyfcMfxQcI | 01, 02 |
| How to Keep Players Engaged (Without Being Evil) | Game Maker's Toolkit | https://www.youtube.com/watch?v=hbzGO_Qonu0 | 02, 03, 06 |
| How Games Use Feedback Loops | Game Maker's Toolkit | https://www.youtube.com/watch?v=H4kbJObhcHw | 03 |
| Roblox UI Tutorial: Clean GUI Menu in Luau | Generalist Programmer (verified on the video page) | https://www.youtube.com/watch?v=BJea3LJJWww | 04 |
| How To Scale UI Across Devices In Roblox Studio | tutorial (channel name not verified) | https://www.youtube.com/watch?v=1B46XsUvi2E | 04 |
| Design a Fun and Sustainable Game Economy - RDC 2019 | Roblox (DevRel systems designer) | https://www.youtube.com/watch?v=OSgIQSLRwtQ | 01, 05 |
| How I Made $10M Robux in 30 Days | solo dev (channel name not verified) | https://www.youtube.com/watch?v=xqHXDYbuF2w | 02, 05 |
| Secrets of Game Feel and Juice | Game Maker's Toolkit | https://www.youtube.com/watch?v=216_5nu4aVQ | 06 |
| What Makes a Game Feel Mysterious? | Game Maker's Toolkit | https://www.youtube.com/watch?v=ilnq1ZNmhoM | 06 |
| What are retention metrics on Roblox? | Roblox (official) | https://www.youtube.com/watch?v=LpAU6TheAZ4 | 02 |
| What are loops in game design? | Game Design with Michael (verified on the video page) | https://www.youtube.com/watch?v=PMj8Q4ViKzs | 03 |
| What We Can Learn From DOOM | Game Maker's Toolkit | https://www.youtube.com/watch?v=yuOObGjCA7Q | 03, 06 |
| The Power of Video Game HUDs | Game Maker's Toolkit | https://www.youtube.com/watch?v=4Bv45aPMGyI | 04 |
| Can we Improve Tutorials for Complex Games? | Game Maker's Toolkit | https://www.youtube.com/watch?v=-GV814cWiAw | 01 |
| Sequelitis - Mega Man Classic vs. Mega Man X | Egoraptor | https://www.youtube.com/watch?v=8FpigqfcvlM | 01 |
| How I made a FRONT PAGE game in 30 Days! | solo dev | https://www.youtube.com/watch?v=4-ge-E9WvM4 | 01, 02 |
| Retention (analytics) | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/analytics/retention | 02 |
| UI and UX design | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/game-design/ui-ux-design | 04 |
| Design for Roblox | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/game-design/design-for-roblox | 02 |
| Source of the method itself: "Make Claude Learn Game Design (10/10 method)" | @momentumcash (TikTok) | https://www.tiktok.com/@momentumcash/video/7705619523206106399 | README |

## Rights

- Full transcripts were used as local working copies only and are **not committed** to this repo (copyright: each video's creator).
- Everything committed here is paraphrased technique with attribution and links. If a creator objects to even that, remove the section and link only.
- Roblox Creator Docs: public documentation; links preferred over copies.

## Tools for studying videos (research step 1 - reference only)

Found by searching GitHub for YouTube-transcript tooling. **None were installed or run here** (repo rule: nothing unvetted gets executed). Substantive read of each, so Tab can pick deliberately when the owner wants this workflow repeated:

| Repo | What it is | Notes |
|---|---|---|
| [`jdepoix/youtube-transcript-api`](https://github.com/jdepoix/youtube-transcript-api) | Python lib for fetching a video's caption track | The standard, minimal tool: one dependency-light library, returns timestamped caption segments as data, no download of the video itself. Best fit for "read 20 videos" because it is text-only, fast, and scriptable. Risk: YouTube rate-limits/blocks datacenter IPs (we hit that wall this run even without it), so from a server it needs pacing or proxies; from a normal home connection it usually just works. No audio fallback - if a video has no captions it returns nothing. |
| [`yt-dlp/yt-dlp`](https://github.com/yt-dlp/yt-dlp) | General video tool; `--write-auto-subs` pulls captions | The Swiss-army knife: huge, very actively maintained, survives YouTube changes fastest. Pulls auto-captions like the lib above, and can also download audio for offline transcription when captions are missing - the one option here that covers uncaptioned videos. Cost: heavier, and full downloads are exactly what triggers bot walls hardest. Use caption-only mode first. |
| [`jkawamoto/mcp-youtube-transcript`](https://github.com/jkawamoto/mcp-youtube-transcript) | MCP server giving an LLM agent transcript access | This is how "Claude studies YouTube" setups like the TikTok's are usually wired: the agent gets a transcript-fetch tool natively. Wraps the same caption APIs underneath, so it inherits the same caption-exists and IP-block limits. Right choice if the study loop should live inside the agent; overkill for a one-off batch a script could do. |
| [`s13r-io/youtube-studynotes`](https://github.com/s13r-io/youtube-studynotes) | Turns videos into study notes | Small project, few stars - vet before trusting; note quality depends on its prompts and you cannot see its evidence the way you can with raw transcripts. Our preference: fetch raw transcripts yourself and write your own notes, which is what this library is. |

What was actually used this run: transcript-mirror websites read through a web fetcher (no code execution), plus the Roblox Creator Docs fetched directly. Datacenter YouTube fetches hit a bot wall.

**Coverage label:** all 20 videos were studied from full caption transcripts. Exact accounting: **7 of 20 are transcript + visual** - material frames inspected in a browser at the exact teaching moments: BJea3LJJWww (the four-step clean-GUI build card), 1B46XsUvi2E (Studio device-emulation + scale/offset conversion tooling), 216_5nu4aVQ (Luftrausers impact-juice demo), PMj8Q4ViKzs (Hidden Folks GDC feedback clip), yuOObGjCA7Q (the damage/speed enemy quadrant chart), 4Bv45aPMGyI (Dead Space diegetic UI, Peggle aim line, Into the Breach attack web), -GV814cWiAw (Troy progressive UI, Three Kingdoms experience-level onboarding choice). **12 of 20 are transcript-only by nature** - dMpcKopx61o, RIWPfMJyVhQ, 9GgAGcTZr_Q, SjSWCIGN5PM, YgyfcMfxQcI, hbzGO_Qonu0, H4kbJObhcHw, OSgIQSLRwtQ, xqHXDYbuF2w, ilnq1ZNmhoM, LpAU6TheAZ4, 4-ge-E9WvM4: talking-head, panel and data content where the captions carry the teaching. **1 of 20 is a genuine visual gap** - 8FpigqfcvlM (Sequelitis): age-gated on YouTube and the research session is signed out, so frames could not be inspected. This library does not claim all 20 were watched; visual verification is limited to the 7 listed. Concrete UI steps from any transcript-only video should be re-verified by watching before copying them into Studio.

## Study gaps (not yet covered)

Remaining candidates that could not be transcribed this run (mirror rate limits / bot walls; retried several times). Good next additions if the owner wants the library deepened:

- Finding Success with your LiveOps Strategy - RDC 2024: https://www.youtube.com/watch?v=DxrLfwsfV1I (retention/liveops)
- The Design Behind Half-Life 2's Invisible Tutorial - GMTK: https://www.youtube.com/watch?v=MMggqenxuZc (onboarding/design)
- Performance-related RDC talk (candidate): https://www.youtube.com/watch?v=cWDNVvOh4o0 (Roblox dev)

## Second pass (2026-11-08): performance, measurement, libraries

Docs 08 (performance) and 09 (measurement/playtest) are grounded in documentation and guides, not the video corpus:

| Source | URL | Used in |
|---|---|---|
| Improve performance - Roblox Creator Docs | https://create.roblox.com/docs/performance-optimization/improve | 08 |
| Identify performance issues - Roblox Creator Docs | https://create.roblox.com/docs/performance-optimization/identify | 08 |
| Design for performance - Roblox Creator Docs | https://create.roblox.com/docs/performance-optimization/design | 08 |
| Instance streaming - Roblox Creator Docs | https://create.roblox.com/docs/workspace/streaming | 08 |
| Event types - Roblox Creator Docs | https://create.roblox.com/docs/production/analytics/event-types | 09 |
| Custom events - Roblox Creator Docs | https://create.roblox.com/docs/production/analytics/custom-events | 09 |
| Funnel events - Roblox Creator Docs | https://create.roblox.com/docs/production/analytics/funnel-events | 09 |
| AnalyticsService reference - Roblox Creator Docs | https://create.roblox.com/docs/reference/engine/classes/AnalyticsService | 09 |
| Studio testing modes - Roblox Creator Docs | https://create.roblox.com/docs/studio/testing-modes | 09 |
| How to playtest your Roblox game with real players - BloxTest (2026-10-21; itself cites Roblox's beta-testing guide and the DevForum Experience Betas post, so its Experience-Betas claim is secondhand) | https://bloxtest.com/guides/how-to-playtest-a-roblox-game | 09 |

All fetched 2026-11-08. `free_models_for_tab/GITHUB_LIBRARIES.md` facts (stars, licenses, push dates) were verified against the GitHub API the same day; a canonical GitHub repo for FastCast was not found or verified, and its license is unverified - see that entry.

## Open follow-ups

1. **Visual pass (done):** frames verified for all visual-teaching videos except Sequelitis (age-gated; would need a signed-in YouTube session). See Coverage label.
2. **Deeper corpus:** the video's exact phrasing ("study the top 20 videos on Roblox development and game design, then player retention, then ...") does not settle whether it means 20 total or 20 per topic; this library covers 20 total across the six topics plus 3 docs. Scaling toward per-topic depth is straightforward with the tools table above.
3. **Re-verify against the live game:** repo facts here are the v635 snapshot (2026-11-02); the live private place was v747 on 2026-11-06. Before acting on any proposal, re-check the current game.
