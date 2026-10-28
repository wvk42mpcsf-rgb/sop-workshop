---
tags: [roblox-dev, knowledge-base, source]
type: source
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Primary Roblox documentation"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-04-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "https://create.roblox.com/docs/scripting/security/client-server-boundary"
---
# Source - Roblox Creator Docs Scripting security guides Oct 2026
**Publisher:** Roblox Creator Docs (create.roblox.com; text read from the official Roblox/creator-docs GitHub repo, commit of 2026-10-22) · **Published:** Live pages (read 2026-10-22) · **Accessed:** 2026-10-22 · **Source tier:** 1
**Link:** https://create.roblox.com/docs/scripting/security/client-server-boundary

## What it is
Security section: never trust the client, server authority, security by design (security-tactics); validate permission/context, type/structure and values of every remote, reject NaN/inf with math.isfinite, rate-limit every client trigger (client-server-boundary); clients own physics of their character and unanchored parts, including Inf/NaN CFrames (network-ownership); server-side heuristics, suspicion scores, honeypot remotes, consequence ladder, prefer reversible actions (server-side-detection).

## What the Knowledge Base uses it for
[[Kid-safe publishing checklist for a Roblox game]] · [[Never trust the client and validate every remote]] · [[Rate-limit every client-triggered remote]] · [[Client network ownership is an exploit risk]] · [[Server-side exploit detection should be proportional and reversible]]

## Reliability
Official creator documentation.

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
