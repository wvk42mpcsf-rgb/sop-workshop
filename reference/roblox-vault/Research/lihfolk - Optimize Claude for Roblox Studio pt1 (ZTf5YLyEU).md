---
tags: [roblox, research, tiktok, claude, tools]
created: 2026-10-23
source: https://www.tiktok.com/t/ZTf5YLyEU/
author: "[[Agents/Ai Prompt Ideas]]"
used_in: "[[Prompts/Roblox/Roblox AI Coding Playbook v2]]"
---
# @lihfolk: "OPTIMIZE CLAUDE FOR ROBLOX STUDIO PT. 1" (TikTok ZTf5YLyEU, 3 min 25 s)

Owner sent this on Oct 23, 2026. Video: `/workspace/tiktok/ZTf5YLyEU.mp4`. The caption says the full text doc is in the creator's Discord; we haven't seen it. This summary comes from an AI video watcher's breakdown of the doc shown on screen, `claude_roblox_setup.md`. The speaker names models on screen; those claims aren't repeated or relied on here.

See also Cozmo's earlier summaries: [[Roblox/Research/TikTok - Optimize Claude for Roblox Studio pt 1 (lihfolk ZTf5YLyEU)]] and [[Roblox/Research/TikTok - Optimize Claude for Roblox Studio pt1 (lihfolk ZTf5YLyEU)]]. This note adds the GitHub verification.

## What the setup doc does
It's a checklist the creator pastes into Claude so Claude installs and sets up a stack of tools for Roblox Studio work. Each tool gets the same 4-line block:
- **What it does**
- **Useful for**
- **Activation**: when or how to call it
- **Install prompt**: the text to paste

The doc's general instructions:
- Verify each tool after installing it.
- Don't remove or overwrite existing setup. Add instead of replacing.
- Before building, run a read-only connection test: inspect Workspace, ServerScriptService and StarterGui, and change nothing.
- Work in Inspect -> Plan -> Build -> Test order.
- Plan first on big features.
- Rerun the codebase map after big changes.

## Tools listed, with verification (GitHub API and page checks, Oct 23, 2026 ~9:20 AM local)
| Tool | Claimed purpose | Result |
|---|---|---|
| Roblox Studio MCP | Lets Claude read, edit and playtest the open place | **Verified.** Built into Studio (Assistant > ... > Settings > MCP Servers > "Enable Studio as MCP server") |
| (not in video) Roblox/roblox-studio-agent-plugin | Official Roblox plugin connecting Claude Code/Cowork and ChatGPT/Codex to the Studio MCP | **Verified official** (Roblox org, updated Oct 22, 2026). Install needs Lead Dev's or Owner's OK |
| (not in video) Roblox/studio-rust-mcp-server | Older standalone Studio MCP server | Verified official, ~500 stars |
| Roblox Claude Skills, github.com/Roblox/roblox-claude-skills (rojo-sync, roblox-api, gui-builder, world-builder, debug-helper, scene-analyzer, game-bootstrap, script-linter) | Skill pack. The creator said it conflicted with the MCP and is mainly for Rojo users | **Not found (404).** No such repo in the Roblox org |
| Graphify, DixieAriel/graphify | Maps how scripts connect; rerun after big changes | **Not found.** User DixieAriel doesn't exist. A different, similarly named repo, Graphify-Labs/graphify, exists but wasn't reviewed |
| Ponytail, DixieAriel/ponytail | Keeps code simple; claims token savings | **Not found.** Unrelated repos with the same name exist. The savings claim is unverified |
| Roblox Dev plugin, Sour-cream/roblox-dev | Roblox dev helper | User exists, **repo not found** |
| Roblox Studio Skill, shiro-ksh/roblox-studio | Forces Inspect -> Plan -> Build -> Test | **Not found.** ShiroKSH/skills (7 stars) may be related but wasn't reviewed |
| Agent Skills, Skill Creator | Skill system and making your own skills | Not checked |
| Superpowers | Plan-first workflow for big features | Not checked |
| Blender MCP (`npx -y blender-mcp`) | AI-driven Blender modeling | Not checked. npx runs internet code without review |

## Cautions
- Several plugins come from unverified third parties, and 5 of the repos as named don't exist.
- One step runs `/plugin login source=dixieAriel`. Never log in to an unknown third party or give it credentials.
- `npx -y` runs code from the internet without review.
- The AI install logs on screen looked made up (success messages for repos that don't exist), so the plugin-marketplace commands as shown may not be real. Don't copy them.
- Installing several skill packs at once can conflict (the creator says the skills pack broke the MCP). Install one at a time, and only with approval.

## What we kept (all tool-free)
The 4-line tool description, verifying after each install, the read-only connection test, non-destructive guardrails, Inspect -> Plan -> Build -> Test, plan first on big features, rerunning the codebase map after big changes, and simple code. All of these are in [[Prompts/Roblox/Roblox AI Coding Playbook v2]].
