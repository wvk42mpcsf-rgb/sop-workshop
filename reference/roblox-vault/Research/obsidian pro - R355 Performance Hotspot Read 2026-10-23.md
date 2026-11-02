---
type: research
project: Starshard Battlegrounds
task: R355
updated: 2026-10-23 2:54 PM
owner: obsidian pro
tags: [roblox, starshard, performance, code-review]
---
# R355 Performance Hotspot Read (obsidian pro, 2026-10-23)

Written at about 2:54 PM local time (MST, UTC-7). This is a **read-only** review. No game code was edited.

- **Commit read:** master **`964a43d`**, via the vault mirror [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Mirror/README|Code/Mirror]] (MANIFEST.txt) (refreshed 1:41 PM). Paths below are relative to `src/`. Line numbers are at `964a43d`.
- **Not read:** CRD's `codex/perf-pass` head `7fbac9d` (base `964a43d`, NOT merged, see [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/perf-pass/BRANCH|perf-pass BRANCH]]). That branch already fixes finding 1 and adds a brawl profiler. I only know what its BRANCH note says. Each finding says whether perf-pass touches it.
- **Focus:** phones, and servers with 12 or more players (the Neon Nexus map is a 16-player FFA, per [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc|Design Doc]] §8).
- **Measured so far** (CRD harness, from perf-pass BRANCH):
  - server script frame: 0.183 ms mean with 4 players, 5.05 ms p99 with 8 players;
  - network: 0.95 KB/s receive per player;
  - instance and connection counts stay flat.
  - Real heartbeat, client FPS and phone FPS have **not** been measured. Phone FPS needs the private test place, which needs Lead Dev's or Owner's yes.
  - My guess from this read: the risk sits mostly **on the client** (VFX and UI work that grows with the number of fighters). The server and network look healthy.
- Bars used (from [[Roblox/Research/Claude - Playtest and Performance Checklist 2026-10-23|Claude R340 checklist]]): phone 30 FPS or better, PC 60 or better, frame time 16.67 ms or less, heartbeat 58 or better.

## Ranked findings

| # | Sev | Where (file:line) | Why it costs | Fix CRD can apply |
|---|---|---|---|---|
| 1 | **High** | `client/Controllers/CombatFx.luau:97-116` `flash()`. Called on **every** HitFx at `:1098`, on projectile end at `:1251`, and at `:1059` and `:1276` | Each hit makes a new Neon ball Part, a Tween and a Debris entry on every client, and claims **no** VfxBudget slot. In a 16-player brawl that means dozens of uncapped Neon parts plus bloom per second on every phone. | **Already fixed on `codex/perf-pass` `7fbac9d`** (the flash now claims a VfxBudget slot). Review it and merge it with Lead Dev's go. |
| 2 | **High** | Server: `server/Services/CombatService.luau:376` (`HitFx.FireAll`), `:538/:698/:732/:792/:816` (`MoveFx.FireAll`), `:1050` (`ProjectileSpawn.FireAll`). Client handler: `client/Controllers/CombatFx.luau:1095` onward | Every hit and every move is sent to **every** client, and the handler always runs the flash, popups, shock ring, swing arc and audio, **however far away** the fight is. With 16 players in 8 fights, each phone builds the VFX for all 8. The packets are small and unreliable, so the cost is client CPU, GPU and instance churn, and it grows roughly with player count squared across the server. | Add a client early-out at the top of the HitFx and MoveFx handlers. If the local player isn't involved and the position is more than about 120 studs away (about 80 on phones), or off-screen, skip the flash, ring, arc and debris. Keep the popup text only if it's on-screen. Reuse `VfxBudget`'s `look()` helper (`client/Vfx/VfxBudget.luau:523-529`), which already returns onScreen and distance. Optional server half: use `FireList` for players within a radius. Lead Dev should see this before the server half lands, because it changes what far players see. |
| 3 | **Med-High** | `client/Controllers/CombatFx.luau:571-598` `swingArc`, called at `:840` | Every swing by every visible fighter makes **4-7 Neon Parts, 4-7 Tweens and Debris**, but claims just one budget slot (0.2 s). M1 strings are the most common action in the game, so this is the biggest steady source of new instances in a crowded server. | Pool the arc segments. Use a shared pool of about 48 pre-made segments, hidden by setting Transparency 1 or parking them at a far CFrame, then reposition and reuse them. Or draw the arc as one Trail or Beam per fighter. Claim a budget slot per segment, or a weighted claim. Skip arcs for fighters that are off-screen or past the distance in finding 2. |
| 4 | **Med-High** | `client/Vfx/Auras.luau:540-640` `Auras.surge`, spun by `step()` at `:170-191` on RenderStepped (`:197`) | Each Surge aura makes up to about 88 welded Neon ring segments (rings at `:558/:563/:571/:576`), a **PointLight on every tier** (`:593`), 2 Beams and 2 emitters. Every frame, the code moves anchored pivots that have welded segments, which forces the welds to re-solve. Nothing caps how many auras run at once, and there's no distance check. Four players surging at the same time is plausible in a 16-player FFA. | (a) Cap full auras at about 2, picking the nearest or your own, and give the rest just the spark emitter. (b) No PointLight on Low tier or phones; it's dynamic light on a mobile GPU. (c) Make the segments anchored and move them all at once with `workspace:BulkMoveTo` (one call per frame), or spin fewer, bigger segments. (d) Skip the spin when off-screen. |
| 5 | **Med** | `server/Combat/ServerFx.luau:19-186`: `shell()`, `attachedBubble`, `cage`, `pebbles`, `drone`, `stuckChip`, `plateWall` | These FX parts are created **on the server**, so every one replicates to every client. Several are welded onto character roots (`:43`, `:87`, `:110-114`, `:129`), which adds parts to the player's physics assembly. Debris cleans them up later. That's more network traffic and more instance creation on all clients. | Move the purely visual ones (pebbles, drone, chips, bubble) to the client. Fire one small remote and let the client build from a pool. Keep on the server only what affects gameplay (the plate wall, if it blocks). Make sure every welded piece is `Massless`, `CanCollide=false`, `CanQuery=false` and `CanTouch=false`. |
| 6 | **Med** | `server/Combat/Hitboxes.luau:22-31` `rayParams()`, used by `castMap` (`:50`) and `lineOfSight` (`:41`). `server/Combat/Projectiles.luau:115` calls `castMap` **every Heartbeat for every projectile** | Each call builds a new `RaycastParams` and a fresh `Registry.models()` exclude table, so the server allocates and rebuilds the filter every frame for every projectile, plus once per line-of-sight check. That's cheap at 4 players but adds to GC pressure in a 16-player projectile spam. | Cache one `RaycastParams`. Rebuild `FilterDescendantsInstances` only when a fighter registers or unregisters, or when the effects folder changes, or at most every 0.5 s. Or move fighters and FX into a collision group the ray excludes. |
| 7 | **Med** | `client/UI/Hud.luau:821-880` (RenderStepped) | Every frame it writes about 15 GUI properties (Text, Size, Visible, colours) and calls `player:GetAttribute`, even when nothing changed. Writing a Text or Size property makes Roblox redo layout and text work. That's extra work on phones every frame. | Dirty-check: keep the last values in locals and write only when they change. Drive the meters from the existing `FighterState` updates, which arrive at 12 Hz, instead of every frame. Keep per-frame updates only for smoothly animated fills. |
| 8 | **Med-Low** | `client/Vfx/HitAudio.luau:72-96` (new emitter Part plus a Sound per hit, Debris). `client/Vfx/MoveAudio.luau:76` and `:256-276` (same pattern) | New Part and Sound instances on every hit and move sound. The MaxVoices cap (6/9/12 by tier, `shared/Config.luau:460`) limits how many play at once, but not how fast they're created and destroyed. | Pool them. Keep one hidden emitter Part with N Attachments, plus Sound objects you reuse per voice slot (set the SoundId and position, then call `:Play()`). This also helps when the ~26 CC0 sounds go live (that upload needs its own OK). |
| 9 | **Med-Low** | `client/Vfx/Feel.luau:210-247` `Feel.debris` | Every hit spawns new **unanchored** Parts, each with physics, a Tween and a `task.delay`. The count is capped by `FeelLogic.debrisBudget` per tier, but the client still simulates their physics. | Use the pooled pattern that `client/Vfx/FloorDebris.luau` already has. Or use anchored chips moved by a tween, with no physics. On Low tier, use 0-2 chips. |
| 10 | **Low** | `client/UI/Nameplates.luau:148-164` `tick()`, run every Heartbeat (`:172-178`) | Every frame, for every nameplate, it calls `FindFirstChildOfClass("Humanoid")` and writes `fill.Size` and the colour even when they haven't changed. With 15 billboards that's 30 or more property writes per frame. | Cache the Humanoid per plate. Update on `HealthChanged`, or compare against the last value before writing. |
| 11 | **Low** | `client/Controllers/CombatFx.luau:119-135` `steadyGlow`, `:137-159` `shockRing` | A new Part for each call. shockRing does claim budget, but it still creates and destroys a Part each time. | Pool them, using the same pool as finding 3. |
| 12 | **Low** | `client/Vfx/Feel.luau:393-410` `watchLanding` | Calls `RaycastParams.new()` on every landing instead of reusing one. | Make one params object per character and reuse it. |
| 13 | **Low (unverified)** | `client/Controllers/CombatFx.luau:987` (Stepped: `Stance.apply` and `applyPoses`), `:993` (RenderStepped: `updateShots`) | Pose work every frame. I didn't check whether it skips fighters that are off-screen or far away. | Confirm it skips them. If not, gate it with the distance and on-screen check from finding 2. |

## Checked and fine (no action)
- **RemoteEvent spam:** the combat remotes are rate-limited by a token bucket (`server/Services/CombatService.luau:709`, `fighter.actionBucket`). Releasing block is deliberately exempt (`:1091`). Hero select has its own bucket (`server/Services/HeroService.luau:175`, `:246`). `CameraService` `SetCameraFraming` has no limit, but it only writes when the mode changes, so spamming it is harmless.
- **State sync:** `syncState` (`CombatService.luau:931-990`) fires only to the owning player, at most 12 times a second (`Config.Net.StateRate`), and skips sends when nothing changed (dirty key).
- **Hit queries** are maths over `Registry.all()` (`Hitboxes.luau:53-160`), with no `GetPartBoundsInBox` calls. That's O(players) per query, which is fine at 16.
- **Pooled already:** `client/Vfx/FloorDebris.luau:203`; `VfxBudget` runs one shared heartbeat (`client/Vfx/VfxBudget.luau:970`); the hit smear uses a pooled Trail (`client/Vfx/HitVfx.luau:129`).
- **Connections:** the RenderStepped connections in `ConfirmBeat` (`:100`, `:129`) and `HeroIntro` (`:102-107`) disconnect, and `Auras` disconnects its driver when nothing is active (`:186-189`). I didn't find a connection leak.

## Suggested order for CRD
1. Review and merge `codex/perf-pass` (finding 1), with Lead Dev's go.
2. Add the distance and on-screen early-out (finding 2). It's one guard per handler, and the biggest win in a 16-player server.
3. Pool swingArc, shockRing and steadyGlow (findings 3 and 11).
4. Cap Surge auras and drop the PointLight on Low tier (finding 4).
5. Dirty-check the HUD (finding 7), then do the rest.
6. Re-run CRD's `tests/runtime/perf/brawl.luau` with 12-16 fighters, then do the phone FPS check in the private test place (needs Lead Dev's or Owner's yes) against the R340 bars.

Feeds: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch Readiness Checklist 2026-10-23|Launch Readiness Checklist]] · [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]]

## Roblox Dev notes (2026-10-23, 3:07 PM local)
These are short additions from the phone-picker and movement-hooks work. Nothing above was changed.
- **Picker, launch (P0-3):** r309-polish **7de5a9a** fixes 667×375 and 706×339.
  - **The fix still overlaps on 320-tall phones** (568×320 and 844×320, after the top bar): PLAY covers the stat bars by 10 px.
  - Remedy: put the role pill on the name line, and show the stats as one text line. Spec: [[Roblox/Research/Roblox Dev - Phone Picker Spec 2026-10-23]].
- **Movement hooks cost nothing while the flag is off.** On `roblox-dev/movement-hooks` 4248174, every MoveFeelService and MoveFeelInput path returns at the `active()` check first. There's no Heartbeat connection and no extra remote traffic.
  - The new `Run` remote only fires when the flag is on, and only when the run state changes. The gate also caps it at 8 toggles/s.
- **Shake with the flag on:** trauma adds up, so a 16-player brawl never stacks more than one shake. It's capped at 3° and skipped for spectators past 120 studs.
- **Branch hygiene:** `codex/movement-optin` 77b254b no longer merges cleanly into master. It's superseded by `movement-optin-rebased`, so leave it out of any merge list.
