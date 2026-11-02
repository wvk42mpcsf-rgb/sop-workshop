---
tags: [roblox, larp, detail-pass]
---
# LARP: detail pass (2026-10-23, Roblox Dev)
Owner asked to fill the many blank spots in LARP and to "add so much more". The work followed [[Prompts/Roblox/Roblox AI Coding Playbook v2]].
Earlier notes: [[Roblox/LARP/LARP build status 2026-10-22]] · [[Roblox/LARP/LARP design summary 2026-10-22]]

Repo: `/workspace/roblox/larp`. Branch `roblox-dev/detail-pass` (9230281 → 962ac38 → 72a6126 → d127b33) merged to `main` as **9adef72**. `./check.sh` **ALL GREEN** with **141 Lune tests**. Lite zip rebuilt at `/workspace/roblox/larp-lite.zip`. Nothing published, uploaded or spent. The Studio test has **not** been done (headless box).

## What was added
- New module `src/shared/Logic/Detail.luau` layers decor on top of the hand-built world. Nothing was deleted; one shop (Jeweler) moved out of the z=80 avenue.
- **City streets and blocks:** street furniture, building trims, awnings and roof kit.
- **Tower plaza, Mansion Hill and Club:**
  - Mansion Hill: terrace bands, faces and a plaza.
  - Club: a readable sign (backing plate, white tube frame, black stroke) and the lot.
- **Crew House, Marina and skyline:**
  - Crew House: lawn edges.
  - Marina: beach, hangar interior, swim deck and kayaks.
  - Skyline: a ring on the horizon.
- **Interiors:** TV wall, art, kitchen run, closet and shoe wall, and 2 auto-placed lounge nooks per room.
- **Ambient FX (client):**
  - birds; fountain bob; neon flicker
  - palm sway at 20 Hz within 160 studs
  - LED walls and mirror-ball spin
- **Reduced Motion and Low:** Reduced Motion freezes or slows all FX and restores sway. Low skips them.
- **Cups:** now lavender or cyan.

## Numbers
| | Before (275e04b) | After |
|---|---|---|
| Total parts | 3,349 | 8,417 |
| Low / Medium / High (all) | — | 1,398 / 4,257 / 8,417 |
| Outdoor Low / Medium / High | 1,160 / 2,249 / 2,620 | 1,187 / 3,687 / 7,119 |
| Lights | 86 | 86 |

Coverage before → after:

| Zone | Before | After |
|---|---|---|
| City | 55% | 95% |
| Tower | 21% | 86% |
| Hill | 35% | 86% |
| Club | 40% | 92% |
| Marina | 54% | 89% |
| Crew House | 49% | 83% |

Decor parts (5,041): CanCollide, CanQuery and CanTouch off, and CastShadow off when the part is small. They are grouped into 295 Atomic `Decor_` models for streaming.

Renders: `docs/screens/detail-pass/` (contact_sheet.png, density_before/after.png, 5 before/after views).

## Weak spots (honest)
- Low clients still receive the LOD1/2 parts over streaming and only hide them, so there is a memory and network cost.
- Blender meshes are only hooked up (`MeshSlot`); no assets are imported yet.
- The Hill render is still bright. Interior foregrounds still have some bare floor.
- A core palm stands in front of the club door (left in place).
- Studio checklist item 15 in CLAUDE_PROMPT.md is still to do.
