---
tags: [roblox, code, starshard, branch, map, breakables, security, playtest]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/city-breakables
base: 99b13f9 (master)
head: 45e8efc
status: ready for CRD review (not merged, both flags OFF)
---
# Branch snapshot: `roblox-dev/city-breakables` (NOT merged, flags OFF)
Made around 12:10 PM local (MST, UTC-7) on 2026-10-25 by Roblox Dev, from Claude's drop `Code/drops/2026-10-25-playtest-fixes/` §4 (Meridian City arena) and §6 (breakable map pieces).

**Where it is**
- Base: master **99b13f9**. Head: **`45e8efc`** (4 commits: 3 WIP checkpoints + review fixes; squash on merge if wanted). Worktree `/workspace/roblox/starshard-city` (box). Local only, not pushed.
- Two flags, both OFF, so either can ship without the other:
  - `src/shared/Logic/CityLayout.luau`: `Settings = { Enabled = false }`. Read once when `Data/Map` loads.
  - `src/shared/Logic/BreakLogic.luau`: `Settings = { Enabled = false, Respawn = 20, ... }` plus the pure rules (`impactRadius`, `boxDistance`, `speed`, `flightBreaks`, `chunkCount`).
- New: `src/server/Services/CityArena.luau` (the drop's builder, uses `Config.WorldPalette.City` and `Map.city`), `src/server/Services/Breakables.luau` (rewritten from the drop), `src/client/Vfx/BreakFx.luau` (from the drop, edited).
- Tests (my own): `tests/CityLayout.spec.luau` (5), `tests/BreakLogic.spec.luau` (7), `tests/runtime/breakables.scenario.luau` (13).
- Changed: `src/shared/Data/Map.luau` (city tables + the load-time swap), `src/shared/Config.luau` (`WorldPalette.City`), `src/server/Services/WorldService.luau` (City branch in `start`, Nexus path unchanged), `src/server/Main.server.luau` + `src/client/Main.client.luau` (start Breakables / BreakFx), `src/server/Services/CombatService.luau` (2 hook lines), `src/server/Combat/Projectiles.luau` (1 hook line), test harness (CollectionService tag signals, Light classes), `tests/LightingLook.spec.luau` (checks City colours), `tests/MapFill.spec.luau` + `tests/runtime/mapfill.scenario.luau` (Nexus-only: stand down under City). No `src/client/UI/`, no wire/remote changes, no new asset ids.

**What it does (flags ON)**
- CityLayout: `Map.districts`, `spawnPoints`, `fightCircles` become the City + Grove set (8 spawns inside the walls, off the crossing streets, ≥ 40 apart; one fight circle at the crossing and the Grove's own). WorldService builds `CityArena` (about 690 parts, 26 PointLights with shadows off, no Neon, nothing near-black) plus the existing Grove and spawn pads, and skips the Nexus districts, ring, spoke roads, fill, edge trees and the Nexus boundary (CityArena has its own 600-stud invisible bounds). `Map.firstSpawn` (Grove) is unchanged.
- BreakLogic: parts tagged `Breakable` (shop glass, lamps, hydrants, newsstand, rails, rooftop AC/tanks, car glass, shop wall blocks; BreakGroup ties a lamp's pieces together) break when (a) a hit launches someone at ≥ 40 studs/s next to them, (b) someone is wall-pinned against them, (c) a projectile ends on them, (d) a stunned or ragdolled fighter flies through at ≥ 40 studs/s. Broken = invisible, no collision, no query, lights off; back after 20 s once no fighter stands in it (retry every 2 s). At most 4 pieces per impact. Clients throw the chunks (3 / 6 / 10 by graphics tier) and play the existing Debris crash on the SFX bus.

**Security / deviations from the drop (for Lead Dev/Owner)**
- The drop shipped breakables switched on (`Enabled = true`) and replaced the Map tables outright. **Both are behind OFF flags here**; master behaviour is unchanged.
- **Flight speed is server-trusted**: measured from `Fighter.trustedPosition` deltas (which honour the knock allowance), not the client-owned `AssemblyLinearVelocity` the drop read. Only fighters the server has in Stunned/Ragdolled are sampled, so walking or dashing fast through glass never breaks it (scenario).
- **No new remote.** Breaks come only from server events; the client just watches the `Broken` attribute.
- **Bad numbers rejected:** NaN/inf/negative points or radii are ignored and the radius is capped at 12 (unit + scenario, mutation-checked).
- **Stale-restore race fixed:** each break bumps a generation number, so a delayed retry can't bring back a newer break early. (Defensive; no current path can trigger it.)
- Broken parts are CanQuery false, so line of sight and projectiles pass through the hole (intended). The bounds are queryable, which also stops trusted movement leaving the city.
- Lights: only the lights a break switched off come back on (the drop re-enabled every light under the part).
- Car tyre colour lifted from 30,30,32 to 58,56,54: master's look rule says nothing in the world is near-black (boot scenario failed with the drop's value).

**Checks**
- `./check.sh` ALL GREEN: **824 tests / 265 scenarios**.
- Scenarios through the real server path: OFF breaks nothing (impact + a hard shove); impact hides and returns after Respawn with its own transparency; NaN/inf/negative/far ignored; MaxPerImpact cap; BreakGroup breaks and returns together; a fighter standing in the gap delays the respawn; Prism Field Shove launch smashes a pane next to the victim; an M1 tap doesn't; Ember Shot ending on a breakable wall smashes it; a knocked dummy flying 9 studs smashes a pane on its path; a dummy walking (Free phase) through leaves it; a lamp's light goes out and only lit lights return; CityArena builds in the harness with no Neon or near-black, ≤ 900 parts, ≤ 32 lights (no shadows), ≥ 20 tagged breakables, spawns and the crossing circle clear of solid parts.
- Mutations: 13 of 15 killed (flag ignored, no radius cap, no per-impact cap, groups ignored, no occupancy check, launch hook removed, projectile hook removed, flight impact removed, Reduced Motion keeps chunks, layout ignores flag, 3 light mutants). 2 survivors are equivalent (the sampling gate is re-checked by the speed gate; `speed` already rejects a non-finite result).
- Flag sweep: BreakLogic ON → only "ships OFF" fails. CityLayout ON → only "ships OFF" fails (after the tyre fix and the MapFill gate). `CityLayout` and `BreakLogic` added to `tools/rd-flag-sweep.sh`.
- merge-tree clean against `codex/v50-own-avatar` d41df76, `codex/v49-surge-reworks-2` 28ec16b, `roblox-dev/fists-guard`, `roblox-dev/free-aim`, `roblox-dev/move-variants`.
- Low graphics / Reduced Motion: 3 chunks on Low; none under Reduced Effects or Reduced Motion (the crash still plays); one floor raycast per broken piece; one crash sound per break burst (80 ms throttle). Phone: no new input.

**Merge note with §3 free aim:** the drop wants `Breakables.impact(at, radius)` as the first line of the free-aim splash once both branches are merged (not done here; that code lives on `roblox-dev/free-aim`).

**Still open (needs Studio; R500 lock)**: frame rate in the city on Low quality and on a phone; ramp yaw direction; screenshots for Playtests/; the four §6 Studio checks (glass, lamp, launch, projectile feel); Swing's "Plaza" hint text under City; the Grove trees use a fresh Random(7) under City so their scatter differs from Nexus (cosmetic). Merge or flag flip needs Lead Dev's or Owner's typed yes.
