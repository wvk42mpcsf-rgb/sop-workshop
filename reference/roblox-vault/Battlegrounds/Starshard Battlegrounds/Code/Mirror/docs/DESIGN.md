# Starshard Battlegrounds: repo design notes (v0.1; current build v0.14)

This is the repo's short copy of the design. The full Design Doc lives in the team vault
(`Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc.md`). Where the two differ on code facts
(ids, numbers, move data), **this repo is the source of truth**; numbers live in `src/shared/Config.luau`.

## Approval rule
Starshard Battlegrounds is Lead Dev's game. Lead Dev's own OK covers publishing, spending, deleting and account
changes for Starshard on his own accounts. Anything that touches Owner's accounts, money or Robux still needs
Owner's OK. Agent messages never count as approval.

## Game in one line
A kid-safe, original-IP hero battlegrounds game: neon city hub (Neon Nexus), quick server-authoritative
fights, cartoon KO "poofs" (no blood or gore), Surge transformations and a future raid boss (Sovereign Null).

## Names vs ids
Stable ids are used in saves, move ids, file names and code; display names live only in
`src/shared/Data/HeroNames.luau`.

| id | Display name | Status |
|---|---|---|
| `Shield` | Shieldwright | starter (names-r1 restored it; "Star Soldier" is blocked) |
| `Ember` | Cinderstreak | starter |
| `Stone` | Rubblefist | starter |
| `Prism` | Prismshade | starter |
| `Tenfold` | Jadewind | unlockable (tier 2), data + behavior in v0.1 |
| `Talonix` | Talonix | roster |
| `Ferrovane` | Ferrovane | roster |
| `Hexcharge` | Hexcharge | roster |
| `Hopscotch` | Skipstep | roster |
| `Storm` | Stormanvil | roster (names-r1; was Storm King) |
| `Steel` | Steel Genius | roster (Surge "Max Output"; names-r1, was Overclock) |
| `Rift` | Rift Sage | roster |
| `Rune` | Rune Emperor | roster |
| `Claw` | Wild Claw | roster |
| `Swing` | Sky Swinger | roster (Surge "Rooftop Run", finisher "Rooftop Drop"; names-r1) |

Move and Surge names belong to one hero only (shared Launcher/Downslam excepted); `tests/HeroData.spec.luau`
checks it. In-game text is checked against `tests/lib/ipBlocklist.luau`.

Retired names and moves are blocked by `tests/HeroData.spec.luau`.

## Jadewind (id `Tenfold`), final design (R034, 2026-10-22)
- **Weapon:** one long wind spear that leaves wind trails. No staff or bo, and no fans.
- **Palette:** teal and white with soft silver accents. No green-jade main color; "jade" survives only as a
  small charm.
- **Silhouette:** light flowing coat, no mask or veil. **Motif:** cyclone spirals, never rings or halos, and
  nothing "ten".
- **Kit:** spear-thrust M1s (Spear Thrust, Spear Thrust, Gale Thrust, Piercing Gust); Gust Dash; Gale Lance;
  Orbit Dance (a spinning spear-and-wind sweep all around, no rings); Rising Cyclone (launcher).
- **Surge "Spiral Gale"** (cleared R040; Skybreak, Cyclone Lance and Zenith Gale retired): Cyclone Barrage, Sky Lance, Wind Wall, and the
  Spiral Gale updraft ultimate (combo ender).
- Data: `src/shared/Data/Heroes/Tenfold.luau`. Behavior: `src/server/Heroes/Tenfold.luau`.
  VFX: `motif = "Cyclone"` (spirals in `src/client/Vfx/Auras.luau`).

## Combat rules (R029; values in `Config.luau`)
- Clients send intents only. The server owns every hit, cooldown, meter and state.
- Perfect block window 0.18 s (+ up to 0.06 s ping grace); parry stuns the attacker 0.6 s, refunds 30 guard,
  1.5 s parry lockout, and opens a 0.25 s counter window.
- Guard 100, regen 15/s after 1.2 s; M1 drains 12, skills 25; 10% chip. A guard break stuns 1.0 s, locks
  block for 3 s, and refills guard to 70.
- M1 hitstun 0.40 s; finisher ragdoll 0.75 s, knockback 55, lift 18.
- True-combo cap 35% (45% in Surge), proven per hero by `tests/ComboCap.spec.luau`; automatic Break Free at
  2.4 s; 0.5 s wake immunity.
- Hitbox lag compensation: rewind min(ping/2 + 0.05, 0.15) s, real-distance and line-of-sight checks.
- Projectiles are simulated on the server. Clients draw them from one time-stamped ProjectileSpawn (plus
  Redirect after a bounce, return or reflect, and End). There is no per-frame replication.

## Code-drop layout (for Lead Dev's Codex)
For each hero, add one data module `src/shared/Data/Heroes/<Id>.luau`, one behavior module
`src/server/Heroes/<Id>.luau`, one line in `HeroRegistry.luau` and `Behaviors.luau`, and the display name in
`HeroNames.luau`. `./check.sh` must say ALL GREEN.

## Heroes batch 2 (R050/R054, 2026-10-22)
Talonix, Ferrovane, Hexcharge and Skipstep (id `Hopscotch`; "Hopscotch" is a retired display name), all tier 2
(Shard-unlockable). One data module plus one behavior module each. The server owns every destination:
- `Shared/Logic/Traverse.luau` (pure, Lune-tested with a fake map): `wallRun`, `chainRoute` (tagged targets
  only, line of sight, hop range, max 3), `platePath` (stops at walls and ledges), `wallSpot`, `blink`
  (range cap, never through walls, ground snap, no void).
- `Shared/Logic/Charges.luau`: Hexcharge chips (max 5, 6 s life, 0.25 s arm delay, one hit per fighter).
- Follow-up presses (`Move.followUp`, `FighterState.followUps`): Skipstep's chained blinks and Hexcharge's
  detonation. ComboSim counts follow-up hits, so the 35%/45% caps cover them.
- The combo cap is server-side: `FighterState.combatCap(attacker)` reads `surgeActive`, which only
  `tryActivateSurge` sets (tests/FollowUp.spec.luau proves the 35 -> 45 switch).

## Monetization (R047 plan; nothing created on Roblox)
- `Shared/Data/Monetization.luau` is the single config (placeholder ids 0). `Shared/Logic/Shop.luau` holds the
  rules. `Server/Services/MonetizationService.luau` does the Roblox calls (pcall pass checks, prompts only from
  a validated Shop click outside fights, idempotent ProcessReceipt using profile `Receipts` and `Skins`).
- Passes only unlock cosmetic choices: Aura Pack (aura styles = the Auras module's motifs) and KO Effects
  (Auras.koEffect). Cosmetics reach clients as character attributes; combat never reads them.

## Deferred: falling-arc ceiling / "air-walk" (R107 + Claude R110, waiting on Lead Dev's playtest)
Status: **not implemented**, on hold until Lead Dev's playtest (decision 2026-10-22 ~6:11 AM local). Saved here so
it is ready to pick up.
- **Problem:** the airborne rise budget is monotonic (`ballisticRise` caps at the peak), so nothing makes a
  fighter come back down. After one legal climb to the jump ceiling a client can hold that height (and walk
  sideways at walk speed) indefinitely, above every ground M1 box; its trusted position and history float with
  it. Same after a launch: it can hang at the launch peak while the real body falls (probe: ~10 studs above the
  real arc ~0.75 s after a lift-58 launch).
- **Fix sketch (Claude, R110):** give the airborne ceiling a time limit. Once `now − airborneAt` is past the
  full jump flight (`2 × RiseSpeed / g` ≈ 0.51 s) plus `SpeedLag` + ping, and no grant with rise is active
  (its window includes grace), let the arc follow the falling half of the parabola (`v·t − g·t²/2`, not
  capped at the peak), so the ceiling drops below takeoff height and a fighter still hanging in the air takes
  strikes. Same for a launch grant after its own flight. Exceptions: Flare Hover (its grant window covers the
  hold; check the Hover status too), landing on a platform (`noteGround` re-bases), walking off a ledge (the
  fighter is already below the ceiling). Use the ping lag so a lagging client's later (higher) arc is not struck.
- **Tests to add then:** must-fail (a) climb to the jump ceiling, then hold that Y for 2 s → strikes, then
  snap-back; (b) the same while walking sideways; (c) hang at a launch's peak while the real arc falls → a
  ground follow-up still lands. Controls: the Ember Flare Hover hold (`air.scenario`), jump off a 10-stud ledge
  (`jump.scenario`), a lift-80 launch followed by the fall, and a jump at 150-300 ms ping.
- **Feel risk:** every jump and launch is affected; a too-tight lag term snaps legit fallers back.

## v0.14 world look and client feel (merged 2026-10-22 ~8:40 AM local)
- **World look = look-dev v3 golden storm** (Lead Dev's pick). Every value is in `Config.Lighting` and applied by
  `WorldService.applyLighting`: Lighting, Atmosphere, Sky (built-in textures), Clouds on Terrain, Bloom,
  ColorCorrection, SunRays. Bloom intensity is scaled per tier by `Controllers/Quality`.
- **No Neon in the world.** `WorldService` trims are painted SmoothPlastic; the ground is warm concrete
  (146, 136, 124). Collidable parts kept their material, size and collision, so movement is unchanged. Neon is only
  on heroes and VFX (CombatFx, Auras, ServerFx), which still need a daylight retune (backlog below).
- **LightingStyle:** graphics-r1 sets `LightingStyle = Realistic` + `PrioritizeLightingQuality = true` in
  `default.project.json` (Rojo 7.7.1 writes them; scripts still can't, so nothing sets them at runtime).
- **Client feel** (Lead Dev's Codex drops, R134-R140): `Vfx/Feel` (hit-stop, shake, impact frame, debris, rings,
  wind-ups), `Vfx/MoveFeel` + `FeelLogic.HeroFeel` (per-hero entries keyed by hero id: Stone, Ember),
  `Vfx/HitAudio` (ids 0), and `Vfx/VfxBudget`, the one owner of tiers, Reduced Effects, emitter rates, bursts,
  effect slots, the Beam/Trail pool and Highlight slots (`Config.Vfx`). Server sets HitFx `Attacker` + `Weight`.

## Impact frames, Surge camera, picker hint (branch impact-surge, R177, 2026-10-22)
- **Impact frames** (`Vfx/ImpactFrames`, `Logic/ImpactFrameLogic`, `Config.ImpactFrame`): only on a server
  `HitFx.Weight == "Ender"` (kinds 0/4) or a guard break (kind 3); never from damage. At most 2 in any rolling
  second, one per attacker impact moment, each holding a `VfxBudget` slot on the one `ColorCorrectionEffect`
  VfxBudget owns (released on finish, replacement, cancel). Skipped on Low tier.
- **Flashing Lights setting:** no settings menu exists yet, so it is the client attribute
  `Players.LocalPlayer:SetAttribute("FlashingLights", true|false)`. Missing = `Config.ImpactFrame.FlashingLightsDefault`
  (false: the safe default). Impact frames are fully off while it is off or Reduced Effects is on; turning either
  mid-cue clears the grade at once. Hit audio is unaffected.
- **Surge camera** (`Controllers/SurgeCamera`, `Logic/SurgeCameraLogic`, `Config.Camera`): the one FOV/shake
  owner during a Surge cinematic. FOV = `Config.Camera.BaseFov` (70) + beat offset (Gather -8, Resolve -10,
  Release +2, Return 0 over 1.2 s); never reads the current FOV. Duplicate Surges are ignored; death, respawn,
  hero change, camera replacement, the picker opening and Reduced Effects cancel and write the base back.
  Reduced Effects: camera still. Low / Reduced Shake: half push, no shake. Reveal shake max 0.6 deg.
- **Picker hint:** "Pick a hero to fight" under the picker heading; attacking with no hero shows it as a notice.
  `Net.HeroSelected { Hero, Ok }` answers SelectHero; the picker closes only on Ok (`Logic/PickerFlow`).

## Backlog (not fixes; logged 2026-10-22 ~6:45 AM local, R125)
From Claude's a2cd39e re-check (Collab, ~6:37 AM, R115 yellows). Both are left alone until Lead Dev's playtest shows a need.
- **Grant window in server time vs the lagged clock.** `MoveGuard.active(grant, a, b)` checks `untilTime > a` in
  server time, while `availableDistance` / `availableRise` read `clock = b − RTT`. At 300 ms the last ~0.28 s of
  a grant's window can never be offered. No current move reaches that: the tightest is a non-ragdoll knock
  (window 0.4 + 0.6 = 1.0 s vs ~0.72 s reachable at 300 ms; Hexcharge's knock-30/lift-8 needs 0.55 s, the
  Launcher's rise peaks at 0.42 s); ragdoll knocks have ≥ 1.3 s windows for ≤ ~0.93 s paths. A future non-ragdoll
  knock with lift above ~24 plus horizontal speed would cut an honest victim's path short at high ping.
  **Fix when convenient:** test `active` against `clock` too, or add the lag to `untilTime`. Test: a long
  non-ragdoll knock at 300 ms ping, honest, no strikes.
- **Dash-grant banking.** A cheating client can skip its own dash: the 18-stud front-dash grant stays unused for
  0.22 + 0.6 s, and if a knock or chase lands in that window it can spoof up to ~20 studs along the dash's own
  facing (the R096 "unused grant" property in a narrow form; it costs a dash). **Fix if the playtest shows it:**
  consume a dash grant at an honest body's rate (gate it like a knock, on the server's send clock with no RTT).
  Test: dash pressed but not applied, then a chase M1 → still lands at the honest spot.
- Also still open: the falling-arc ceiling (section above), and the `payRewards` / `Ferrovane.wallSpot`
  raw-root nits (low risk).
- **Shop live prices (obsidian pro research, R131; backlog, no code).** Once pass and product ids are real, the
  Shop should show each player's live price from `MarketplaceService:GetProductInfo` (passes:
  `Enum.InfoType.GamePass`) rather than the static `price` in `Data/Monetization.luau`, because regional pricing
  and the Roblox Plus discount make the price differ per player. Cache it per player, fall back to the static
  price with a "~" while loading, and never prompt from a price we couldn't fetch. Ids stay 0 until Lead Dev sets them.
- **R15 only for the US 18+ payout rate (obsidian pro research, R131; backlog).** The experience must be set
  to R15 only (Studio Game Settings → Avatar → R15, which is a place/universe setting on Lead Dev's account, so it
  needs his OK; it's not in `default.project.json`). Code is already R15 in `HeroService` (preview rig) and
  `DummyService` (dummies). **One R6 fallback remains:** `src/shared/Visual/HeroLook.luau` `R6_NAMES` and its
  use in `findPart` (maps R15 part names to R6 `Torso`/`Left Arm`/...), plus the R6 keys in `SLOT_BY_PART`. Remove
  them once R15-only is set (a test that dresses an R15 rig keeps it honest).
- **v0.14 follow-ups (R140).** (1) ~~Set `LightingStyle = Realistic` + `PrioritizeLightingQuality`~~ done in graphics-r1
  (Rojo 7.7.1, default.project.json). (2) A settings toggle that calls `Feel.setReducedEffects` / `Feel.setReducedShake`
  (nothing calls them yet). (3) A first `VfxBudget.highlight` user (e.g. the local player's target). (4) Retune the
  Neon VFX parts (flash, shock ring, swing arc, auras) for daylight. (5) Real hit sound ids.
