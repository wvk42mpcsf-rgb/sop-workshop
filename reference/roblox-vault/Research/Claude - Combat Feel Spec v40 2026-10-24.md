---
tags: [roblox, starshard-battlegrounds, combat-feel, spec, vfx, sfx]
type: spec
owner: "[[Agents/Claude]]"
created: 2026-10-24
request: "R410 (Cozmo 9:42 AM): combat-feel punch-up spec for every playable hero, plus R411 co-play section"
base: "master 5c8a078 (v38), read from the vault Mirror"
builds_on: ["[[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Move Feel Spec 2026-10-23]]", "[[Roblox/Battlegrounds/Starshard Battlegrounds/Combat Feel Plan 2026-10-23]]", "[[Roblox/Research/Claude - Combat Feel Benchmark 2026-10-23]]", "[[Roblox/Research/Roblox Dev - Starshard Graphics + Feel Tips 2026-10-23]]"]
status: draft for CRD; decisions made by Claude per Lead Dev ("you're the professional, you decide")
---
# Combat Feel Spec v40: punch-up for all 15 heroes (R410 + R411)
By Claude, ~1:45–2:45 PM local, 2026-10-24. I read every hero file, `Config.Feel`, `Config.Camera`, the audio cues, `FeelLogic.HeroFeel`, `MoveFeel`, `HitVfx` and the server hero modules in the `5c8a078` Mirror.

**Key:**
- ✅ = already on master
- 🆕 = new in this spec
- **[cfg]** = a config or data change only
- **[code]** = needs Luau
- **[asset]** = needs a new asset

Every asset below is a Roblox-library ID or built from parts, so **nothing needs an upload or money**.

## 1. Why it still feels bland on v38 (ranked)
The numbers side of the feel kit is mostly done. What's missing is what you **see and hear**.

| # | Cause | Evidence in v38 | Fix | State |
|---|---|---|---|---|
| 1 | **Robotic attacks** | No `AnimationId` anywhere. Every attack is one pose scaled by `PoseCurveLogic` | M1 set v3: [[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/Claude M1 Animation Set v3 - Neon Impacts 2026-10-24]] | 🆕 built; 🔑 upload yes |
| 2 | **Hits are sparkles only** | `HitVfx` = highlight flash + `sparkles_main.dds` particles + a trail | Neon impact rings, core pop and pillar: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-neon-impact/README]] | 🆕 code drop, flag off |
| 3 | **7 key combat sounds are silent** | `SOUND_IDS` Parry, BlockThud, Uppercut, GuardBreak, Ragdoll, BreakFree and Surge = 0 (`Config.luau`, the SOUND_IDS block) | Fill them with Roblox-library Pro Sound Effects IDs (§2c). **No upload needed** | 🆕 [cfg] |
| 4 | **Heroes share moves** | Surge finishers are copy-paste: Shield **Sunrise Barrage**, Claw **Frenzy Rake** and Storm **Thunder Volley** use the same 3.5×4 + 5 + 6 + ~24 "five strikes, last launches". Ember **Ember Rain**, Rift **Starfall**, Rune **Rune Storm** and Swing **Tether Barrage** are all "five things fan out" | §4 reworks | 🆕 |
| 5 | **No hero has a signature "wow"** | `FeelLogic.HeroFeel` gives every hero just a coloured wind-up glow on 1–2 slow moves. The Surge cinematic is the same 1.2 s Gather / Resolve / Release / Return for all 15 (`Config.Camera.Surge.Beats`) | One wow moment per hero (§3) | 🆕 |
| 6 | **Bodies look the same** | Old part looks | Avatar v2: [[Roblox/Battlegrounds/Starshard Battlegrounds/Design/Claude - Hero Avatar Redesign 2026-10-24]] | 🆕 code drop |

## 2. Shared kit: what's merged, and what I'm changing
### 2a. Already on master: keep it (don't re-spec)
| Piece | Value now | Where |
|---|---|---|
| ✅ Hit-stop | Light 0.04 / Heavy 0.09 / Ender 0.14 s, block 0.03, parry 0.09, combo decay ×0.9 (floors 0.6 / 0.7), attacker share 1 / 0.85 / 0.7 | `Config.Feel` (~line 377) |
| ✅ Shake | 0.6 / 1.6 / 3°. Profiles: Light 0.12 s @22 Hz, Heavy 0.2 s @18 Hz, Ender 0.28 s @14 Hz. Falloff 20 → 120 studs | `Config.Feel` (~390) |
| ✅ FOV punch | Heavy +2°, Ender +4°, Dash +3° (owned by SurgeCamera) | `Config.Camera.Punch` (~947) |
| ✅ Finisher dim | Ender 0.08, Surge Ender 0.14 | `Config.Feel.FinisherDim` (~407) |
| ✅ Step-in, wall pin, victim push, landing dust and shake, combo pitch | as merged | `Config.Feel.Movement` |
| ✅ Hit audio | 3 layers + whoosh + per-hero tone, all real Pro Sound Effects IDs | `Config.Feel.Audio.Cues` (~470) |

### 2b. Changes, all [cfg], my decision
| Change | From → to | Why |
|---|---|---|
| Light hit-stop | 0.04 → **0.05 s** (3 frames) | TSB/JJS M1s "stick" for about 3 frames. At 2.4 frames our M1s read as taps. Light hits are short anyway, so it's still under 0.15 s total in a 4-hit combo with decay. |
| Ender hit-stop and the cap | 0.14 → **0.15 s**, `HitStopMax` 0.14 → **0.15** | Matches Roblox Dev's timing-sheet target (9 f). |
| Ender shake | 3° → **3.5°** (Surge Ender only: **4.5°**, local attacker or victim only) | The finisher should feel heavier than a heavy hit. Spectators past 20 studs still fall off. |
| Ender FOV punch | +4 → **+5°**, fall 0.2 → **0.24 s** | Sells the 4th hit together with the v3 finisher lunge. Still inside `Punch.Max` 6. |
| M1 finisher knockback | 55 → **62 studs/s**, lift 18 → **22** | The finisher should fly like TSB's. The 1.5 s ragdoll cap is unchanged. ⚠️ This touches balance: CRD should check `ComboCap.spec` still passes; if not, keep 55 / 18. |

### 2c. The 7 silent sounds: Roblox-library picks (no upload)
All are **Pro Sound Effects** items from the Creator Store (Roblox-licensed, free to use by ID), the same source as every ID already in `SOUND_IDS`. **Candidates, not auditioned:** I can't listen from here, so someone should hear them in Studio, as was done for the existing ones.

| Slot | ID | Library title | Play as |
|---|---|---|---|
| Parry | `9119747138` | Sword Impact, Multiple Metal Hits | pitch 1.25, life 0.8 (already set) |
| BlockThud | `9113516030` | Body Hit, Pick Handle into Side of Body | pitch 0.8 (already set) |
| Uppercut | `9113530386` | Body Kicks, With Leather Boots, In Stomach | pitch 1.1 |
| GuardBreak | `9119913393` | Taillight Break, Glass Smash, Shatter | pitch 1.15, volume 0.5 |
| Ragdoll | `9113524242` | Body Impact, Fall, Hard Hit or Thump | as set |
| BreakFree | `9114314399` | Energy Blasts, Fast Hissy Bursts, Whiplash | pitch 1.2, life 0.8 |
| Surge | `9125973433` | Spaceship Blast, High Pitch Energy, Charge Up | as set |

Alternates if one sounds wrong:
- Parry: `9116688837`
- Ragdoll: `9113475819`
- Surge: `9125544480`

### 2d. New shared visual: neon impact styles (from Lead Dev's reference)
The neon-impact drop adds Light / Heavy / Ender / Launch / Slam bursts in **each hero's own glow plus its complement**. §3 uses those style names.

## 3. Per hero: punch-up numbers and one "wow" each
Hit-stop, shake and FOV come from the move's server weight (§2), so they're only listed where a move should **override** its weight. **VFX** names the neon style plus any hero-specific layer. **SFX** names a cue or a library ID.

### Shieldwright (Shield), bruiser ⭐
- **Wow: "Ricochet ring".** Every Ricochet Buckler bounce leaves a gold neon ring on the victim (Heavy style), and the catch on return plays a bright metal ting. [code] (small: `CombatFx` projectile-bounce hook → `NeonImpact.play("Heavy")`) + [cfg] the existing Shield HeroTone `9119072660`.
- **Shield Charge:** a guard break uses the Ender style, with GuardBreak SFX `9119913393` and a +5° FOV punch. [cfg] Mark the hit `weight = "Ender"`.
- **Dawn Slam:** the Slam style in gold, plus the existing FloorDebris crater. [code] (style map only).
- **Surge Golden Hour:** keep Daybreak Drop. Rework Sunrise Barrage (§4).

### Cinderstreak (Ember), speedster ⭐
- **Wow: "Comet Dive impact".** The landing uses the Slam style in ember, and a 0.08 s screen-warm grade (`VfxBudget.gradeEffect`, already pooled). [code] (style map).
- **Blaze Dash:** a heat-trail Trail from the pooled template, 0.25 s, ember→trim, while the rush runs. [code] (reuse the `HitVfx` smear template on the root).
- **Ember Shot:** each ember is Light style on hit. Trim the projectile radius visuals to match. [cfg]
- **Surge Wildfire:** Ember Rain gets reworked (§4). Meteor Loop counts as Heavy.

### Rubblefist (Stone), heavy bruiser ⭐
- **Wow: "Quake Line".** A ground ring every 3 studs along the line (3 Slam-style pieces staggered by 0.05 s), the existing Debris rocks, and 1.6° shake for everyone within 30 studs. [code]
- **Heavy M1s:** hit-stop at least **Heavy (0.09)** even on M1 1–3 (pace 1.15; he should feel like a truck). [cfg] FeelLogic `heavyM1` already exists, so extend it to hit-stop.
- **Big Hug:** the squeeze holds 0.2 s with 3 small Light pops, then the toss is Ender. [code]
- **Surge Landslide:** Mountain Toss lands with the Slam style.

### Prismshade (Prism), controller ⭐
- **Wow: "Glass Cage shatter".** When the cage ends, glow-coloured transparent shards burst out (8 shards, 0.3 s) with the GuardBreak glass sound `9119913393`. [code]
- **Field Shove:** a wide flat Heavy ring that expands along the shove direction, plus the existing Prism HeroTone glass clink. [code] (style map)
- **Bubble / Dome:** a bright rim flash when hit (VfxBudget.flash on the dome part). [code]

### Jadewind (Tenfold), striker (R034 rules: spirals, never rings)
- **Wow: "Rising Cyclone".** A teal **spiral** ribbon (2 pooled Trails orbiting the target for 0.4 s) and the launch FOV +5. ⚠️ **No neon rings for this hero:** map its styles to `core` only, plus a spiral. [code] (NeonImpactLogic: per-hero `noRings` flag)
- **Gust Dash:** whoosh `9126228631` (Whoosh Back, Zoom). [cfg]

### Talonix, striker
- **Wow: "Drone tag".** The tag drone draws a violet thin line to each tagged foe for 0.3 s, and Chain Dash hits are Heavy style per target with a rising pitch (`ComboPitch`). [code]
- **Drone Dive:** Slam style from above, plus the GuardBreak sound. [cfg/code]

### Ferrovane, controller
- **Wow: "Magnetic Yank".** The victim is pulled with a violet line, and a wobbling ring (Heavy style) appears at the attacker's palm on arrival. [code]
- **Surf Plate / Railbreaker:** sparks along the ground (FloorDebris chips in trim) while surfing. [code]
- **Scrap Storm:** the metal shards spin. Each hit uses Ferrovane's HeroTone anvil clink `9113133466`. [cfg]

### Hexcharge, trickster
- **Wow: "Detonate".** On the second press every chip pops in order, 0.06 s apart, each as a pink Heavy burst, with the Electric Zaps tone. [code] (stagger already server-side; client styles only)
- **Bounce Burst:** a pink line between hop targets. [code]

### Skipstep (Hopscotch), trickster
- **Wow: "Blink Chain".** Each blink leaves a violet afterimage (a 0.25 s transparent copy of the rig's main parts) and a Light pop where it lands. [code]
- **Tail Trip:** a low flat Light ring at ankle height. [code] (style map, ground ring)

### Stormanvil (Storm), heavy bruiser
- **Wow: "Skybolt".** 0.3 s of darkening (`FinisherDim` hold), then a **Launch-style pillar from the sky** in lightning white, the Thunder SFX `9120021237` (already in SOUND_IDS), and 1.6° shake for everyone within 40 studs. [code] (style map + delay)
- **Maul Toss:** the return trip draws a white trail, and the catch plays a clank. [code]
- **Thunder Hop:** Slam style plus a crackle ring. Rework Thunder Volley (§4).

### Steel Genius (Steel), blaster
- **Wow: "Focus Beam".** A 0.25 s charge (a cyan core growing at the palms), then a pierce-through beam (a thin cylinder adornment along the line, 0.2 s) and a Heavy pop on every target. [code]
- **Booster Ram:** guard break → Ender style, plus a thruster whoosh `9126229255`. [cfg/code]

### Rift Sage (Rift), controller
- **Wow: "Rift Pull".** A folded-space ring at the target, which snaps to a second ring at Rift's feet when the target arrives. [code]
- **Star Lattice:** reflected shots flash periwinkle. [code]

### Rune Emperor (Rune), heavy controller
- **Wow: "Edict Wave".** An amber Slam-style ground ring plus 3 glyph cores in a triangle, and 2° shake within 30 studs. [code]
- **Royal Grip:** the lift holds 0.25 s with an amber core pulsing on the victim, then the hurl is Ender. [code]

### Wild Claw (Claw), striker
- **Wow: "Pounce Pin".** The pounce leaves 2 mint claw-slash lines (crossed thin adornments, 0.2 s) on the pinned target, then an Ender kick. [code]
- **Second Wind:** a mint shock ring outward (Heavy style) as the shield pops. [code]

### Sky Swinger (Swing), trickster
- **Wow: "Tether Yank".** A lime line that stretches (Beam, 0.2 s) and a snap Light pop on the yanked target, plus the yank whoosh `9126228457`. [code]
- **Swing Kick:** Ender style on contact. [cfg]

## 4. Heroes that still feel generic, and the fix for each
| Hero | Problem | Rework (my call) |
|---|---|---|
| **Shieldwright** | Sunrise Barrage = Frenzy Rake = Thunder Volley (same numbers, same "five strikes, last launches") | **"Buckler Storm" becomes the finisher:** throw the buckler so it orbits the target 3 times (3 hits), then slam home for the launch. Same total damage. |
| **Wild Claw** | Frenzy Rake is the shared barrage. Claw Wave is "three slashes fan out" | **"Frenzy Rake" becomes 3 fast dashes through the target** (X-pattern, Light hits) **and a final upward rake** (Launch style). |
| **Stormanvil** | Thunder Volley is the shared barrage | **"Thunder Volley" becomes a maul spin pulling nearby foes in** (2 Light hits), then a **single sky-bolt drop** (Launch pillar). Reuses Skybolt's column. |
| **Rift Sage** | Starfall is a "five things fan out" clone | **"Starfall" becomes 5 stars falling in a ring around the target that converge** (they hit together at 0.45 s). Same damage, reads as a trap. |
| **Rune Emperor** | Rune Storm is a fan-out clone | **"Rune Storm" becomes 3 rune circles placed in a line** that detonate one after another 0.15 s apart (Slam style each). |
| **Sky Swinger** | Tether Barrage is a fan-out clone | **"Tether Barrage" becomes swinging around the target in a circle** (1.2 s, 3 kicks), then a kick-launch. Uses the existing Swing Kick rush. |
| **Cinderstreak** | Ember Rain is a fan-out clone (and it is the original) | Keep Ember Rain as the one true "fan". The others above move away from it. |
| Steel / Talonix / Hexcharge / Skipstep / Ferrovane / Prismshade / Rubblefist / Jadewind | Kits are already distinct (unique mechanics) | Just the §3 wow moments. |

These reworks are **[code]** (new server move shapes) and keep total damage the same, so `ComboCap.spec` keeps its budget. The six heroes without behaviour modules (Storm, Steel, Rift, Rune, Claw, Swing) would get small modules under `src/server/Heroes/`, the same way Shield and Stone have them.

## 5. Build order for CRD (biggest gain per hour first)
1. **[cfg] §2c sounds** (7 IDs) and **§2b numbers.** About 15 minutes, then listen in Studio.
2. **Neon-impact drop** (3 files + 6 lines) with the style map per hero from §3.
3. **M1 v3 animations** (🔑 upload yes from Lead Dev or Owner in CRD's chat), then wiring behind a flag.
4. **Avatar v2 drop** (data only).
5. **§3 wow moments**, one hero per branch, starters first: Shield, Ember, Stone, Prism.
6. **§4 reworks:** Shieldwright, Storm and Claw first (they share one barrage).
7. Side-by-side for Lead Dev after each step, flag off until he says it feels on par.

## 6. Co-play (R411, from @machv10's tip; his claim, not confirmed by Roblox)
The creator says Roblox's discovery counts friends playing together. Roblox hasn't confirmed that, but party play is good for retention either way. All of these are drafts and **[code]**:
- **Post-KO "Invite friends" button:** on the KO / respawn card, a button that opens `SocialService:PromptGameInvite(player)` (Roblox's own invite prompt; check `SocialService:CanSendGameInviteAsync` first). Show it at most once per 5 minutes. Kid-safe, because Roblox's prompt applies the account's privacy settings.
- **"Squad" bonus:** +10% Shards while a Roblox friend is in the same server. Check with `Player:IsFriendsWith` once on join (it's a yielding web call, so cache it and never call it per frame). Show a small "Squad +10%" chip. Shards only, never damage.
- **Party up on the same side:** a "Spar with friends" toggle in Settings that makes friends unable to damage each other (friendly-fire off between mutual friends), with their name tags tinted green. It's server-side, so it can't be faked.
- **Spawn near friends:** respawn within 30 studs of an online friend in the server if the spot is safe (not in a fight). This reuses `CombatService.placeFighter`.
- **Measure it:** log `friendsInServer` per session to the existing analytics if CRD adds custom events. Otherwise skip it.

Draft only. Nothing was built, changed in Studio, uploaded or spent.
