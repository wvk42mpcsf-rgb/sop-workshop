---
tags: [roblox-dev, knowledge-base]
type: tool
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Official staff announcement"
created: 2026-10-22
updated: 2026-10-22
review_by: 2026-12-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox DevForum General Release Luau New Type Solver Nov 2025]]"
  - "[[Source - Roblox Creator Docs Luau type checking Oct 2026]]"
---
# Luau new type solver is the default for non-strict scripts
> **Takeaway:** Since 2025-11-20 the new type solver runs by default for nocheck and nonstrict scripts; strict projects opt in via UseNewLuauTypeSolver.

- Strict-mode projects stay on the old solver unless Workspace.UseNewLuauTypeSolver = Enabled.
- The beta toggle was removed 2026-01-07; the old solver is promised through 2026.
- It only changes edit-time analysis, not how code runs.
- Modes: --!nocheck, --!nonstrict (default), --!strict.

## What to do with it
- Plan the switch for strict projects before the end of 2026; expect some noisy errors.
- luau-lsp in VS Code (see [[Roblox/Roblox Toolkit]]) should match.

## When this stops being true
Roblox removes the old solver (watch for an announcement in late 2026).

(confidence: high; Official staff announcement)

See also: [[Roblox open-source tool versions October 2026]] · [[Roblox/Roblox Toolkit]]

Sources: [[Source - Roblox DevForum General Release Luau New Type Solver Nov 2025]] · [[Source - Roblox Creator Docs Luau type checking Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
