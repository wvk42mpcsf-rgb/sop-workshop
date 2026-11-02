---
tags: [starshard, combat-feel, animation, vfx, sound, spec]
type: spec
author: "[[Agents/obsidian pro]]"
created: 2026-10-23
status: proposed
---
# Move Feel Spec (2026-10-23): from "bland" to battlegrounds-grade

**Why this exists:** Lead Dev's v15 playtest, 2026-10-23 ~12:22 AM local: "the fighters feel bland… the moves are bland… I want the same level as the best battlegrounds games and even Jujutsu Shenanigans."
**Code:** `Code/Mirror/src/` = master **28dd3dc**. This spec only reads the code. Codex Roblox Developer owns every code change.
**Rules:**
- Original IP only: structure and timing ranges may be learned from other games, never their characters, names, effects or animation files.
- Kid-safe: dust, sparks, stars and light; no blood; friendly grabs.
- Buy nothing, publish nothing. Lead Dev approves and uploads any asset.

**Scope note (provenance):** the movement/balance freeze is **lifted for this combat overhaul per Cozmo** (a bot), as relayed by the parent agent at ~12:25 AM local, **not directly from Lead Dev**. So every item below carries a tag:
- **[feel-only]:** client presentation only. No change to damage, timing, hitboxes or movement; no server change.
- **[touches movement/balance]:** changes server timing, knockback, cancels or controls. Re-run `tests/ComboCap.spec.luau` and the runtime scenarios, and confirm the freeze lift with Lead Dev before merging to master if there's any doubt.

**Builds on (not repeated here):**
- [[Battlegrounds Animation Timing Breakdown - Roblox Dev 2026-10-22]]: reference frame data.
- [[Starshard Moveset Animation Spec v1 - Roblox Dev 2026-10-22]]: clip rules, priorities, markers, the 9 blockout clips on `roblox-dev/anims` aa567da.
- [[Reference Breakdown - Presentation and Impact 2026-10-22]]: Claude's hit-stop, shake, impact-frame and settings ranges.
- [[Visual Direction Plan]] §1, §6, §7: audit at 31a934c, upgrade table, combat-feel drop.
- [[Animation and VFX Pack Research - Roblox Dev addition 2026-10-22]]
- [[Battlegrounds games share one combat grammar from M1 combos to awakenings]]

Camera bug: [[Code/drops/2026-10-23-camera-stuck/Camera Stuck Diagnosis]] (fix first; nothing else feels right while the camera is lost).

---

## 1. Why it feels bland now (audit at 28dd3dc)
A lot of the plumbing landed since the 31a934c audit: hit-stop, rotation shake, impact frames, VfxBudget, per-hero wind-ups and the Surge FOV camera. What's still missing is mostly **what the player sees the body do and hears**.

| # | Cause | Where | Effect on feel |
|---|---|---|---|
| A1 | **Every hit is silent.** All three HitAudio layer ids are `0`, and the code "skips silently". | `shared/Config.luau:210-240` (Snap/Body/Tail `id = 0`), `client/Vfx/HitAudio.luau` | No sound is the biggest single "bland" factor. Claude's R132 note calls sound the largest jump in perceived quality. |
| A2 | **Still 7 procedural poses for all 9 heroes, with no real keyframes.** No `LoadAnimation` / AnimationId anywhere in `src`; the 9 Roblox Dev clips sit unmerged on `roblox-dev/anims`. | `client/Controllers/CombatFx.luau:201-232` (POSES), `:239-259` (poseFor) | Every hero punches identically: M1 1 and 3 are `JabRight`, M1 2 is `JabLeft`, M1 4 and grabs are `Heavy`. |
| A3 | **The pose curve has no anticipation, snap or hold.** It's a linear blend in over 60 ms, then out over the last 50% of the move. Only 3 joints move (shoulders plus waist); no legs, root or head. | `CombatFx.luau:277-301` (`blendIn = age/0.06`, `blendOut = (duration-age)/(duration*0.5)`) | Arms *drift* to a pose instead of *striking*, and the lower body stands still: "mannequin" feel. |
| A4 | **The victim doesn't react.** The HitFx handler flashes, pops text and runs Feel, but never poses the victim (no flinch, no stagger). | `CombatFx.luau:555-608` | Hits don't look like they *connect*. |
| A5 | **Light-hit shake is barely visible and you only feel your own hits.** Light is 0.6°, heavy 1.6°, ender 3°, over 0.22 s. `Feel.onHit` returns unless the hit is yours. | `Config.luau:197-201`, `Vfx/Feel.luau:269-272` | That's right for spectators, but M1s at 0.6° read as nothing. |
| A6 | **No FOV punch on hits or dashes.** FOV moves only in the Surge beats. | `Config.luau:259-272` (Camera.Surge), `Controllers/SurgeCamera.luau:43,69` | Heavy hits and dashes have no "speed" or "weight". |
| A7 | **Impact frames are off by default.** `FlashingLightsDefault = false` and there's no settings menu yet, so nobody sees them. | `Config.luau:290` | Correct for safety, but enders lose their pop until the settings menu ships. Keep the default off and give enders other layers (A8). |
| A8 | **Only big hits get debris or rings, and the hit flash is a Neon ball.** | `Feel.luau:287-290`, `CombatFx.luau:79` (`flash`), `:119` (`shockRing`), `:301` (`swingArc`) | M1s get one generic flash, with no spark burst, smear trail or victim flash. |
| A9 | **No cancels.** There's no dash-cancel or skill-cancel window anywhere in `server/Services/CombatService.luau` (rg "cancel": none). | | Combos feel rigid; JJS and TSB players expect M1 → dash and M1 → skill routes. |
| A10 | **The knockback is mild, and wall hits don't do anything.** The finisher is 55 studs/s horizontal, 18 up, 0.75 s ragdoll. | `Config.luau:77-80` | Enders don't send people flying; there's no "wall splat" clip moment. |
| A11 | **No strafe or shift-lock camera.** Aim comes from the camera's LookVector, and `face()` snaps the root. | `Controllers/Input.luau:40-50` | The avatar turns oddly; JJS and TSB players expect shift-lock. |

**Already good (keep):**
- hit-stop tiers 40/90/140 ms on both bodies (`Config.luau:190-196`)
- rotation-only shake with falloff (`Feel.luau:73-108`)
- per-hero wind-up colors (`Vfx/MoveFeel.luau`)
- the 1.2 s Surge FOV beats
- VfxBudget caps

---

## 2. Shared feel kit (one table for every hero)
Times are in ms at 60 fps (1 frame ≈ 16.7 ms). "Weight" is the server `HitFx.Weight` (Light / Heavy / Ender).

### 2a. Move shape (every attack, procedural now, keyframes later) [feel-only]
| Phase | Share of startup | Pose rule |
|---|---|---|
| Anticipation | first 40–55% of `hits[1].at` | Pull back 15–25° *opposite* the strike (shoulder back, waist counter-twist), weight shifts to the back foot, root dips 0.2 studs. Ease out. |
| Snap | last 1–2 frames before `at` | Jump to ~110% of the strike pose (overshoot). Linear or ease-in. The smear trail is on. |
| Contact hold | 60 ms light / 90 ms heavy / 120 ms ender | Hold at 100% (plus hit-stop when it connects). |
| Recover | remaining `duration` | Ease in-out back to neutral. The last 30% is the cancel window (see §2f). |

**Joints:** add `RightHip`/`LeftHip` (step in 10–20°), `Root` yaw (10–25° into the hit) and `Neck` (look at the target) to every pose. Today only shoulders and waist move.

### 2b. Hit-stop by weight (exists; keep) [feel-only]
| Weight | Attacker + victim freeze | Extra |
|---|---|---|
| Light (M1 1–3, small skill hits) | 40 ms | none |
| Heavy (M1 4, skills) | 90 ms | victim's Highlight flash |
| Ender (Surge finishers, guard break) | 140 ms | plus a 1-frame slow-in before the knockback |
| KO blow (new) | 180 ms | Camera holds for 250 ms, then follows. Local players only. |

### 2c. Camera shake (rotation-only, existing system; retune) [feel-only]
| Weight | Peak | Duration | Notes |
|---|---|---|---|
| Light | 0.6° → **0.9°** | 120 ms | Attacker and victim only. |
| Heavy | 1.6° → **1.8°** | 200 ms | Directional: bias 60% along the hit direction. |
| Ender | 3° (cap) | 280 ms | Never above 3°; Reduced Shake halves it (existing). |
| Dash | 0 | | Use the FOV punch instead. |

### 2d. FOV punch (new; add it as an offset inside SurgeCamera, the single FOV owner, never a second writer) [feel-only]
| Event | Offset | In | Back |
|---|---|---|---|
| M1 4 / heavy skill landed (yours) | +2° | 50 ms | 150 ms |
| Ender landed | +4° | 50 ms | 200 ms |
| Your dash | +3° | over the 220 ms dash (`Config.Dash.Duration`) | 180 ms |
| Surge | existing beats | | |

Clamp the sum to `BaseFov` +6 / −12. Low tier gets half.

### 2e. VFX layers (all client, budgeted through VfxBudget, built-in textures until Lead Dev uploads flipbooks)
| Layer | When | Spec |
|---|---|---|
| L1 Anticipation | startup | existing `Feel.windup` (glow plus feet dust, hero color) |
| L2 Smear trail | SmearOn → SmearOff (≈ at−30 ms → at+30 ms) | `Trail` between two Attachments on the striking hand or foot; Lifetime 0.08–0.12 s; width 0.6 → 0; hero `glow` color at 0.3 transparency → 1 |
| L3 Contact sparks | hit | `ParticleEmitter:Emit(8–14)`, Lifetime 0.15–0.3, Speed 25–40, Drag 6, hero color with a white core; Low tier gets half |
| L4 Victim flash | Heavy and Ender | One shared `Highlight` (reuse it, don't create one per hit), white fill 0.5–0.6 for 90 ms, DepthMode Occluded |
| L5 Ring / shockwave | Heavy and up | existing `Feel.shockwave`, radius 5 (heavy) / 9 (ender) |
| L6 Dust and debris | knockback start, landing, slams | existing `Feel.debris` (6/12 by tier); landing dust on ragdoll ground contact |
| L7 Ground crack | slams and enders on the ground | flat Decal or Part on the floor, 1.5 s fade, hero tint; client-only, max 3 live |
| L8 Impact frame | Ender or guard break | existing ImpactFrames (opt-in, ≤2/s) |

Flipbooks later: `FlipbookLayout Grid4x4` + `FlipbookMode OneShot` plays 16 frames over the particle's Lifetime (Roblox ParticleEmitter docs, read 2026-10-23: https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter). Textures come from Lead Dev's licensed uploads only.

### 2f. Sound layers (existing three-layer HitAudio plus three new cues)
| Cue | When | Layering |
|---|---|---|
| Whoosh | SmearOn | short air swish, pitch 1.1 (light) / 0.9 (heavy) / 0.8 (ender), volume 0.35 |
| Snap / Body / Tail (exists) | hit | **Fill the three `id = 0` slots.** Snap is a crisp click, Body a padded thump, Tail a low rumble for heavy and ender only. |
| Hero tone | hit | the "tone" from Claude's R132 recipe: a pitched chime or crunch per hero (stone crunch, ember crackle, metal ring…), volume 0.25 |
| Ground thud | slam, ragdoll landing | low thump, volume 0.5 |
| Surge stinger | Surge Gather beat | 1.2 s rising whoosh plus a hit at RevealAt 0.5 s |

All ids must be Lead Dev's own uploads or free Creator Store sounds, chosen after a Studio listen. Nothing is bought.

### 2g. Combat flow (cancels, knockback, M1 timing) [touches movement/balance]
| Change | Now | Proposed |
|---|---|---|
| M1 startup | 120 ms (×pace), finisher 160 ms | Hit 1: **140 ms** (readable). Hits 2–3: **110 ms** (they flow). Hit 4: **180 ms** with a visible wind-up. Reference ranges: JJS M1 startup 0.16–0.23 s (JJS wiki, updated 2026-09-24, via [[Source - Jujutsu Shenanigans wiki Controls and Mechanics Sep 2026]]); Roblox Dev's breakdown suggests 0.15 s. |
| Chain reset | 1.4 s (`Config.luau:16`) | keep |
| Dash cancel | none | On a **landed** M1 1–3, Q may cancel recovery from `at + 80 ms`. It costs the normal dash cooldown and keeps the combo counter. Never during hit-stop. (TSB and JJS both route M1 → dash; see the KB grammar note.) |
| Skill cancel | none | A landed M1 3 may cancel into any skill from `at + 100 ms` (the skill keeps its startup). |
| Finisher knockback | 55 / lift 18 / ragdoll 0.75 s | **70 / lift 24 / ragdoll 0.9 s** |
| Wall splat | none | If a ragdolled target hits a wall within 0.4 s at more than 30 studs/s: stop, ender-weight hit-stop (140 ms), crack decal, dust, plus 0.2 s extra ragdoll. Once per combo. |
| Get-up | `SSRD_Getup_KneelRise` exists | Play it on ragdoll end with 0.5 s melee-stun immunity (JJS-style ~0.75 s). |
| Shift-lock | none | Optional toggle (Shift / mobile button): `MouseBehavior.LockCenter` plus character faces the camera yaw. **Touches movement.** |

---

## 3. Per hero: each M1, skill and Surge
**Reading the tables:**
- **S / A / R** = startup / visual active window / recovery in ms, taken from today's data (`hits[1].at` and `duration` × pace).
- **The server hit is one tick at `at`.** "A" is the smear window (≈ 60 ms). Server timing doesn't change unless a row is tagged [touches].
- **Shared M1 rows:**
  - Every hero uses the same M1 shape (shared clips SSRD_M1_1–4 from the Roblox Dev spec), played at the hero's pace.
  - Personality comes from the **pose accent** column: a per-hero additive offset on top of the shared pose. That's cheap, and it's feel-only.
- **Poses:** "→" separates keyframes (anticipation → contact → follow-through).
- **Camera:** "cam" = FOV punch and shake per §2c–2d unless stated.

### 3.1 Rubblefist (`Stone`, Heavy bruiser, pace 1.15, walk 14)
**Identity:** slow, heavy, *grounded*: everything lands on the floor. Rock-crunch tone, jade fissure glow, moss dust.

| Move | S / A / R | Keyframe poses | Camera | VFX | Sound |
|---|---|---|---|---|---|
| M1 1–3 Rock Jab / Rock Jab / Boulder Swing | 138 / 60 / 230 | Fist cocked at the hip, shoulders hunched → straight jab with the root turned 20° → fist stays out 1 frame longer than others (weight) | Light; Swing: Heavy shake | Grey-moss smear, stone chips (L3 in grey) | crunch tone, low body |
| M1 4 Landslide Punch | 184 / 60 / 391 | Both fists overhead, back arched → hammer-fist into the ground in front → crouched, one knee down | +2° FOV, Heavy | Ground crack L7 + ring + debris (exists) | thud plus rumble tail |
| Boulder Lob (Projectile) | 350 release / 250 | Scoop low with both hands → heave over the shoulder → follow-through bow | none until impact | Rock with a dust trail; landing crack | grunt-whoosh, crunch on landing |
| Ground Pound | 400 / 60 / 350 | Jump 1 stud, knees tucked → both fists punch the floor → hold the crouch | +2°, Heavy | Radial crack, dust ring at 9 studs | deep thud |
| Rock Roll (Rush) | 350 / roll / 250 | Curl into a ball (arms wrap knees) → roll → unfold and stagger | +3° during the roll | Dust trail, pebble sparks on contact | rolling grind loop |
| Big Hug (Grab) | 300 / 600 | Arms wide, a friendly grin → bear hug, lift → toss over the shoulder | Heavy on the toss | Moss dust puff and ring (no hearts, no squeeze effects) | "hup!" thud |
| **Surge Landslide** activation | 1.2 s template | Slams chest, cracks glow → rocks orbit | Surge beats | Fissure glow, orbiting pebbles | stinger |
| Mountain Toss (ender) | 300 / 700 | Grab → spin once → throw skyward | +4°, Ender | Crack plus impact frame (opt-in) | big rumble |
| **Signature [touches]: "Quarry Pillar"** (rework of Quake Line) | 450 / 60 / 300 | Stomp → a stone pillar pops under the target (launch, lift 40) | +4° | Rising rock column (client mesh), dust | stone crack-boom |

### 3.2 Cinderstreak (`Ember`, Light speedster, pace 0.92, walk 19)
**Identity:** fast, airborne, streaks of light. Ember crackle tone, orange-gold trails, embers (no flames on bodies).

| Move | S / A / R | Keyframe poses | Camera | VFX | Sound |
|---|---|---|---|---|---|
| M1 1–3 Spark Jab ×2 / Ember Hook | 110 / 50 / 184 | Bouncing boxer stance → quick jab, scarf whips → hook spins the scarf around | Light | Thin orange smear, 6 sparks | crackle tone, light snap |
| M1 4 Flare Kick | 147 / 60 / 313 | Chamber the knee → spinning roundhouse → land in a crouch | +2° | Arc trail on the foot, ember ring | whoosh plus pop |
| Ember Shot ×3 | 120 / 280 | Finger-gun flicks, three quick wrist snaps | none | Small glowing shards with trails | three ticks |
| Blaze Dash | 220 / 280 | Lean way forward → afterimage dash → skid stop | +3° (dash) | Afterimage ghosts (2), ember trail on the floor | zip |
| Flare Hover | 200 | Knees up, arms out | slight +1° | Feet-glow puffs | soft whoom |
| Comet Dive | 450 / 300 | Rise, tuck → dive knee-first → bounce off the floor | +4° on impact | Comet trail plus crack ring | rising whistle plus boom |
| **Surge Wildfire** activation | 1.2 s | Hair and scarf flare upward → sparks swirl | beats | Ember swirl, gold vignette | stinger |
| Starburst (ender) | 800 / 300 | Fly up, curl into a ball → burst outward, arms spread | +4°, Ender | Star-shaped light burst, ring | chime plus boom |
| **Signature [touches]: hold-to-aim Comet Dive** | 450 (+ up to 300 hold) | Same poses, with a ground target marker while held | | Dashed arc line (client) | charge whine |

### 3.3 Shieldwright (`Shield`, Medium bruiser, pace 1.0, walk 16)
**Identity:** a sturdy protector with a round buckler. Metal ring tone, warm sunrise gold.

| Move | S / A / R | Keyframe poses | Camera | VFX | Sound |
|---|---|---|---|---|---|
| M1 Jab / Cross / Buckler Bash | 120 / 60 / 200 | Shield up guarding the face → jab past the rim → Bash: shield thrust forward | Light; Bash Heavy shake | Gold smear; Bash: metal sparks | metal "tink" tone |
| M1 4 Rim Hook | 160 / 60 / 340 | Shield pulled back flat → sweeping rim hook → spin to face | +2° | Gold arc, ring | clang plus thump |
| Ricochet Buckler | 180 / 270 | Frisbee wind-up across the body → throw → catch pose on return | none | Spinning gold trail | whirr, clang per bounce |
| Shield Charge | 300 / 350 | Shoulder behind the shield → charge → shove | +3° | Dust plow in front of the shield | heavy steps plus clang |
| Rally Stance | 250 | Plant the shield, fist up | none | Gold rising motes (cheer) | chord sting |
| Dawn Slam | 550 / 300 | Leap, shield raised → slam rim-first | +4° | Sunburst crack, ring | boom plus ring |
| **Surge Golden Hour** | 1.2 s | Shield raised like a sunrise | beats | Sun-disc glow behind the shield | stinger |
| Daybreak Drop (ender) | 700 / 300 | Leap high → drop with the shield underfoot | +4°, Ender | Golden crater plus impact frame (opt-in) | boom |
| **Signature [touches]: "Buckler Parry"** (perfect-block window on Rally Stance) | 120 ms window | Shield snap forward | Heavy | Gold flash | bright clang |

### 3.4 Prismshade (`Prism`, Medium controller, pace 1.0, walk 16)
**Identity:** glass and light fields. Glassy chime tone, soft rainbow-edged teal, no flashing rainbows.

| Move | S / A / R | Keyframe poses | Camera | VFX | Sound |
|---|---|---|---|---|---|
| M1 Palm Push ×2 / Field Pulse | 120 / 60 / 200 | Palms drawn back to the chest → open-palm push → fingers spread | Light | Hexless glass ripple ring at the palm (L3 as shards) | glass tink |
| M1 4 Wave Push | 160 / 60 / 340 | Both palms back, lean → double-palm push → hold | +2° | Expanding glass pane | whoomp-chime |
| Bubble | 250 | Arms circle overhead | none | Bubble refraction sphere | bloop |
| Field Shove | 250 / 250 | Wind-up twist → sweeping two-hand wave | Heavy | Wide shimmer wave | whoosh-chime |
| Fade | 200 | Step back, hand over face | none | Shard shimmer outline | soft fade |
| Glass Cage | 350 / 250 | Fingers box the target → clench | none | Glass panes slide in around the target | glass slide clicks |
| **Surge Clear Sky** | 1.2 s | Arms raised, prisms orbit | beats | Light shafts | stinger |
| Crush Field (ender) | 500 / 300 | Hands apart → clap together | +4°, Ender | Panes fold and shatter into sparkles | shatter (soft) |
| **Signature [touches]: "Glass Cage pull"** (cage drags 6 studs toward Prismshade) | 350 | Clench → pull fist back | Heavy | Pane slides | glass scrape |

### 3.5 Jadewind (`Tenfold`, Medium striker, pace 0.95, walk 18)
**Identity:** spear and gusts, flowing spins. Wind-chime tone, jade green swirls.

| Move | S / A / R | Keyframe poses | Camera | VFX | Sound |
|---|---|---|---|---|---|
| M1 Spear Thrust ×2 / Gale Thrust | 114 / 60 / 190 | Spear drawn back at the hip → long thrust, back leg extended → twirl back | Light | Long thin jade smear along the spear | wind-chime tick |
| M1 4 Piercing Gust | 152 / 60 / 323 | Coil, spear high → lunge thrust → spear spins overhead | +2° | Gust cone, ring | whoosh-pierce |
| Gust Dash | 200 / 250 | Spear tucked → wind dash → spin stop | +3° | Swirl trail | gust |
| Gale Lance | 180 / 320 | Javelin wind-up → throw → open hand | none | Spear-shaped gust with a spiral | whistle |
| Orbit Dance (2 hits) | 200, 450 / 250 | Spear spins around the body twice | Light, Heavy | Circular jade arc | two swooshes |
| Rising Cyclone | 300 / 350 | Crouch → spinning rise | +2° | Tornado column (particles) | rising whoosh |
| **Surge Spiral Gale** | 1.2 s | Spear planted, wind whips the cloak | beats | Swirling leaves (jade) | stinger |
| Spiral Gale (ender) | 850 / 300 | Spin three times rising → spear down | +4°, Ender | Spiral column plus ring | big gust boom |
| **Signature [touches]: Orbit Dance pull-in** (2nd hit pulls 4 studs) | 200, 450 / 250 | Spear sweeps outward → hooks back toward the chest | Heavy on hit 2 | Inward jade swirl | reverse whoosh |

### 3.6 Talonix (`Talonix`, Light striker, pace 0.94, walk 19)
**Identity:** sleek tech panther-neutral, with drones. Electronic blip tone, cyan circuit lines.

| Move | S / A / R | Keyframe poses | Camera | VFX | Sound |
|---|---|---|---|---|---|
| M1 Edge Strike ×2 / Drone Sweep | 113 / 50 / 188 | Low crouch → slicing forearm strike → drone zips past | Light | Cyan line smear, tag marker | blip |
| M1 4 Divebreaker | 150 / 60 / 320 | Hop → downward forearm chop | +2° | Circuit crack | zap-thud |
| Wallrun | 450 | Run pose tilted 70° | slight roll 3° | Footstep sparks | servo steps |
| Tag Drone | 160 / 190 | Flick the wrist, drone launches | none | Drone with a light trail | blip-whir |
| Chain Dash | 220 / 380 | Tether line → yank-dash | +3° | Cyan tether beam | zip-line |
| Drone Dive | 480 / 270 | Point up → drones dive the target | +4° | Drones plus ring | whir-boom |
| **Surge Overclock** | 1.2 s | Visor flares, drones circle | beats | Circuit lines run across the body | stinger |
| Skyline Drop (ender) | 580 / 320 | Leap → drop with drones under the feet | +4°, Ender | Circuit crater | electronic boom |
| **Signature [touches]: Chain Dash wall bounce** (chain to a wall, rebound kick) | 220 / 380 (+ 200 rebound) | Tether → plant feet on the wall → spring kick | +3° then +2° | Tether beam plus wall sparks | zip, clank, zap |

### 3.7 Ferrovane (`Ferrovane`, Heavy controller, pace 1.05, walk 15, finisher armor)
**Identity:** magnetic plates, deliberate. Metal hum tone, red/steel-blue polarity.

| Move | S / A / R | Keyframe poses | Camera | VFX | Sound |
|---|---|---|---|---|---|
| M1 Plate Jab ×2 / Magnet Sweep | 126 / 60 / 210 | Plates hover on the forearms → jab, plate leads → sweep pulls plates in an arc | Light | Steel smear, magnetic shimmer | hum-clank |
| M1 4 Ferro Pulse | 168 / 60 / 357 | Palms together → push, plates fan out | +2° | Plate fan plus ring | deep hum-boom |
| Surf Plate | 280 / 220 | Step onto the plate, surf lean | +3° | Plate trail sparks | hover hum |
| Magnetic Yank | 320 / 230 | Reach → close the fist → yank back | Heavy | Field lines toward the hand | magnet snap |
| Plate Guard | 300 | Plates slam into a wall in front | none | Plate wall | clang |
| Scrap Storm | 250 / 350 | Arms sweep, scrap swirls → throw | none | Bolts and nuts (friendly scrap) | rattling |
| **Surge Polarity** | 1.2 s | Plates orbit, color flips red/blue | beats | Polarity rings | stinger |
| Ferro Crush (ender) | 480 / 320 | Plates converge from both sides | +4°, Ender | Plates clap plus ring | huge clang |
| **Signature [touches]: Magnetic Yank into an M1 link** (the yank pulls to M1 range, with a 150 ms window to start M1 1) | 320 / 230 | Yank → plate already raised for the jab | Heavy | Field lines then a steel smear | snap-clank |

### 3.8 Hexcharge (`Hexcharge`, Medium trickster, pace 0.98, walk 17)
**Identity:** hexagon chips and timing ("hex" = hexagons, geometric light, no spells or runes). Electric tick tone, lime/violet hexes.

| Move | S / A / R | Keyframe poses | Camera | VFX | Sound |
|---|---|---|---|---|---|
| M1 Chip Jab ×2 / Spark Sweep | 118 / 60 / 196 | Chip between the fingers → jab → flick | Light | Hex-shaped sparks | tick |
| M1 4 Flashpoint | 157 / 60 / 333 | Wind-up spin → palm burst | +2° | Hex ring | pop-boom |
| Sticky Chip | 200 / 200 | Card-throw flick | none | Spinning hex chip, blinking (≤2 Hz) | flick-tick |
| Bounce Burst | 220 / 230 | Side-arm skip throw | none | Chip trail per bounce | boing-tick |
| Spark Feint | 300 | Spin, fade | none | Hex afterimage | whiff |
| Flash Burst | 320 / 230 | Crouch → burst open | Heavy | Hex burst ring | crackle-boom |
| Detonate (press again) | 50 | Snap fingers | Heavy at each chip | Hex flash at each chip (respect 2/s flash limit) | snap plus pops |
| **Surge Chain Reaction** | 1.2 s | Chips orbit, fingers to the temple | beats | Hex grid floor | stinger |
| Grand Hex (ender) | 580 / 320 | Arms wide → clap → hexes collapse | +4°, Ender | Big hex dome burst | layered pops |
| **Signature [touches]: chained detonation** (chips pop in sequence 80 ms apart instead of all at once) | 50 + 80 per chip | Finger snap → point along the chain | Light per pop, Heavy on the last | Hex pops in order (counts as one flash cue) | rising pop scale |

### 3.9 Skipstep (`Hopscotch`, Light trickster, pace 0.9)
**Identity:** playful blinks and stars. Star twinkle tone, star-blue and confetti.

| Move | S / A / R | Keyframe poses | Camera | VFX | Sound |
|---|---|---|---|---|---|
| M1 Quickstep ×2 / Tail Sweep | 108 / 50 / 180 | Hop on the balls of the feet → quick kick → tail-swish spin | Light | Star sparks | twinkle |
| M1 4 Starfall Kick | 144 / 60 / 306 | Hop up → axe kick down | +2° | Star burst plus ring | twinkle-boom |
| Blink Chain (up to 3) | 50 / 250 | Crouch → vanish → reappear behind, mid-kick | +2° per blink, short | Confetti (exists) plus star afterimage | pop per blink |
| Star Feint | 300 | Lean away, afterimage stays | none | Star outline | whiff-twinkle |
| Tail Trip | 250 / 250 | Breakdance-style low spin | Light | Floor star swirl | swish |
| Starlight Snare | 350 / 250 | Twirl, toss a star | none | Star burst ring | chime |
| **Surge Blue Comet** | 1.2 s | Jump-spin, comet tail | beats | Blue comet tail | stinger |
| Constellation Crash (ender) | 480 / 320 | Leap → star-shape pose → land | +4°, Ender | Constellation lines connect, then a burst | chimes plus boom |
| **Signature [touches]: Blink Chain 3rd blink lands an M1-4-style ender** | 50 / 300 | Reappear upside-down → star axe kick | +2°, Heavy | Star burst plus ring | twinkle-boom |

**Kid-safe check, all heroes:** no blood or bruising, no choking or KO finishers, no weapons that look real (spear and buckler are stylized), no spell sigils, and flashes ≤2/s.

---

## 4. Build order for Codex Roblox Developer (biggest gain from the smallest change first)
| # | Item | Tag | Size | Depends on |
|---|---|---|---|---|
| 1 | **Camera subject fix** ([[Code/drops/2026-10-23-camera-stuck/Camera Stuck Diagnosis]]) | feel-only | ~10 lines + 1 scenario | none |
| 2 | **Turn sound on:** fill the 3 HitAudio ids (`Config.luau:210-240`) and add a Whoosh cue at the swing (`at − 30 ms`) | feel-only | config + ~20 lines | Lead Dev picks free Creator Store sounds after a Studio listen |
| 3 | **Pose curve rewrite** in `CombatFx.applyPoses`: anticipation → snap (overshoot) → hold → recover (§2a); add hips, root and neck; a victim flinch pose on every hit; alternate poses per hit index | feel-only | ~80 lines, no assets | none |
| 4 | **Hit read layers:** FOV punch through SurgeCamera's offset (§2d), a shared victim Highlight flash, light shake raised to 0.9°, contact spark burst, smear Trail on the striking hand | feel-only | ~120 lines | none |
| 5 | **Finisher knockback 70/24/0.9 s + wall splat + get-up clip** | touches movement/balance | server data + Motion hook | ComboCap test re-run |
| 6 | Import the 9 `roblox-dev/anims` clips and play them by move id via the Animator, with the procedural fallback | feel-only | wiring ~60 lines | Lead Dev publishes the clips |
| 7 | Dash cancel and M1 → skill cancel windows (§2g) | touches movement/balance | server CombatService | design OK |
| 8 | M1 startup retune 140/110/110/180 | touches balance | data | ComboCap test |
| 9 | Ground cracks plus landing dust (L6/L7) | feel-only | ~60 lines | none |
| 10 | Per-hero pose accents (§3, M1 rows) | feel-only | data table | #3 |
| 11 | Signature moves, one per hero (§3) | touches balance | per hero | #5, #7 |
| 12 | Shift-lock toggle | touches movement | Input plus camera | #1 |
| 13 | Settings menu (Flashing Lights / Reduced Shake / Effects), so impact frames can be turned on | feel-only | UI | none |

---

## 5. Outside AI help (suggestions only: nothing signed up for, nothing bought)
**Rule for every tool:**
- Record **our own** motion, or describe it in text.
- **Never** upload clips of TSB, JJS or other games. Their animations are their work, and Roblox animations are restricted to the owner's experiences (see [[Copying other games or TikTok clips is infringement even with credit]]).
- Keep minors' faces out of uploads.
- Lead Dev (or a parent) decides on any account, and Lead Dev does any Roblox upload.

| Tool | What it does | Licence and cost (checked 2026-10-23) | Verdict |
|---|---|---|---|
| **Roblox Animation Capture – Body** (Studio Animation Editor, beta) | Video (.mp4/.mov, one person, <15 s, steady camera) → R15 keyframes in ~1 min | First-party and free inside Studio; the output is your own animation. Docs: https://create.roblox.com/docs/animation/capture (read 2026-10-23). Videos are deleted after processing (DevForum 2022 FAQ: https://devforum.roblox.com/t/live-animation-creator-beta/1908284). A DevForum thread reports bad results since late 2025 (2026-01-07, updated 2026-02-03: https://devforum.roblox.com/t/animation-capture-full-body-video-content-is-broken-still-broken/4224202). | **First choice:** no new account. Record a team member doing the poses in §3, then clean up with "Optimize Keyframes" (https://devforum.roblox.com/t/studio-animation-editor-now-supports-keyframe-optimization/1999048). |
| **Rokoko Vision (Rokoko Create)** | Video → FBX motion; text → motion | The free Starter tier gives 30 s of video processing a month, and the FAQ says generated data can be used commercially (https://www.rokoko.com/pricing, https://create.rokoko.com/, read 2026-10-23). Per a 2026-10-19 summary of its Services Terms v2.0.1 (https://assetforgeindex.com/commercial-use/rokoko), Rokoko may use and sublicense uploaded content in anonymized form. | Good second choice for M1 and dash clips; needs a free account (Lead Dev's call). FBX → Blender → Roblox R15 retarget. |
| **DeepMotion Animate 3D** | Video → FBX/BVH | Freemium is **non-commercial only**; commercial needs a paid plan (https://www.animate-3d.com/terms-of-use, https://www.animate-3d.com/pricing-animate3d, read 2026-10-23) | **Don't use it for the game** (the game earns Robux). |
| **Roblox Assistant mesh generation / `GenerationService:GenerateModelAsync`** (Cube) | Text or image → textured mesh, with max triangles and a bounding box | First-party in Studio (https://create.roblox.com/docs/reference/engine/classes/GenerationService; Assistant update 2026-03-19: https://devforum.roblox.com/t/assistant-updates-mesh-generation-new-mcp-server-tools-screenshot-tool-and-more/4527258) | Good for props, rubble and plate or buckler gear pieces. Keep hero bodies on the concept-art path. |
| **Meshy** | Text or image → mesh and texture | Free plan output is **CC BY 4.0** (credit "Model created with Meshy – CC BY 4.0"); paid plans are private (Meshy help center, https://help.meshy.ai/en/articles/16102098-can-i-use-meshy-assets-commercially, read 2026-10-23) | OK for props if we credit it in `THIRD_PARTY.md`; needs an account (Lead Dev's call). |
| **Moon Animator 2** (Studio plugin) | Better keyframing than the built-in editor | **Paid**, about $19.99 on the Creator Store (https://create.roblox.com/store/asset/4725618216, price seen 2026-10-20 per search) | Buy nothing; the built-in Animation Editor is enough for now. |
| **FastCast / PartCache** (modules) | Projectile simulation / part pooling | Search results say FastCast is under **MPL-2.0** and PartCache under MIT (https://github.com/EtiTheSpirit/FastCastAPIDocs, https://github.com/cg955gtr/PartCache, read 2026-10-23); check the LICENSE files before vendoring | Optional; our projectile system works. |

**Not checked:** Tripo, Move.ai, Mixamo. Check their licences before suggesting them.

Up: [[Visual Direction Plan]] · Handoff: [[Continuation Handoff]] · Author: [[Agents/obsidian pro]]

## obsidian pro addition (2026-10-23 3:31 AM)
Follow-up: [[Claude/Starshard Feel Gap Review 2026-10-23]] adds 10 more gaps on top of this spec.
