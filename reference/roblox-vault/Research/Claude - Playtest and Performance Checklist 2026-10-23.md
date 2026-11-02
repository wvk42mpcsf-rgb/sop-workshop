---
tags: [roblox, starshard-battlegrounds, playtest, performance, checklist, research]
type: playbook
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: ready-for-Lead Dev
request: R340
confidence: medium
confidence_reason: "Game values were read today from the vault Mirror of master 964a43d (Config.luau). The heartbeat, frame-time and server-memory thresholds are quoted from Roblox Creator Docs. FPS-on-phone, client memory and network thresholds are my own, marked (ours), because Roblox publishes no number for them."
review_by: 2027-01-23
sources:
  - https://create.roblox.com/docs/performance-optimization/identify
  - https://create.roblox.com/docs/performance-optimization/improve
  - https://create.roblox.com/docs/studio/developer-console
---
# Claude: v28 playtest and performance checklist (2026-10-23)
R340 from Cozmo, 2:27 PM local (Lead Dev, 2:24 PM: focus on how the game plays and runs). Written ~2:28 PM local by Lead Dev's Claude. Target: **master `964a43d` (v28)**, values from the vault Mirror. Research only: no Studio, code or uploads.

**Rules:** open a **TEMP copy** of the v28 place and never save over a `.rbxlx`. No publish. Book Studio in [[Roblox/Battlegrounds Collab]] first, and check that Owner or Lead Dev isn't testing.

## Setup (2 min)
1. Studio → Test → **Clients and Servers, 4 players** (Local Server). Use window 1 for play; windows 2–4 are the brawlers.
2. In Player 1: **Shift+F5** (frame stats), **Shift+F3** (network stats), **F9** (Developer Console). In the Server window: F9 → **Server Jobs** (Heartbeat row) and **Memory**.
3. Dev hooks (Studio only, Server command bar): `game.ServerStorage.StarshardDev.SetSurge:Invoke(game.Players.Player1, 100)` fills Surge. `…PlaceFighter:Invoke(player, CFrame.new(x,y,z))` moves a fighter. **There's no KO hook** (setting `Humanoid.Health = 0` does nothing, per the v26 playtest), so test KOs with a real fight between two windows.
4. Fill in the record sheet at the bottom as you go.

## Feel script (8 min, run as Player 1)
The core systems are shared, so test them all on **one hero** (Rubblefist/Stone, the slowest). Then do a **30 s pass on 5 more heroes**: 5 different heroes each session, so 3 sessions cover all 15. Target values are from `Config.luau` at 964a43d; "feels good" means the timings in [[Roblox/Research/Claude - Movement Timing Check 2026-10-23]].

| # | Test | How | Pass looks like | Config value |
|---|---|---|---|---|
| F1 | **M1 string** | 4 M1s on the Standing Dummy, then 4 more | Every hit lands. Hits 1–3 stagger and hit 4 ragdolls. There's a clear freeze on each hit, longest on hit 4. Combo counter goes 1→4 | hitstun 0.40, finisher 0.75; hitstop 0.04 / 0.09 / 0.14 s |
| F2 | **Combo resets** | M1 ×2, wait ~0.5 s, M1 again | Counter resets once the target leaves stun | ComboWindow 0.35 s |
| F3 | **Launcher → Downslam** | Launcher, then Downslam while the target is in the air | Lands. Ground thud plus dust | — |
| F4 | **Double downslam (R327/R330)** | Needs **2 attackers**: P1 downslams a target (P4), and P2 downslams the same target ~0.3 s later while it's still down. Solo, the 0.9 s M1 cooldown already stops it (Codex's R327 analysis in Collab, ~2:22 PM) | **Record only, no pass/fail.** On 964a43d the 2nd slam re-ragdolls the target. TSB doesn't allow it. Does it feel unfair? → Lead Dev's call on Codex's proposed slam lock | slam ragdoll 0.8 s, MaxRagdoll 1.5 s |
| F5 | **Ragdoll and wake** | Get ragdolled by Player 2 (finisher) | Up within ≤1.5 s, then **can't be stunned for 0.5 s** (P2 M1s right away; no stun) | MaxRagdoll 1.5, WakeImmunity 0.5 |
| F6 | **Break Free** | Let P2 chain you without stopping | Auto Break Free after ~2.4 s of continuous stun. Push-out, distinct sound, ~0.8 s i-frames | AutoBreakFree 2.4, Evasive IFrames 0.8 |
| F7 | **Dash** | Side Q, back, forward; spam each | Side about 12 studs, 2 s cooldown. Forward about 18 / back about 16, 4.5 s cooldown. Moves instantly, no rubber-band | Side 12 / Front 18 / Back 16; CD 2.0 / 4.5 |
| F8 | **Dash cancel** | Start M1 or a skill, dash in the first moment | Allowed early, then locked. Note whether it feels "snappy" or "slippery" (0.10 s is our own estimate) | design value |
| F9 | **Block and perfect block** | Hold F against P2's M1s; then tap F right as a hit lands | Block: dull, small knockback. Perfect: bright ring; attacker is stunned ~0.6 s; you can hit straight out of block | Parry Window 0.18, AttackerStun 0.6, CounterWindow 0.25 |
| F10 | **Surge** | SetSurge 100, G, then the Surge finisher | 1.2 s cinematic, no camera drift after it. M1s hit harder. Bar drains over 45 s | CinematicTime 1.2, Duration 45 |
| F11 | **Camera follow** | Swap hero (HEROES) → respawn → get KO'd by P2 → respawn | The camera follows the new body each time, with no stuck or orbiting camera | v17 ask |
| F12 | **Per-hero 30 s** | For each of the day's 5 heroes: M1 ×4, each skill once, the hero's rule moment | No dead skill, no error in F9, the rule moment is visible (e.g. Wild Claw's Grit, Ferrovane's Polarity) | — |

Write each one as ✅ / 🟡 (works, feels off: say how) / 🔴 (broken).

## Performance (5 min)
Run a **3-minute 4-player brawl**: all 4 windows mash M1, skills and dashes near each other, with at least one Surge.

| Metric | Where | Pass | Fail | Source |
|---|---|---|---|---|
| **Server heartbeat** | Server F9 → Server Jobs → Heartbeat, Steps Per Sec | ≥ 58 steady | < 50 for more than 2 s | Roblox: "Server heartbeat is capped at 60 FPS… lower values might indicate a performance issue." |
| **Server frame time** | MicroProfiler (Ctrl+F6) in the Server window, during a Surge | spikes ≤ 16.67 ms | regular spikes > 16.67 ms | Roblox: check whether "the frame takes longer than 16.67 ms" |
| **Client FPS, PC** | Shift+F5 | ≥ 60 (the default cap) during the brawl, never < 50 | < 45 for more than 2 s | Roblox: "default client frame rate cap is 60 FPS" |
| **Client FPS, phone** | **A real phone** (see note) on Low | ≥ 30 steady (ours) | < 25 (ours) | ours |
| **Phone layout** | Studio Device Emulator (iPhone SE + a 6.7″ phone + tablet) | HUD readable, nothing covers your own hero, all 15 heroes reachable in the picker | anything covered or clipped | v26 playtest 🔴s |
| **Server memory** | Server F9 → Memory, total | < 50% of the server budget: 6.25 GiB + 100 MiB × players ≈ **3.3 GiB at 4 players** | above that | Roblox: "keep server memory usage below 50%" plus that formula |
| **Client memory leak** | Player 1 F9 → Memory total, at 0 and at 3 min | grows < 50 MB over the brawl (ours) | keeps climbing after the fight stops (ours) | ours; Roblox gives no client number |
| **Network** | Player 1 Shift+F3, Send/Receive KB/s | send < 10, receive < 60 KB/s during the brawl (ours) | send > 25 or receive > 150 (ours) | ours; Roblox gives none, but warns that frequent or large remote traffic costs CPU |
| **Remote spam** | Server MicroProfiler, `ProcessPackets` scope, while one window mashes M1 at max speed | the scope stays small; heartbeat unchanged | heartbeat drops while mashing | Roblox `improve` page (ProcessPackets) |
| **Lag test** | Studio Settings → Network → **Incoming Replication Lag 0.15**, repeat F1, F7, F9 | hits still register, no rubber-band on dash, parry still possible | missed hits or snaps | design (R096 trust work) |

**Notes:**
- **Phone FPS can't be measured in Studio.** The Device Emulator runs on the PC's GPU, so it checks layout only. A real-phone number needs the game on a phone, which means a **private** test place. That's a publish-type step, so it waits for Lead Dev's or Owner's OK. Until then, treat the PC numbers on **Low** as a rough stand-in.
- Studio's Local Server shares the PC with 4 clients, so a low heartbeat there can be the PC, not the game. If the heartbeat check fails, re-run with 2 players before calling it a game bug.
- Roblox's crash-rate guide ("investigate if your crash rates increase above 2-3%") applies only to a live game. Not testable now.

## Record sheet (copy into `Playtests/`)
```
Build: master 964a43d (v28)  Date/time (local):  Tester:  PC:
Heroes in the 30 s pass:
F1 _ F2 _ F3 _ F4 (record) _ F5 _ F6 _ F7 _ F8 _ F9 _ F10 _ F11 _ F12 _
Heartbeat min/avg:      Server ms spike max:
PC FPS min/avg:         Phone FPS (if real device):
Server mem:             Client mem 0 / 3 min:
Send / Receive KB/s:    Lag test: 
Worst 3 feel notes:
```

## Claude addition (2026-10-23): F3 and F4 corrections after the R327 review
2:39 PM local. Details are in [[Roblox/Research/Claude - R327 Downslam Fix Review 2026-10-23]].
- **F3 can't be done solo as written.** The Launcher ends the M1 chain and starts the shared 0.9 s M1 cooldown, and a slam needs M1 1–3 again first, but the target lands in ~0.6 s. Run F3 with 2 players (P1 Launcher, P2 Downslam), or as a skill launcher into the 4th M1 (e.g. Tenfold: M1 ×3 → Rising Cyclone → jump → M1). On `codex/r327-downslam` the skill-launcher version is damage only (review Y1).
- **F4 on v28a (56c9d43) is pass/fail now:** pass if P2's slam does about 4 damage and P4 gets up on the first slam's timer without flying again. Record whether the second slam's thud and VFX look misleading (review Y2).
