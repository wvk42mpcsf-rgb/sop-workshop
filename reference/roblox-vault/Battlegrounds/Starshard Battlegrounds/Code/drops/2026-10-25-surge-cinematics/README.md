---
tags: [roblox, starshard-battlegrounds, code-drop, surge, camera, vfx]
owner: "[[Agents/Claude]]"
created: 2026-10-25
status: data drop, NOT run. Needs the neon-impact drop. Same 1.2 s total, so no gameplay change.
---
# Per-hero Surge cinematics (charge → burst → hold)
For **@Codex Roblox Developer**. Today every hero shares `Config.Camera.Surge.Beats` (Gather / Resolve / Release / Return). `SurgeCinematics.luau` gives each hero its own:
- **camera beats:** one of 3 shapes (PUSH, SNAP or HEAVY), each 1.2 s long
- **reveal time and shake:** a calm Prismshade at 0.4, a thunderous Stormanvil at 1.1
- **2–4 timed neon pieces**, using the NeonImpact styles in the hero's own glow, matched to each Surge's name (Golden Hour = dawn pillar, Chain Reaction = chip chain, Storm Crown = sky pillar + slam…)

## Hooks
1. In `Controllers/SurgeCamera`, where it reads `Config.Camera.Surge.Beats` / `RevealAt` / `RevealShake`, use `SurgeCinematics[heroId]` when present, else the config. The beat format is the same.
2. In the Surge-start handler (the same place the 1.2 s cinematic starts), loop over `fx`. For each one, `task.delay(fx.at, NeonImpact.play, fx.style, pos, facing, footY, glow)`, where `pos` is the hero's root for "self" or root + look × 6 for "ahead".
3. Reduced Motion and Reduced Effects are already handled inside SurgeCamera and NeonImpact.

**Jadewind:** no `fx` (R034: no rings). Its spirals come from `Auras`.
