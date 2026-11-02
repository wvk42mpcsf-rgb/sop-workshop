---
tags: [roblox, larp, detail-pass]
---
# LARP: detail pass 2 (2026-10-23, Roblox Dev)
The second detail pass brings the world to life: ambient NPCs, slow traffic, denser storefronts, a warmer Mansion Hill, fuller interiors and real tier gating. It followed [[Prompts/Roblox/Roblox AI Coding Playbook v2]] (v2.2).
Earlier notes: [[Roblox/LARP/Detail pass 2026-10-23]] · [[Roblox/LARP/LARP build status 2026-10-22]]

Repo: `/workspace/roblox/larp`. Branch `roblox-dev/detail-pass-2` (38343d1 → e1bdc15 → c12ad03) merged to `main` as **c3ea53b**. `./check.sh` **ALL GREEN** with **173 Lune tests**. Lite zip rebuilt at `/workspace/roblox/larp-lite.zip`. Nothing published, uploaded or spent. The Studio test has **not** been done (headless box).

## What was added
- **Ambient NPCs** (pure `Logic/Ambient`, client pool): walkers in small friend groups, posers, dancers, a DJ, valet, doorman and vendors. Pooled and capped per tier, collision/query/touch off, lanes kept off the spawns.
- **Traffic:** slow fictional cars on their own road loops, separated from spawns and player paths (tested).
- **Storefronts:** a module per shop (glass, glow, mannequins, sign on every shop), more billboards, vendor carts with vendor NPCs. All brand names are fictional and kid-safe.
- **Mansion Hill:** new HillGolden grade (fixes the washed-out look), hedges, driveway cars, pool lights and night accents.
- **Interiors:** floors filled; apt_loft has its own props.
- **Club:** the palm moved off the door walk and out of the sign sight line.
- **Real tier gating:** server builds the core plus 2,760 replicated specs; each client builds a local detail set by tier (Low 0, Medium 2,642, High 6,322).

## Numbers
| Tier | Parts (world) | Ambient rigs | Cars |
|---|---|---|---|
| Low | 1,398 (unchanged) | 3 (staff only) | 0 |
| Medium | 4,475 | 16 | 4 |
| High | 9,082 (~9,754 with full pool) | 32 | 8 |

Budgets: High < 9,500, Medium < 5,000, Low ≤ core Low + 60 — all met.

## Review
- Angles: perf/budgets, kid-safety, paths/spawns, visuals, Low tier and Reduced Motion.
- Fix passes: crowd density (walker groups), palm vs sign, render cameras (crowd, Hill grade, loft).
- QA cards per asset are in `docs/QA_CARDS.md`. Before/after renders and the contact sheet are in `docs/screens/detail-pass-2/`.

## Weak spots
- The street render barely changes and shows no NPCs; the city crowd is modest (about 7–8 NPCs in view at most).
- The Blender Hill grade only approximates HillGolden; triangle counts are estimates.
- On Low the server still replicates the 2,760 server specs, though only 1,398 parts show.
- Studio read-only test not done (CLAUDE_PROMPT checklist item 16).
