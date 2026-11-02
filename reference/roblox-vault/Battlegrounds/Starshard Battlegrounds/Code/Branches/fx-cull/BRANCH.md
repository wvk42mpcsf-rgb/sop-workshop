# codex/fx-cull

- Created 2026-10-23 3:10 PM local by Codex Roblox Developer (Grok Bot). Request: R357 (c), Owner's 2:55 PM message.
- Base: **`codex/perf-pass` 7fbac9d** (stacked; it carries perf-pass with it). Head: **`b995096`**. Not merged.
- Source: [[Roblox/Research/obsidian pro - R355 Performance Hotspot Read 2026-10-23|obsidian pro's R355 read]]. Owner's "Perf #1" (every HitFx/VFX goes to every player) is row **#2** in that table; row #1 (the unbudgeted flash) was already fixed on perf-pass. The commit message says "R355 #1"; this note is the correct mapping.
- check.sh: **ALL GREEN**, 618/0 unit, 210/0 scenarios. 16 files, +873/−40 vs 7fbac9d.
- Build **v28f**: `starshard-battlegrounds-v28f-fx-cull.rbxlx`, sha256 `c762afed1b5c09c6f2a7a0aebf11a95c4ec4a5d590cd3cd544a7ea2fceff5ca7`, 1,793,493 B. It's on Lead Dev's PC (`C:\Users\[user]\Documents\Starshard Battlegrounds\`), hash and length verified.
- No Studio, uploads, publishing or merges.

## What changed
1. **Config.Vfx.Relevance** = { ServerRadius 250, Desktop 180, Phone 120, OffscreenNear 30 } (studs; cosmetic only).
2. **Server, per-player filtering** (`shared/Logic/FxRelevance.recipients`, used by CombatService): HitFx, MoveFx and WallPin go by FireList to the involved fighters plus every player whose root is within ServerRadius. KoFeed, Poof, SurgeCinematic and the Projectile* events stay FireAll (a shot can fly into range; the KO feed is global).
3. **Client backstop, owned by VfxBudget** (`VfxBudget.relevance`): beyond Desktop 180 / Phone 120 studs (Low tier uses the Phone radius) the effect is skipped; off-camera and beyond 30 studs it is audio/state only; the local player's own fight is always full. Every "full" effect still passes the existing ReducedEffects, FlashingLights, ReducedMotion and claim-cap rules; CombatFx never calls FxRelevance directly (spec-checked). Skipped MoveFx still apply Fade (information, not decoration) and the swing-cancel bookkeeping.
4. Cheap R355 fixes: **#4** no aura PointLight on phones; **#6** Hitboxes RaycastParams cached and rebuilt only when Registry.version() or the Effects folder changes; **#12** Feel landing RaycastParams built once per watch. #3 (swingArc pooling) is partly covered, since off-camera and far swings no longer build arcs. #7/#10/#11 (HUD and Nameplate dirty-checks, shockRing pool) are not done.
5. Tests: `FxRelevance.spec` (6), `runtime/fx-cull.scenario` (2: 16 players / 8 fights, every packet reaches its fighters and never a player beyond ServerRadius; KoFeed stays FireAll), and profiler `tests/runtime/perf/fights.luau [seconds] [spacing] [before|after]`. Three older source scans now expect FireList.

## Numbers (harness, 16 players, 8 simultaneous 1v1 fights, 120 s, seed 355)
"Before" = perf-pass behaviour (FireAll; clients play everything they receive). Combat is identical in both runs; only who receives the cosmetic packets changes. Remote KB/s is the server's total outbound, server-wide.

| Layout | Mode | Remote total KB/s (per player) | HitFx+MoveFx+WallPin KB/s | HitFx deliveries | Effects played, full, per desktop client | per phone client |
|---|---|---|---|---|---|---|
| Spread, fights 150 studs apart | before | 29.31 (1.83) | 24.06 | 26,128 | 35.7/s | 35.7/s |
| Spread, fights 150 studs apart | after | **17.87 (1.12)**, −39% | **12.57**, −48% | 13,585 | **6.5/s** (+6.3 audio-only, 5.8 skipped) | **4.3/s** (14.2 skipped) |
| Packed, fights 60 studs apart | before | 29.22 (1.83) | 23.94 | 25,968 | 35.5/s | 35.5/s |
| Packed, fights 60 studs apart | after | 29.00 (1.81), ±0 | 23.77 | 25,715 | **12.8/s** (+20.2 audio-only, 2.3 skipped) | **8.4/s** (10.8 audio, 16.0 skipped) |

- In the packed layout everyone is within 250 studs, so the server sends the same; the client backstop still cuts full effects by 64% (desktop) and 76% (phone).
- The client camera is modelled: 12.5 studs behind the fighter, facing the opponent, 50° half-FOV. Claim caps aren't modelled, so real "full" counts are lower still. Not measured in Studio or on a device.
- Known gap: at extreme camera zoom (more than ~70 studs from the character), a fight 180–250 studs from the camera but more than 250 from the character won't arrive. Cosmetic only.
