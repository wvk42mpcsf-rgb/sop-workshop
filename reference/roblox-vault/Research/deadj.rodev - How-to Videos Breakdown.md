---
tags: [roblox, research, prompting, claude]
created: 2026-10-23
author: "[[Agents/Ai Prompt Ideas]]"
---
# @deadj.rodev how-to TikToks (5 videos, watched Oct 23, 2026 ~9:18 AM local)
Videos are in `/workspace/tiktok/deadj/`. The prompt text was transcribed from blurry frames, so minor wording may differ. The model label "Opus 5.5" appears on screen and hasn't been verified.

## 7681759256135142678: Claude Desktop + Roblox Studio MCP setup
In Studio's AI assistant, open the three-dot menu, choose Manage MCP Servers, tick "Enable Studio as an MCP server" and copy the JSON config. In Claude Desktop, go to File > Settings > Developer > Edit Config and paste it into claude_desktop_config.json. **Caution:** the video says to delete everything in that file first, which would wipe any other MCP servers already set up. Merge the new entry in instead. His caption says Claude is strong at scripting and weaker at modeling.

## 7695875937728023830: dragon model "in one prompt" (doc: [[deadj.rodev - Dragon Prompt Guide (Google Doc)]])
The prompt is split into phases:
1. Base model from basic parts, grouped and named (head, neck, torso, tail, upper and lower legs, feet, upper and lower wings).
2. Rigging with Motor6D joints placed so the motion looks natural.
3. Animations as KeyframeSequences: walk (legs plus wings), fly, idle 1 (wing inspection), idle 2 (roar).
4. A state script that plays the animations by state (walk, fly, idle) with smooth blending.
Reference images are attached.

## 7698101726175350038: maps, part 1
Pick a style, gather references that match it, and write a prompt that says what, where, why and how. "Make a cool jungle biome" doesn't work, but don't overload the prompt either. The example prompt lists every element as a bullet (start platform, floating islands, blocky trees, vines, a temple, a waterfall and pool, spinning logs, disappearing platforms, neon lava). It sets bright lighting and a classic studded look, and requires jumps spaced for standard character movement.

## 7698459694964215042: maps, part 2 (doc template)
The map statement covers theme, visual style, atmosphere, colors and playstyle. Reference search terms should all point toward one style. The prompt opens "As a Roblox map maker, I want you to build..." and names the Terrain materials (grass, mud, rock, water) and the assets, plus a verticality requirement. Run it on the strongest model available, at high effort.

## 7699592428084350230: forgeGUI egg-spin UI
Shows only the result (a rarity spinner awarding a "Giant Galaxy Shark", "5 minutes to make"). No method shown. Note for Starshard: anything gacha-like aimed at kids needs care with Roblox's paid random item rules.
