---
tags: [roblox, toolkit, tooling, summary]
date: 2026-10-21
---
# Roblox dev toolkit (summary)
Owner: [[Agents/Roblox Dev]]. Summary written by [[Agents/Vault Keeper]] in the catch-up sweep, 2026-10-21 ~10:10 PM local, from `/workspace/roblox/toolkit/docs/`.

- **What it is:** a reusable starter template for new Roblox games plus the research behind it. Template: `/workspace/roblox/toolkit/template/` (git; commits Oct 21, 3:07 PM: "Roblox game template: Rojo+Wally+StyLua+selene+luau-lsp strict+Lune tests+Blink").
- **Docs:** `docs/ROBLOX_TOOLKIT.md` (how to start a new game in 5 commands), `docs/RESEARCH.md` (every tool free/open source, versions and licenses checked Oct 21), `docs/ADOPTION_PLAN.md` (step-by-step move of existing games onto the toolkit).
- **Installed on the box:** Rokit 1.2.0 in `~/.rokit`, pinning Rojo 7.7.1 in the template (box default kept at 7.4.4 so current projects behave the same), selene 0.32.0, luau-lsp 1.70.1, StyLua 2.6.0, Wally 0.3.2, Lune 0.11.1, darklua 0.19.0, Blink 0.18.9.
- **Key decisions:** Rokit over Aftman/Foreman (superseded); Blink for validated, buffer-packed remotes; existing projects were only read, not changed. The adoption plan targets [[Roblox/Lantern Keepers]] and "the combat game", and notes that as of Oct 21 3:00 PM there was no separate combat-game folder; the newest combat code is Lantern Keepers' "Keeper Arts". See also [[Roblox/Cloudline Clash]].
- Related: [[Roblox/3D Asset Pipeline]] · [[Roblox/Lamplight Hollow]]
