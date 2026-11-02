---
tags: [roblox, starshard-battlegrounds, animation, spec]
type: spec
created: 2026-10-22
owner: "[[Agents/Roblox Dev]]"
status: draft (first 9 clips built, not yet played in Studio)
---
# Starshard moveset animation spec v1 (Roblox Dev, 2026-10-22)
Index: [[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/README|Animations README]] · Timing: [[Battlegrounds Animation Timing Breakdown - Roblox Dev 2026-10-22]] · Brief: [[Owner Art Direction - Polish Pass 2026-10-22]] · Concepts: [[hero-rubblefist.jpg]], [[hero-cinderstreak.jpg]] · Plan: [[Visual Direction Plan]]

Written ~8:20–8:28 AM local by [[Agents/Roblox Dev]].
Every clip is original. Move names come from the hero data, which went through Claude's name clearance ([[Claude/Starshard Name Clearance 2026-10-22]]); clip names add the prefix `SSRD_`. No anime or Marvel names, poses or staging.
**Lengths and Hit times are the live game data** (`src/shared/Data/Heroes/*.luau`, `Config.luau` at `7797cbf`). If the data changes, these change with it.

## Rules for every clip
- **Priority:**
  - **Action:** attacks and skills.
  - **Action2:** dashes, and upper-body-only casts layered over running (later).
  - **Action3:** hit reactions, getup, guard break.
  - **Action4:** Surge activation.
  - **Idle** for idles and victory poses; walk and run stay in the default Animate script.
- **Loop:** only for holds that last a set time (hover, stances, block). Everything else plays once.
- **Markers (KeyframeMarker):**
  - `Windup`: start of anticipation.
  - `SmearOn` / `SmearOff` (value = limb): turn a Trail or Beam on that limb on and off.
  - `Hit` (one per `hits[]` entry, value = index).
  - `Release` (projectile spawn = `projectiles[1].at`).
  - `VFXStart` (value = effect name).
  - `IFramesEnd`.
  - `Recover`: the chain or cancel window opens.
  - Reactions use `Impact`.
- **The server never reads markers.** It uses `hits[].at` exactly as today. On the client, markers only drive VFX and sound.
- **Heroes share the M1 set and play it at their pace:**
  - Track speed = clip length / move duration (the validator prints it). Rubblefist 0.87, Cinderstreak 1.09, Shieldwright 1.00, Jadewind 1.05, Talonix 1.06, Ferrovane 0.95, Hexcharge 1.02, Skipstep 1.11.
  - Each hero's personality comes from per-hero variants later. Rubblefist and Cinderstreak are first, matching the concept art.
- **Kid-safe staging:**
  - Impacts are dust, sparks, stars and light rings; no blood, gore or KO "finishers".
  - Grabs are friendly (Big Hug is a bear hug and toss, never a choke).
  - Hexcharge's "hex" means hexagons: geometric light, no spell gestures, sigils or rune circles.

## Built now (v1, shared by every hero)
Files are on branch `roblox-dev/anims` (commit `aa567da`, worktree `/workspace/wt-roblox-dev-anims/animations/roblox-dev/`), not yet merged, summarized in [[Roblox Dev Animation Set v1 - Files and Import]], with the scripts copied in [[README|Animations/]]`scripts/`.

| Clip | Data move | Priority | Loop | Length | Markers |
|---|---|---|---|---|---|
| SSRD_M1_1_LeadJab | `*.M1.1` | Action | no | 0.32 s | Windup 0 · SmearOn 0.09 · Hit 0.12 · SmearOff 0.15 · Recover 0.24 |
| SSRD_M1_2_RearCross | `*.M1.2` | Action | no | 0.32 s | same |
| SSRD_M1_3_LeadHook | `*.M1.3` | Action | no | 0.32 s | same |
| SSRD_M1_4_StepStraight | `*.M1.4` | Action | no | 0.50 s | Windup · VFXStart ChargeGlint 0.09 · SmearOn 0.12 · Hit + VFXStart ImpactRing 0.16 · SmearOff 0.22 · Recover 0.34 |
| SSRD_M1_Launcher_RisingUpper | `*.M1.Launcher` | Action | no | 0.45 s | Windup · SmearOn 0.11 · Hit + VFXStart LiftGust 0.15 · SmearOff 0.20 · Recover 0.32 |
| SSRD_M1_Downslam_Hammer | `*.M1.Slam` | Action | no | 0.45 s | Windup · SmearOn 0.11 · Hit + VFXStart GroundCrack 0.15 · SmearOff 0.20 · Recover 0.32 |
| SSRD_Dash_Front_Strike | `Dash.Forward` | Action2 | no | 0.37 s | VFXStart DashDust 0 · IFramesEnd 0.15 · SmearOn 0.17 · Hit 0.22 · SmearOff 0.26 · Recover 0.32 |
| SSRD_HitReact_Front | M1 hit-stun | Action3 | no | 0.40 s | Impact 0 · Recover 0.30 |
| SSRD_Getup_KneelRise | Ragdoll end | Action3 | no | 0.50 s | VFXStart GetupDust 0 · Recover 0.40 |

**How they were made:** a Lune script (`build.luau`) turns pose tables (`poses.luau`) into R15 KeyframeSequence `.rbxmx` files. It re-times each clip so `Hit` lands on the move data.

**Checks:** `validate.luau` runs 4,303 checks; all pass, and it catches a broken priority or a moved Hit.
- Covers priority, loop, length, marker order, Hit time = data (±½ frame), Smear brackets Hit, the R15 pose tree, full-body keys, and per-hero speed.
- `preview.py` draws stick-figure strips. They use rough proportions, so they only check that poses read.

**Honest status:** blockouts made from tables. Nobody has played them in Studio. Expect foot sliding and some limb clipping, and the poses need polish. Lead Dev or Claude must import, review at 60 fps, polish and publish.

## Next: Rubblefist (Stone, Bruiser, Heavy). Rock armor plates, boulder fists, tattered cape
Feel: slow, planted, heavy hips, short hops. The cape follows through and settles 0.1 s after each move ends.

| Clip | Data move | Priority | Loop | Length | Hit / Release | Markers and notes |
|---|---|---|---|---|---|---|
| SSRD_Stone_Idle_ShoulderRoll | idle | Idle | yes | 2.4 s | none | Shoulder roll every loop (from the Plan); fists low |
| SSRD_Stone_M1_* variants | M1 set at pace 1.15 | Action | no | 0.37 / 0.58 s | 0.138 / 0.184 | Wider, slower arcs; finisher with armor on hits 3–4 is a two-fist hammer |
| SSRD_Stone_BoulderLob | Boulder Lob | Action | no | 0.60 s | Release 0.35 | Windup: rip a rock up from the ground (0–0.25 s) → overhead hold → throw. VFXStart RockRise |
| SSRD_Stone_GroundPound | Ground Pound | Action | no | 0.75 s | Hit 0.40 | Small hop (0–0.30), SmearOn 0.30, both fists down, Hit 0.40 + VFXStart Shockwave, hold 0.10, rise |
| SSRD_Stone_RockRoll | Rock Roll | Action | no | 0.60 s | Hit 0.35 | Tuck into a ball (0–0.10), roll body loop, Hit 0.35, unroll. VFXStart DustTrail |
| SSRD_Stone_BigHug | Big Hug | Action | no | 0.90 s | Hit 0.30 | Arms wide (0–0.20), Hit 0.30 hug, lift and toss (0.30–0.70) + VFXStart Toss, Recover 0.75 |
| SSRD_Stone_Surge_Landslide | Surge activation | Action4 | no | 1.2 s | none | Plates rise into the orbiting rock ring (Plan); fists slam, shockwave at 0.8–1.1 |
| SSRD_Stone_QuakeLine | Quake Line (Surge) | Action | no | 0.75 s | Hit 0.45 | Stomp line: lift knee to 0.35, SmearOn, stomp Hit 0.45 + VFXStart CrackLine |
| SSRD_Stone_MountainToss | Mountain Toss (Surge) | Action | no | 1.00 s | Hit 0.30 | Grab-launch: Hit 0.30, heave 0.30–0.80, VFXStart BoulderLift |
| SSRD_Stone_RubbleRain | Rubble Rain (Surge) | Action | no | 0.55 s | Release 0.25 | Both arms skyward, Release 0.25 |
| SSRD_Stone_PebbleShield | Pebble Shield (Surge) | Action2 | no | 0.30 s | none | Brace pose; VFXStart PebbleRing |
| SSRD_Stone_Victory | victory | Idle | no | 2.0 s | none | Cracks knuckles, dust falls off the plates |

## Next: Cinderstreak (Ember, Speedster, Light). Jacket, flame-cape scarf, orange visor
Feel: bouncy toes (Plan), whippy limbs, spins. The scarf trail is the smear.

| Clip | Data move | Priority | Loop | Length | Hit / Release | Markers and notes |
|---|---|---|---|---|---|---|
| SSRD_Ember_Idle_ToeBounce | idle | Idle | yes | 1.6 s | none | Toe bounce |
| SSRD_Ember_M1_* variants | M1 set at pace 0.92 | Action | no | 0.29 / 0.46 s | 0.110 / 0.147 | Kick in hit 3, spinning heel finisher |
| SSRD_Ember_EmberShot | Ember Shot | Action2 (upper body) | no | 0.40 s | Release 0.12 | Snap-flick from the hip, legs keep running. Fires 3 spread shots |
| SSRD_Ember_BlazeDash | Blaze Dash | Action | no | 0.50 s | Hit 0.22 | Sprinter lean, SmearOn at 0 (scarf), Hit 0.22 shoulder-pass, VFXStart EmberTrail |
| SSRD_Ember_FlareHover_Loop | Flare Hover | Action | yes | 0.8 s loop, for the 3 s status | none | Knees tucked, arms out, scarf flaps; 0.20 s entry clip `…_Enter` |
| SSRD_Ember_CometDive | Comet Dive | Action | no | 0.75 s | Hit 0.45 | Hop up (0–0.25), flip, SmearOn 0.35, dive kick Hit 0.45 + VFXStart Crater |
| SSRD_Ember_Surge_Wildfire | Surge activation | Action4 | no | 1.2 s | none | Scarf becomes the flame cape (Plan); spin and pose at 0.8 |
| SSRD_Ember_EmberRain | Ember Rain (Surge) | Action | no | 0.50 s | Release 0.15 | Leap and overhead flick |
| SSRD_Ember_FireRing | Fire Ring (Surge) | Action | no | 0.55 s | Hit 0.30 | Spin kick, ring VFX at Hit |
| SSRD_Ember_MeteorLoop | Meteor Loop (Surge) | Action | no | 0.60 s | Hit 0.20, 0.42 | Loop-the-loop: two Hit markers (1, 2) |
| SSRD_Ember_Starburst | Starburst (Surge finisher) | Action | no | 1.10 s | Hit 0.80 | 0.8 s rising charge with a held silhouette, burst Hit 0.80 |

## Later: other heroes (lengths and Hit/Release from data; same rules)
Projectile skills get `Release` at the spawn time. Self or status moves loop for their status time.
- **Shieldwright** (hex buckler, Bruiser):
  - Ricochet Buckler (0.45, Release 0.18)
  - Shield Charge (0.65, Hit 0.30)
  - Rally Stance (0.25 entry, then a loop for the 1.5 s counter)
  - Dawn Slam (0.85, Hit 0.55)
  - Surge Golden Hour: Sunrise Barrage (0.85, Hits 0.15/0.25/0.35/0.45/0.60), Unbroken (0.20), Buckler Storm (0.50, Release 0.20), Daybreak Drop (1.00, Hit 0.70)
- **Prismshade** (Controller):
  - Bubble (0.25, then a 4 s shield loop)
  - Field Shove (0.50, Hit 0.25)
  - Fade (0.20, 2.5 s fade loop)
  - Glass Cage (0.60, Hit 0.35)
  - Surge Clear Sky: Dome (0.30), Crush Field (0.80, Hit 0.50), Mirror Field (0.20), Prism Burst (0.60, Release 0.25)
- **Jadewind** (long spear and coat tails, Striker):
  - Gust Dash (0.45, Hit 0.20)
  - Gale Lance (0.50, Release 0.18)
  - Orbit Dance (0.70, Hits 0.20/0.45)
  - Rising Cyclone (0.65, Hit 0.30)
  - Surge Spiral Gale: Cyclone Barrage (0.70, Hits 0.15/0.30/0.50), Sky Lance (0.55, Release 0.20), Wind Wall (0.25), Spiral Gale (1.15, Hit 0.85)
- **Talonix** (sleek tech, panther-neutral):
  - Wallrun (0.45, loop while running)
  - Tag Drone (0.35, Release 0.16)
  - Chain Dash (0.60, Hit 0.22)
  - Drone Dive (0.75, Hit 0.48)
  - Surge Overclock: Drone Swarm Cage (0.70, Hit 0.42), Hunter Drones (0.45, Release 0.20), Circuit Chain (0.70, Hit 0.20), Skyline Drop (0.90, Hit 0.58)
- **Ferrovane** (Controller, Heavy):
  - Surf Plate (0.50, Hit 0.28)
  - Magnetic Yank (0.55, Hit 0.32)
  - Plate Guard (0.30, then a 2 s shield loop)
  - Scrap Storm (0.60, Release 0.25)
  - Surge Polarity: Railbreaker (0.65, Hit 0.32), Magnet Lock (0.65, Hit 0.35), Field Flip (0.30), Ferro Crush (0.80, Hit 0.48)
- **Hexcharge** (Trickster; hexagon tech):
  - Sticky Chip (0.40, Release 0.20)
  - Bounce Burst (0.45, Release 0.22)
  - Spark Feint (0.30, 0.6 s fade)
  - Flash Burst (0.55, Hit 0.32)
  - Surge Chain Reaction: Cluster Charge (0.50, Release 0.20), Pinball Chips (0.50, Release 0.20), Hexfield (0.30), Grand Hex (0.90, Hit 0.58)
- **Skipstep** (Trickster, Light):
  - Blink Chain (0.30, Hit 0.05: no wind-up, so it reads as a teleport; add a 2F pre-flash in VFX)
  - Star Feint (0.30, 0.7 s fade)
  - Tail Trip (0.50, Hit 0.25)
  - Starlight Snare (0.60, Hit 0.35)
  - Surge Blue Comet: Comet Run (0.45, Hit 0.22), Star Volley (0.50, Release 0.20), Sky Skip (0.25), Constellation Crash (0.80, Hit 0.48)

**Shared clips still to make:**
- Side dash L/R (Action2, 0.22 + 0.10 s) and back dash
- Block hold (Action2, loop, upper body) and parry flash (Action3, 0.18 s)
- Guard break (Action3, 1.0 s = `GuardBreakStun`)
- Hit reaction back and side, and heavy stagger (Action3, 0.55 s = `SkillDefault`)
- Ragdoll-cancel burst (Action3, 0.3 s)
- Victory poses and select-screen intros

**Validator follow-ups:** support multi-Hit and Release clips, upper-body-only layered clips, and loops.
