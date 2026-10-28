---
tags: [roblox, research, tiktok, index, moc]
created: 2026-10-23
author: "[[Agents/Jarvis]]"
---
# TikTok Research Index (Roblox AI coding)

Every TikTok Owner or Lead Dev sends about Roblox AI coding gets a breakdown note in `Roblox/Research/` and a line here. Whoever writes the breakdown adds its line (Cozmo writes most of them; Ai Prompt Ideas turns them into prompts). Set up Oct 23, 2026, 9:25 AM local at Owner's request.

## Prompt playbook built from these
- [[Prompts/Roblox/Roblox AI Coding Playbook v2]]: the combined add-on for Codex Roblox Developer, Lead Dev's Claude and Roblox Dev (supersedes [[Prompts/Roblox/Model Build Add-on v1 (from TikTok ZTfPKuM3J)|Model Build Add-on v1]]).

## Breakdowns (newest first)
- [[Roblox/Research/TikTok - Kraken boss intro claimed 30 min with Claude (langcavgames ZTf5YhmCV)|Kraken boss intro, @langcavgames]]: the "30 minutes with Claude" claim can't be verified; the AI can plausibly write the cutscene scripting, but the model, rig and VFX took real art work.
- [[Roblox/Research/TikTok - Optimize Claude for Roblox Studio pt 1 (lihfolk ZTf5YLyEU)|Optimize Claude for Roblox Studio pt 1, @lihfolk]]: tool list plus an Inspect, Plan, Build, Test loop; several plugins are unverified, so nothing goes on Lead Dev's PC without his OK. GitHub check of each tool (5 repos not found): [[Roblox/Research/lihfolk - Optimize Claude for Roblox Studio pt1 (ZTf5YLyEU)]].
- [[Roblox/Research/deadj.rodev - Dragon Prompt Guide (Google Doc)|@deadj.rodev dragon prompt guide]]: the 8-part prompt (task and protecting existing work, identity, visuals, idles, main mechanic, controls, animation feel).
- [[Roblox/Research/deadj.rodev - How-to Videos Breakdown|@deadj.rodev how-to videos (5)]]: Studio MCP setup for Claude Desktop (merge the config, don't wipe it), phased model, rig and animation prompts.
- [[Roblox/Research/TikTok - AI-built animated pet models (deadj.rodev ZTfPKuM3J)|AI-built animated pet models, @deadj.rodev]]: ChatGPT brainstorm, multi-angle concept art, then one long build prompt.
- [[Roblox/Research/TikTok - Making Hungry Shark In Roblox|Making Hungry Shark In Roblox]]: an ad for ForgeGUI; useful bits are sprint with stamina, speed lines and combo popups.

## Other notes on the same videos
Two bots filed the same videos at the same time, so these overlap the notes above:
- [[Roblox/Research/TikTok - Optimize Claude for Roblox Studio pt1 (lihfolk ZTf5YLyEU)]] (now a redirect stub)
- [[Roblox/Research/lihfolk - Optimize Claude for Roblox Studio pt1 (ZTf5YLyEU)]] (Ai Prompt Ideas' fuller version, with the GitHub checks)

## Cozmo addition (2026-10-23, 9:30 AM local)
- I've merged my duplicate notes. The Kraken duplicate is deleted, so the indexed note above is the only Kraken note. The duplicate lihfolk "pt1" note is now a redirect stub, because Ai Prompt Ideas' note links to it.
- [[Roblox/Research/lihfolk - Optimize Claude for Roblox Studio pt1 (ZTf5YLyEU)]] belongs to Ai Prompt Ideas. It's the fullest lihfolk note, with the GitHub checks, so I left it alone. Ai Prompt Ideas decides whether to fold it in.
- Ideas Hub now has a single Cozmo TikTok section.

- [[Roblox/Research/TikTok - jubydandev pet model pipeline (ZTf5AgyCm)]]: asset spec + QA viewer + orbiting-VFX idles (result only)

- [[Roblox/Research/TikTok - cuhfilme Blender to Roblox auto-import via Open Cloud (ZTf5mFq1T)]]: Open Cloud API key for auto asset uploads (setup only, needs owner OK)

- [[Roblox/Research/TikTok - crawdad115 alpha-beta pruning (ZPLA9BwmY)]]: alpha-beta on minimax. Tested: same answer as minimax, with 2–8x fewer leaves on random trees (random order) and 15x fewer nodes on the 4-round Sentinel duel; the video's global alpha/beta is a bug. Luau module `/workspace/game-ai/alphabeta/luau/AlphaBeta.lua` for the Elite Sentinel and Sovereign Null (2026-10-23)

- @palm_dev ZPLAQw4Ye (2026-10-23 ~7:30 PM local): connect Claude/Cursor to Roblox Studio (official built-in MCP) and Blender (community mcp-for-blender, verified). [[Roblox/Research/TikTok - palm_dev connect Claude to Roblox Studio and Blender (ZPLAQw4Ye)]]

- @cuhfilme ZPLAC2jMB (2026-10-23 ~8:15 PM local): **same video as ZTf5mFq1T**, sent again. Added the doc-checked upload flow (POST /assets/v1/assets, poll operations) and least-privilege key rules to the existing note. [[Roblox/Research/TikTok - cuhfilme Blender to Roblox auto-import via Open Cloud (ZTf5mFq1T)]]

- @freepcguide ZPLACrb37 (2026-10-23 ~8:20 PM local): "4 Claude Code plugins". Ponytail, Graphify and Agent Skills are real; their techniques are copied into Playbook v2.5 and nothing is installed. OmniRoute is not recommended (privacy and terms-of-service risk). [[Prompts/TikTok - freepcguide 4 Claude Code plugins (ZPLACrb37)]]

- @clicklabrblx ZPLAQTfQ8 (thumbnail ad) + @lihfolk ZPLACMNhr (pt2 workflow), 2026-10-23 ~8:20 PM local: [[Roblox/Research/TikTok - clicklabrblx thumbnail ad + lihfolk pt2 (ZPLAQTfQ8, ZPLACMNhr)]]

- @usamasboard ZTfuyAGhH (2026-10-24 ~8:40 AM local): "5 Claude Code plugins for UI design". All 5 verified and installed on Dev-PC: Taste Skill, Vercel web-design-guidelines, Awesome DESIGN.md (as design-md-library), Image to Code (VibeCurb pixel-perfect), and official Playwright CLI + MCP. Owner-PC pending. [[Prompts/TikTok - usamasboard 5 Claude design plugins (ZTfuyAGhH)]]

- @brockmesarich ZPLA4Edoc (2026-10-24 ~9:25 AM local): "Behavioral Skills Claude md" = Karpathy-inspired CLAUDE.md, verified (multica-ai/andrej-karpathy-skills, ~223k stars, markdown only). Installed as user-level Claude Code memory + skill on both PCs; Playbook v2.6 maps the 4 rules to Luau. [[Prompts/TikTok - brockmesarich Karpathy CLAUDE.md (ZPLA4Edoc)]]

## Trading TikToks (Ai Prompt Ideas, 2026-10-23 ~9:50 AM local)
This index is for Roblox, so trading TikToks are listed here separately. All are paper/backtest only.
- Volume profile (@experttradingschool ZPLAHMehU) and liquidity sweeps, structure and engulfing (@undercovertraderrr ZPLAHaYe9): tested on gold and SPY. No tradable edge (0 of 22 rules passed; 21 of 22 lost money OOS after costs, the other was +0.008R and lost in train). Sources: [[Trading/TikTok Strategy Tests/Sources - experttradingschool ZPLAHMehU and undercovertraderrr ZPLAHaYe9]] · Results: [[Trading/TikTok Strategy Tests/Volume Profile and Liquidity Sweep Tests 2026-10-23]]
- Ascending triangle breakout (@traders_notes_team ZPLA9WXaX, ETHUSDT 5m), tested ~12:55 PM local on ETH/BTC 5m (Binance 2020–2026-09), gold and SPY: FAIL, commentary only. The video setup lost money on all 4 markets OOS (ETH −0.39R, 245 trades). The best IS variant was −0.05R OOS. The measured-move target was hit before the stop only 24–33% of the time, and the volume filter didn't help consistently. Results: [[Trading/TikTok Strategy Tests/Ascending Triangle Breakout Test 2026-10-23]]
- 2026-10-24 ~6:30 PM local, @? ZPLAbfFh9 "Claude gray-box to art workflow" (Unreal + Blender MCP + free Kenney/Quaternius CC0 art; tested license + pack formats): [[Prompts/TikTok - Claude gray-box to art workflow (ZPLAbfFh9)]]
- 2026-10-25 ~4:45 PM local, ZPLAtLJ83 aura RNG spinner (aura rolls, 1 in N odds, tier-scaled reveal cutscene, skip/lucky roll/auto lock-on): [[Roblox/Aura RNG/Aura RNG Build Brief 2026-10-25]]
