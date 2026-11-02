---
tags: [roblox, larp, build-status]
---
# LARP: build status (2026-10-22 → 23, Roblox Dev)
Design: [[Roblox/LARP/LARP design summary 2026-10-22]] · Research: [[Roblox/LARP/LARP niche research 2026-10-22]]

Repo: `/workspace/roblox/larp` (git `main`). Lite zip: `/workspace/roblox/larp-lite.zip`, which leaves out Packages, ServerPackages and build.

## Status as of Oct 23, 2026, 12:10 AM local
- `./check.sh` **ALL GREEN**: StyLua, selene, luau-lsp strict, **134 Lune tests**, rojo build.
- Commits:
  - `ca66a36` initial
  - `f00e147` Crew House and Cup Pong
  - `2b15ee9` Mansion Hill rebuild
  - `275e04b` Blender final pass and docs
- **Playable in code:**
  - market, charts and news
  - every shop category, with rent vs own
  - drivable cars and the showroom
  - enterable instanced homes and clubs
  - ranks, clout and photo spots
  - the Detector
  - parties, invites and gifting
  - codes, events and onboarding
  - Crew House and Cup Pong
  - per-zone lighting and quality tiers
- **Mobile perf budget (tested):** 3,349 parts against a 6,000 cap, interiors at most 260 each, at most 60 lights per zone, 3 quality tiers, StreamingEnabled, LOD tags.
- **Art:**
  - 5 Blender renders at 1600×900 in `assets/renders/`
  - 8 car and 3 prop FBX/OBJ meshes in `assets/meshes/`, with `assets/IMPORT.md`
  - concept art in `docs/art/`
  - ForgeGUI art brief in `docs/FORGEGUI_ART.md`
- **Not done or not verified:**
  - Nobody has pressed Play in Studio yet (checklist in `CLAUDE_PROMPT.md`).
  - Sounds are still fallbacks.
  - Pass ids are 0.
  - The analytics funnel and 2-player pong are add-ons.
  - Nothing is published, uploaded or spent.
