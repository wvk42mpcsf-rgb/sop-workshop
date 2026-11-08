# Sources, rights, tooling, and study gaps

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
| Roblox UI Tutorial: Clean GUI Menu in Luau | tutorial (channel name not verified) | https://www.youtube.com/watch?v=BJea3LJJWww | 04 |
| How To Scale UI Across Devices In Roblox Studio | tutorial (channel name not verified) | https://www.youtube.com/watch?v=1B46XsUvi2E | 04 |
| Design a Fun and Sustainable Game Economy - RDC 2019 | Roblox (DevRel systems designer) | https://www.youtube.com/watch?v=OSgIQSLRwtQ | 01, 05 |
| How I Made $10M Robux in 30 Days | solo dev (channel name not verified) | https://www.youtube.com/watch?v=xqHXDYbuF2w | 02, 05 |
| Secrets of Game Feel and Juice | Game Maker's Toolkit | https://www.youtube.com/watch?v=216_5nu4aVQ | 06 |
| What Makes a Game Feel Mysterious? | Game Maker's Toolkit | https://www.youtube.com/watch?v=ilnq1ZNmhoM | 06 |
| Retention (analytics) | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/analytics/retention | 02 |
| UI and UX design | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/game-design/ui-ux-design | 04 |
| Design for Roblox | Roblox Creator Docs | https://create.roblox.com/docs/en-us/production/game-design/design-for-roblox | 02 |
| Source of the method itself: "Make Claude Learn Game Design (10/10 method)" | @momentumcash (TikTok) | https://www.tiktok.com/@momentumcash/video/7705619523206106399 | README |

## Rights

- Full transcripts were used as local working copies only and are **not committed** to this repo (copyright: each video's creator).
- Everything committed here is paraphrased technique with attribution and links. If a creator objects to even that, remove the section and link only.
- Roblox Creator Docs: public documentation; links preferred over copies.

## Tools for studying videos (research step 1 - reference only)

Found by searching GitHub for YouTube-transcript tooling. **None were installed or run here** (repo rule: nothing unvetted gets executed). Listed so Tab knows the options when the owner wants this workflow repeated:

| Repo | What it is | Notes |
|---|---|---|
| `jdepoix/youtube-transcript-api` | Python lib for fetching a video's caption track | The standard tool; what most others wrap. |
| `yt-dlp/yt-dlp` | General video tool; `--write-auto-subs` pulls captions | Swiss-army knife; big project, actively maintained. |
| `jkawamoto/mcp-youtube-transcript` | MCP server giving an LLM agent transcript access | How "Claude studies YouTube" setups are usually wired. |
| `s13r-io/youtube-studynotes` | Turns videos into study notes | Small project; vet before use. |

What was actually used this run: a transcript-mirror website read through a web fetcher (no code execution), plus the Roblox Creator Docs fetched directly. Datacenter YouTube fetches hit a bot wall; that is why three planned videos (below) are gaps.

## Study gaps (not yet covered)

These were on the candidate list but could not be transcribed this run. Good next additions if the owner wants the library deepened:

- Finding Success with your LiveOps Strategy - RDC 2024: https://www.youtube.com/watch?v=DxrLfwsfV1I (retention/liveops)
- What are retention metrics on Roblox?: https://www.youtube.com/watch?v=LpAU6TheAZ4 (retention)
- What We Can Learn From DOOM - GMTK: https://www.youtube.com/watch?v=yuOObGjCA7Q (loops/design)
- The video's "top 20" phrasing: this library covers 13 videos + 3 docs across the six topics. Coverage is deep-per-topic rather than 20 titles each; expanding is straightforward using the tools table above.
