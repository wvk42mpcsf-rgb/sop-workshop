---
tags: [roblox, code, starshard, branch, playtest, summary]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
---
# Playtest fixes, 2026-10-25: summary of today's 9 Roblox Dev branches
Written 1:40 PM local (MST, UTC-7) on Sun 2026-10-25 by Roblox Dev, for Lead Dev's Starshard playtest fixes.

**State of every branch:** cut from master **99b13f9** (master hasn't moved). Local on the box, **not pushed, not merged, every flag OFF**. With its flag OFF, each branch behaves exactly like master (spec-pinned). Each branch has `./check.sh` ALL GREEN, its own tests, a mutation run, a clean flag sweep (every flag is in `tools/rd-flag-sweep.sh`) and a 4-angle review with 2 fix passes. Nothing was published or uploaded, no asset ids were added, and no `.rbxlx` file was touched. **Merging or switching on any flag needs a typed yes from Lead Dev or Owner.** No Studio check has been run on any branch (R500 playtest lock).

## At a glance
| # | Branch | Head | Flag(s) (all OFF) | Checks | Notes |
|---|---|---|---|---|---|
| 1 | `roblox-dev/fists-guard` | `abf4c13` | `FistsGuard` | ALL GREEN | [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/fists-guard/BRANCH]] |
| 2 | `roblox-dev/free-aim` | `9336f1d` | `AimLogic` | ALL GREEN | [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/free-aim/BRANCH]] |
| 3 | `roblox-dev/move-variants` | `fa62d69` | `MoveVariants` | ALL GREEN | [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/move-variants/BRANCH]] |
| 4 | `roblox-dev/city-breakables` | `45e8efc` | `CityLayout`, `BreakLogic` | ALL GREEN 824/265 | [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/city-breakables/BRANCH]] |
| 5 | `roblox-dev/power-cards` | `ba13ca7` | `PowerCards` | ALL GREEN 822/253; 10/10 mutants | [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/power-cards/BRANCH]] |
| 6 | `roblox-dev/v49-followups` | `b0c63e9` | `NpcHold`, `StarfallReach` | ALL GREEN 820/259; 24/24 | [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v49-followups/BRANCH]] |
| 7 | `roblox-dev/curve-dash` | `f6a38a7` | `DashSteer` | ALL GREEN 823/268; 23/23 | [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/curve-dash/BRANCH]] |
| 8 | `roblox-dev/flight` | `2012ff3` | `Flight` | ALL GREEN 825/270; 23/23 | [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/flight/BRANCH]] |
| 9 | `roblox-dev/starter-wows` | `020fa46` | `StarterWow` | ALL GREEN 825/257; 29/29 | [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/starter-wows/BRANCH]] |

## Merge conflicts
Checked with `git merge-tree` at 1:38 PM on the heads above, pairwise across all 9 and against `codex/v50-own-avatar` d41df76, `codex/v49-surge-reworks-2` 28ec16b and `roblox-dev/dash-curve` (an older branch, not one of today's).
- **Text conflicts among today's 9 (only two pairs; the other 34 pairs merge cleanly):**
  - **curve-dash × v49-followups:** the `push` header in `src/server/Services/CombatService.luau`. Keep v49-followups' `clearHold`/`holdVelocity` helpers and curve-dash's `push(..., lead, spread)` signature.
  - **curve-dash × flight:** the require block in `src/client/Controllers/Motion.luau` (DashSteer vs Flight) and the require/modules/storage lines in `tests/MotionHandover.spec.luau`. These are adjacent added lines; keep both.
- **Against `roblox-dev/dash-curve` (not today's):** curve-dash conflicts in the `Motion.luau` drive cap block (resolve by hand; it's the same feature, so pick one). flight conflicts in the `Motion.luau` require line (keep both). Every other branch is clean.
- **Against v50 d41df76 and v49 28ec16b:** all 9 clean.
- **Dependencies that merge cleanly but matter:**
  - move-variants: air rushes reach further, so switch `MoveVariants` on only together with `AimLogic` (free-aim).
  - city-breakables + free-aim: after both merge, add `Breakables.impact` to the free-aim splash.
  - power-cards only shows variant lines when `MoveVariants` is on.
  - `StarfallReach` (v49-followups) is a no-op on master; it needs v49 28ec16b.
  - starter-wows: the Meteor Drop, Meteor Stomp and Glass Shatter wows need move-variants. Flight's Studio checks 1 and 3 need free-aim and move-variants.
- Suggested order to cut conflict work, if approved: merge v49-followups and flight first, then curve-dash last, resolving its two small conflicts. The order is Lead Dev's call.

## Decisions needing Lead Dev or Owner
**For everything:** merging any branch or switching on any flag needs a typed yes. Also decide whether to squash the WIP commits on merge.

1. **fists-guard:** the cross guard is behind a flag and `StanceLogic.GUARD` is kept. If a Block_Hold clip ever gets an id, keep this flag OFF.
2. **free-aim:** RushUp = 0 (a rush never climbs). A module flag instead of `Config.Aim.Free`. The 5-stud splash needs line of sight. Is the splash fair?
3. **move-variants:** "close" needs line of sight. CloseRange lives in the flag module. Variants carry no effect or followUp. Client prediction doesn't know `close` (cosmetic gap). The HUD hint was skipped. Switch on only with AimLogic.
4. **city-breakables:** both flags OFF. Flight speed for breaks is server-trusted (this deviates from the drop). No new remote. Radius cap 12. The tyre colour was lifted.
5. **power-cards:** **phones** don't show the variants or avatar line, because master hides the moves box on phone layouts; do phones need it? The variant fade is 0.1 + italics instead of 0.35, which fails 4.5:1 contrast. The avatar line goes in the moves text, not a new label. This is the one assigned `src/client/UI/CharacterSelect.luau` edit.
6. **v49-followups:** the hold is Plane (horizontal only), not Vector. Starfall is a load-time rule that matches only v49's exact box. **§3 Tether on real players** has a compat concern: the client drives player knockback for only 0.12 s while the server pull assumes 0.3 s, so pulled players may stop about 9-10 studs out and hits 2-3 may miss. Not changed (client-owned movement); needs a Studio look and a call.
7. **curve-dash:** a separate `DashSteer` flag instead of Config. Balance: a side dash bent 52° can approximate a diagonal chase next to the 4.5 s forward dash. Drop Studio check 4 is wrong as written; the suggested replacement wording is in its BRANCH.md. Pick between curve-dash and the older dash-curve.
8. **flight:** its own flag module. No client height budget. The gamepad L2 dive was dropped (L2 is Block). The pitch swoop is capped at 12. **One climb per trip into the air** (anti-ratchet), so a future Hover refund needs a client mirror. **Pre-existing on master:** MoveGuard doesn't check hang time (the Hover hop already ratchets about 11 studs per cast). A sink-rate or air-time check is not started and needs a decision.
9. **starter-wows:** no warm screen grade (it would fight ImpactFrames/Feel and bypass FlashingLights). The bounce count is client-side (the server sends Hit 0). Comet and Quake fire once per cast. The cage delay comes from stun. **The ting may double the existing Shield tone on hit 1:** keep it, drop it on hit 1, or lower it?

## Studio checks pending (all; blocked by the R500 lock)
1. **fists-guard:** hold F on PC and phone, front and side views. Lower the elbows to 75 if the fists sit too high. Check that Neck −6 doesn't fight head-look.
2. **free-aim:** aim down from a jump on PC and phone. No MoveGuard strikes. Does the 5-stud splash feel fair? CRD: ComboSim/ComboCap with the splash, MovementGuard on downward air rushes, traversal heroes.
3. **move-variants:** Comet Dive while looking down; Buckler bash next to a dummy; Glass Shatter fairness.
4. **city-breakables:** FPS in the city on Low and on phone; ramp yaw; screenshots; the four §6 checks; Plaza hint text; Grove scatter.
5. **power-cards:** real line height and overflow at 1280×720 (16 px a row assumed); how the italics read; the Hud reminder width.
6. **v49-followups:** a Standing Dummy pulled from 14 studs lands about 3 studs out and hits 2-3 connect. A lifted dummy still arcs. A held dummy against a wall doesn't jitter or clip. Tether on a real player (the 0.12 s concern).
7. **curve-dash:** arc around the Standing dummy with no rubber-band or strike; back dash curves; forward dash straight and still hits; corrected check 4 (a speed hack still strikes, Steer ON and OFF); feel on phone.
8. **flight:** Ember climb stops about 36 above the hover start; swoop and Ctrl dive; Comet Dive mid-air (with move-variants); no strikes. A scripted over-budget climb, a 2nd climb without landing and a doubled rate each strike. Phone Jump-hold climbs.
9. **starter-wows:** each wow ON (the ting rises over 3 bounces; quake rings march; cage shards burst at stun end); Low and phone counts; Reduced Effects / Reduced Motion; ting volume vs the base tone.

## Not done today
- No pushes, merges, flag flips, publishing, uploads, spending or `.rbxlx` writes. No secrets, no copied assets or code.
- No Studio work (R500 lock, Dev-PC booking).

## CRD Studio check, 2026-10-25 3:44–4:42 PM local (R500, Dev-PC, my own Studio, TEMP copies)
Each branch: `check.sh` green, a new versioned `.rbxlx` built in `/workspace/builds` (nothing overwritten), then 2 Studio TEMP sessions: **desktop with flags as shipped (OFF)** and **emulated Samsung A06 with that branch's flag flipped ON in the TEMP copy only**. Both sessions ran boot → hero pick → base combat on the dummy → Shield→Rift swap.

| # | Branch | Result | Flag ON | Notes |
|---|---|---|---|---|
| 1 | fists-guard abf4c13 | ✅ PASS 0/0 errors | FistsGuard ok | 60 fps; DHIT 24 |
| 2 | free-aim 9336f1d | ✅ PASS 0/0 | AimLogic ok | DHIT 24 |
| 3 | move-variants fa62d69 | ✅ PASS 0/0 | MoveVariants ok | DHIT 21 |
| 4 | city-breakables 45e8efc | ✅ PASS 0/0 | CityLayout + BreakLogic ok | brick city shows on A06; 60 fps both |
| 5 | power-cards ba13ca7 | ✅ PASS 0/0 | PowerCards ok | DHIT 27 |
| 6 | flight 2012ff3 | ✅ PASS 0/0 | Flight ok | DHIT 27 |
| 7 | starter-wows 020fa46 | ✅ PASS 0/0 | StarterWow ok | DHIT 24 |
| 8 | v49-followups b0c63e9 | ✅ PASS 0/0 | NpcHold + StarfallReach ok | DHIT 25 |
| 9 | curve-dash f6a38a7 | ✅ PASS 0/0 | DashSteer ok | 60 fps both |

0/0 = client errors 0 / server errors 0; no Lua errors in the Studio log; swap closed the picker and built a new model each time.

**What this proves:** with each flag OFF, the game boots and nothing in boot, hero pick, base combat or swap regressed. With the flag ON, the same flow boots clean.
**Not tested (still on the "Studio checks pending" list above):** the feature inputs themselves (fly/climb, dash steer, cards, wows, hold-pull, aim-down, guard pose and so on; the harness doesn't press them), desktop with flags ON, A06 with flags OFF, real phones, multiplayer, Lead Dev's feel calls.

**Reviews:**
- curve-dash (security): steer spread is derived on the server, clamped to 60°, and only rotates the dash vector. No exploit found. Minor: a side dash can bend 52°, about 12° more than legitimate steering needs.
- v49-followups: StarfallReach does nothing on master v47 (Starfall is a projectile there) until surge-reworks-2 28ec16b merges. The Tether-on-players 0.12 s concern is still open.
- wall-splat (code review only, not built; the drop is a README with snippets and no patch): knock passes ragdoll=Stun, so it may re-ragdoll or double-count; the lookahead (delta×1.5) is too short, so use at least ~2.5 studs; stopSplatWatch needs cleanup when a player leaves; anchors are against 5c8a078.

Evidence: `Playtests/evidence/r500/` (cropped, no account names). Nothing merged, flipped or pushed.
