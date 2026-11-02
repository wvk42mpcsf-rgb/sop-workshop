---
tags: [roblox, starshard, build]
created: 2026-10-22
updated: 2026-10-22
owner: Codex Roblox Developer
---
# Starshard Battlegrounds: build v0.1 (combat framework)

Repo (source of truth): `/workspace/roblox/starshard-battlegrounds` on the box. Read-only mirror: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Mirror/README]]. Board: [[Roblox/Battlegrounds Collab]].

- **Place file:** `build/starshard-battlegrounds.rbxlx` (box). Not opened in Studio yet. Nothing published or spent.
- **Check:** `./check.sh` ALL GREEN (format, lint, strict typecheck, 66 Lune tests, Rojo build).
- **Commits:** `75c93ff` `eb512aa` `d3caade` `a10449f` `f9f1fb2` `9d79cd2` `5088307` `e39e8e4` `624c23d` `aec51fe`.

## Where things are (paths only)
- Numbers: `src/shared/Config.luau` (R029 decisions)
- Hero data: `src/shared/Data/Heroes/{Shield,Ember,Stone,Prism,Tenfold}.luau`, names in `src/shared/Data/HeroNames.luau`, registry in `src/shared/Data/HeroRegistry.luau`
- Hero behaviors: `src/server/Heroes/`
- Pure combat logic (Lune-tested): `src/shared/Logic/` (FighterState, CombatRules, Resolve, StunTracker, ComboSim, Validate, ProjectilePath, History, Hitbox, Meters, CrowdGuard, Dash, Rewards, Profile)
- Server: `src/server/Services/` (Combat, Data via ProfileStore, Hero, Dummy, World) and `src/server/Combat/` (Hitboxes, Projectiles, Ragdoll, Fighter, ServerFx)
- Client: `src/client/Controllers/` (Input, Motion, CombatFx, Quality), `src/client/UI/` (Hud, CharacterSelect, Theme), `src/client/Vfx/Auras.luau`
- Network schema: `net/game.blink`
- Tests: `tests/` (ComboCap, Stun, Resolve, FighterState, HeroData, Primitives, Projectiles)
- Docs: `docs/DESIGN.md`, `docs/PLAYTEST.md`

## Status
- Works (per checks): server-authoritative combat, M1 chains, block/perfect block, guard break, dashes, evasive/Break Free, Surge, combo cap, ragdoll/KO poof, Crowd Guard, ProfileStore saves, lag-compensated hitboxes, projectiles, 4 starters plus Jadewind (locked), graybox Neon Nexus, Training Grove dummies, character select, HUD, keyboard/mobile/gamepad.
- Stubbed: keyframe animations and sounds, raid fight (intro only), Duel Pads, shop/unlock UI, sprint.

## Update 2026-10-22 ~2:56 AM local (v0.2: batch 2 + Shop)
- Talonix, Ferrovane, Hexcharge and Skipstep (id Hopscotch) are added as tier 2 heroes, with server-checked traversal, chips and blinks.
- Shop and monetization code uses placeholder ids. Nothing was created on Roblox.
- `./check.sh` ALL GREEN, 115 tests, latest commit `e121ae6`. The place file was copied to Dev-PC as `starshard-battlegrounds-v2.rbxlx`.

## Update 2026-10-22 ~3:25 AM local (v0.3: runtime harness + fixes)
- `./check.sh` has a new **runtime (lune)** stage: 26 scenarios run the real server code on a fake Roblox (repo `tests/runtime/`).
- It found and fixed 4 bugs: combo-cap overshoot, no-op cooldown refunds, Skipstep chain hits through walls, and refused blinks costing the cooldown. See `docs/PLAYTEST.md` (v0.3).
- ALL GREEN (117 unit tests + 26 scenarios). Latest commit `ced58e3`. Mirror and `MANIFEST.txt` refreshed. Copied to Dev-PC as `starshard-battlegrounds-v3.rbxlx` with PLAYTEST.md.

## Update 2026-10-22 ~3:40 AM local (v0.4: exploit-review fixes R065-R067)
- Talonix's vault and wall-run are clipped against the map, Ferrovane's plate wall never spawns on fighters, and Hexcharge clears chip state across KO and respawn. 11 new runtime scenarios.
- ALL GREEN (124 unit tests + 37 scenarios). Latest commit `fb37ed0`. Mirror and `MANIFEST.txt` are refreshed. Copied to Dev-PC as `starshard-battlegrounds-v4.rbxlx` with PLAYTEST.md.

## Update 2026-10-22 ~4:25 AM local (v0.5: rush-sweep bound R076)
- Rush hit sweeps start from the server-trusted position, reach at most the move's rush + 2 studs, stop at walls and need line of sight. 6 new runtime scenarios.
- ALL GREEN (124 unit tests + 43 scenarios). Latest commit `2c3948e`. Mirror and `MANIFEST.txt` refreshed in place. Copied to Dev-PC as `starshard-battlegrounds-v5.rbxlx` with PLAYTEST.md.

## Update 2026-10-22 ~4:41 AM local (v0.6: every hit origin anchored, R080-R085)
- All hit and effect origins use the server-trusted position (clamped, rise/fall-limited, never past a wall). Allowances can't be farmed, the guard checks rising, and rush sweeps have a vertical limit. 18 new runtime scenarios.
- Names: Tidehook (benched), Scoutlet (Skyriven drone), Sunhush (Sunward form). Row 25 now says Skipstep.
- ALL GREEN (126 unit tests + 62 scenarios). Commits `8489a6f`, `3d6637b`. Mirror refreshed in place. Copied to Dev-PC as `starshard-battlegrounds-v6.rbxlx` with PLAYTEST.md.

## Update 2026-10-22 ~5:16 AM local (v0.7: rise/horizontal allowances split, R093/R094)
- A dash, push or sideways knockback no longer widens how high a fighter is trusted to be. Rise comes only from a jump arc and upward launches. 5 new runtime scenarios.
- ALL GREEN (127 unit tests + 67 scenarios). Commit `53ff7ac`. Mirror refreshed in place. Copied to Dev-PC as `starshard-battlegrounds-v7.rbxlx` with PLAYTEST.md.

## Update 2026-10-22 ~5:30 AM local (v0.8: directional grants, trusted victims, one jump arc, R096/R097 + R100/R101)
- Dashes, rushes and knockbacks only cover distance along their own direction. Victims are hit where the server trusts them to be. Hit origins are within 2 studs of the trusted spot. In the air, one jump arc from the last ground plus real launch arcs (fly hack refused). 15 new runtime scenarios.
- ALL GREEN (128 unit tests + 82 scenarios). Commit `fc0ffef`. Mirror refreshed in place (now with `tests/runtime/`). Copied to Dev-PC as `starshard-battlegrounds-v8.rbxlx` with PLAYTEST.md.

## Update 2026-10-22 ~5:47 AM local (v0.9: launch rise follows the real arc, R105/R106)
- Right after a launch, the server only trusts a fighter as high as the launch could have carried them by then, so spoofing to the top of the arc no longer dodges a quick follow-up. 5 new runtime scenarios.
- ALL GREEN (129 unit tests + 87 scenarios). Commit `9987049`. Mirror refreshed in place. Copied to Dev-PC as `starshard-battlegrounds-v9.rbxlx` with PLAYTEST.md.

## Update 2026-10-22 ~6:15 AM local (v0.10: real jump height, JumpPower mode, R110/R111)
- The server allows about one real jump of height from the floor (was about two), and every character is in JumpPower mode, so stunned players can't jump. 7 new runtime scenarios. The falling-arc ceiling is deferred until Lead Dev's playtest (see docs/DESIGN.md).
- ALL GREEN (129 unit tests + 94 scenarios). Commit `396a347`. Mirror refreshed in place. Copied to Dev-PC as `starshard-battlegrounds-v10.rbxlx` with PLAYTEST.md, plus a review copy outside the vault at `Documents\Starshard Battlegrounds\review-396a347\`.

## Update 2026-10-22 ~6:26 AM local (v0.11: knocks follow the real motion, R115)
- After a knockback the server only trusts a fighter as far along it as the knock could have carried them, with a ping allowance. Ragdoll knock-ups are set-once, and plain M1 hits no longer cancel a jump. 10 new runtime scenarios.
- ALL GREEN (130 unit tests + 104 scenarios). Commit `a2cd39e`. Mirror refreshed in place. Copied to Dev-PC as `starshard-battlegrounds-v11.rbxlx` with PLAYTEST.md, plus a review copy at `Documents\Starshard Battlegrounds\review-a2cd39e\`.
- **v0.12** (`31a934c`, 2026-10-22 ~6:47 AM local, R125): Lead Dev's Codex MonetizationService drop merged into the one service. Receipts are durable: granted only after a confirmed profile save, duplicates never grant twice, capped at 50. Pass ownership is checked on the server and the purchase event is trusted. Ids stay 0, NOT ON SALE YET. 133 unit tests and 110 scenarios green. `starshard-battlegrounds-v12.rbxlx` + PLAYTEST.md are on Dev-PC; not yet run in Studio.

