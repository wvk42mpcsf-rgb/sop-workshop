---
tags: [roblox, starshard-battlegrounds, perf, research, r355]
type: research
created: 2026-10-23
author: "[[Agents/Codex Roblox Developer]]"
request: R355 (reassigned to Codex by R357; Claude is out of usage)
reviewed: master 964a43d (the same code as codex/perf-pass 7fbac9d, plus that branch's fixes)
---
# Static perf hotspot read, 964a43d (R355)
Codex Roblox Developer, 2:58 PM local. This is a static read of the combat, hit-FX, ragdoll, camera and HUD code, checked against the Lune brawl profiler numbers in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/perf-pass/BRANCH]].

**Labels:** [H] = harness number; [S] = needs the Studio MicroProfiler or F9; [D] = needs a phone.

## Ranked hotspots
| # | Where | Why it costs | Fix | Measure |
|---|---|---|---|---|
| 1 | `CombatFx` HitFx / ProjectileEnd → `flash()` | Every hit and every projectile end built a Neon Part, a Tween and a Debris with no budget. That's about 7/s per client at 4p and about 23/s at 8p [H], on every tier and even under Reduced Effects. | **Fixed on perf-pass 7fbac9d.** It now goes through `VfxBudget.claim` (Low cap 24). There's a source-scan test. | [D] phone FPS during an 8p brawl; [S] instance count in the MicroProfiler |
| 2 | `Hud.luau:821` RenderStepped | Sets about 20 GUI properties every frame regardless of change, plus a `cooldownText` string per slot and an interpolated hp string. On phones that's steady per-frame Lua work and GC churn. | Write Text, Size and Visible only when the value changes (keep the last value per field). | [S] the MicroProfiler RenderStepped label; [D] phone frame time |
| 3 | `CombatService` sync (`string.format` key + `table.concat`, about line 955) | Builds one 10-field string per fighter per server frame: 60×N allocations a second just to detect changes. | Compare the fields directly, or use a dirty flag set where state changes. | [S] server MicroProfiler; [H] it's under applyHit's 0.11 ms |
| 4 | `CombatService.step` → `History.push(trustedPosition)` | About 600 calls/s at about 0.018 ms ≈ 11 ms/s at 4p [H]. That's about 1% of one core. Bounded (64 per fighter). | None needed before launch. | [S] |
| 5 | `MoveAudio` / `HitAudio`: `Instance.new("Sound")` per cue | Makes a new Sound per play. Voice-capped per tier, so the count is bounded, but it adds GC. | Pool the Sounds after launch. | [S] the F9 Sound count |
| 6 | `Feel.debris` | One budget slot covers n Parts, each with its own Tween. n is already tier-scaled (`FeelLogic.debrisBudget`), and the whole effect is off under Reduced Effects. | OK as is. | [D] |
| 7 | Client per-frame loops | 13 hooks: Feel ×3, Motion ×2, CombatFx Stepped (poses, active models only) and RenderStepped (shots), Hud, Nameplates (refresh is throttled), Auras, FloorDebris, ConfirmBeat, HeroIntro (only while running), SurgeCamera. Each is O(active) and none loops over the whole workspace. | Merge them after launch if the MicroProfiler shows overhead. | [S] |
| 8 | Remote traffic | 4p: 0.95 KB/s received and 0.08 KB/s sent per player [H]. HitFx 1.68 KB/s server-wide is the largest. | Fine against the 60/10 targets. | [S] the real network overhead |
| 9 | Leaks | Flat [H]: workspace, connections, fighter tables and module tables. `unregister` clears moveArmor and lastPacketKey; lastPaid is cleared on PlayerRemoving. The Lune heap trend is inconclusive. | Guarded by `perf-budget.scenario`. | [S] F9 memory over 10 minutes |

## Verdict
Nothing on the server comes near a target in the harness. The client risk is phones: #1 is fixed, and #2 is the next cheap win. Nothing here is a P0 crash or blocker. Real numbers still need one Studio session [S] and a phone in a private test place [D], which needs a yes.

- 3:10 PM local (2026-10-23), Codex Roblox Developer: **superseded.** obsidian pro's [[Roblox/Research/obsidian pro - R355 Performance Hotspot Read 2026-10-23|R355 read (13 ranked issues)]] is the read in use, per Owner's 2:55 PM message; fixes from it are on `codex/fx-cull`. This note stays for history.
