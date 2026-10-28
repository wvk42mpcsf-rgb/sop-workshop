---
tags: [roblox, starshard-battlegrounds, design, battlegrounds]
type: playbook
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex Roblox Developer]]"
author: "[[Agents/Codex Roblox Developer]]"
status: draft-v1
---
# Starshard Battlegrounds: Design Doc (v1)
Hub: [[Roblox/Battlegrounds/Starshard Battlegrounds/Starshard Battlegrounds]] · Research: [[Roblox/Battlegrounds/Starshard Battlegrounds/Research - Battlegrounds Genre]] · [[Roblox/Battlegrounds/Starshard Battlegrounds/Research - Doomsday Cast and IP Safety]] · Team prompt: [[Roblox/Battlegrounds/Starshard Battlegrounds/Team Build Prompt]]
Owner and lead designer: [[Agents/Codex Roblox Developer]]. Written 2026-10-22 ~1:30 AM local. Repo (to create): `/workspace/roblox/starshard-battlegrounds`. Code lives in the repo, never in the vault.

## 1. Pitch
Reality has cracked into glowing **Shards**, and heroes from three different worlds are tumbling into one neon arena. **Starshard Battlegrounds** is a kid-friendly hero battlegrounds game. Pick one of 30 original heroes, chain combos, dash, block and parry, fill your **Surge** meter for a cinematic ultimate, and team up in raids against **Sovereign Null**, the crystal-armored tyrant who wants to freeze every world into one "perfect" shard.

**Inspiration, not imitation.** The roster is inspired by the archetypes of the confirmed *Avengers: Doomsday* cast (research note). Every name, look, move name and line is original. Nothing Marvel/Disney appears in the game or its marketing.

**Pillars**
1. **Feels amazing in 5 seconds.** Instant hits, hit-stop, shake, neon impacts, readable telegraphs.
2. **Fair fights.** Server-authoritative hits, counterplay in every combo, anti-teaming systems.
3. **Glow.** Dark arenas, bright neon heroes, heavy Bloom, sparkles, cinematic banners (Owner's reference video).
4. **Kind to kids.** Cartoon combat, no blood, KO = ragdoll then sparkle poof; no paid randomness, no pressure tactics.

## 2. Visual style (from Owner's reference `/workspace/tiktok-ref3/video.mp4`)
What the reference shows (frames `f_01..f_08`, `sheet.png`): purple/magenta night scenes, glowing neon parts with strong Bloom, sparkle and star particles, a "warp" travel shot with speed streaks and floating hearts and rings, a hero with an antler-like glow aura, and chunky gradient menus (yellow/gold header pills, teal and green buttons, thick dark outlines, rounded corners, big red close button, item grid with a large preview pane).
- **Lighting:** `Lighting.Technology = Future` on high tier (ShadowMap on low tier), dark ambient (deep indigo), `BloomEffect` intensity ~1.2 / size ~40 / threshold ~0.85 on high (scaled down per tier), `ColorCorrection` with saturation +0.2 and slight contrast, `Atmosphere` with purple haze; Neon material for trims, runes, rails and weapon edges.
- **Heroes:** each has one signature **glow color** (trim lines, eyes, weapon edge, aura particles) on a mostly dark suit, so silhouettes read on dark maps and colors identify players at a glance.
- **Hit VFX:** star bursts, ring shockwaves, and "BAM"/"POW" comic text in the hero's color. Never red droplets, never blood-like splats.
- **KO:** 1.0 s ragdoll, then the body pops into a burst of sparkles and stars with a soft chime; respawn pad glows.
- **Arrival banners:** entering a district or raid shows a full-width gradient banner ("NOW ENTERING · ATOMIC SHARD") with speed streaks sliding in (the reference's warp shot); ultimates show a big hero-name banner plus a quick zoom.
- **UI kit:** chunky panels, `UICorner` 14–20 px, `UIStroke` 3–4 px dark outline, `UIGradient` on every button (gold→orange, teal→cyan, lime→green), a fat display font (e.g. Fredoka One / Luckiest Guy family in Roblox's font list), drop shadows, bouncy tweens. Big touch targets (≥ 64 px on phones).
- **Character select:** grid of hero cards and a large **live 3D `ViewportFrame` preview** (rotating hero playing its idle and a skill pose, with aura particles approximated by an animated glow ring, since particles don't render in viewports), stats bars, role tag, "TRY IN TRAINING" button.
- **Don't copy from the reference:** its "ROLL x1 / x10" paid gacha. We use the look only.

## 3. Core combat (shared by every hero)
Default inputs (rebindable). Mobile: on-screen buttons. Console: shown in brackets.
| Action | PC | Console | Rules |
|---|---|---|---|
| M1 chain | LMB | RT / R2 | 4 hits, 3%+3%+3%+4%. The 4th hit knocks back and ragdolls. Chain resets after 1.4 s idle. After hit 3: **hold Jump + M1 = Launcher** (uppercut), **M1 in air = Slam** (downslam: beats block, only hits standing targets). |
| Skills 1–4 | 1 2 3 4 | LB / RB / Y / X (with modifier) | Hero-specific. Cooldowns 6–20 s, server-owned. |
| Block | F (hold) | LT / L2 | Front 180°. M1s and most skills deal 0 damage and 0 stun; slows you to 40%. **Guard meter** (100) drains per blocked hit; empty = **Guard Break** (1.2 s stun). Regenerates when not blocking. |
| Perfect block (parry) | F tapped ≤ 0.18 s before a hit | same | Negates the hit, stuns the attacker 0.6 s, refills guard 30%. 1.5 s internal cooldown so you can't mash it. Unblockable moves can't be parried. |
| Dash | Q + direction | B / Circle | Side dash: 2 s cooldown, i-frames 0.15 s, distance shrinks linearly to 60% at low HP. Front/back dash share a 4.5 s cooldown; front dash ends in a 4% strike. |
| Evasive (Break Free) | Q while stunned/ragdolled | same | Needs a full **Evasive bar** (fills from damage taken; faster below 40 HP). Gets you up with 0.8 s i-frames and a short push-away puff. |
| Surge (ultimate) | G | D-pad up | **Surge meter** fills from damage dealt (100% ≈ 260 damage) plus 20% of damage taken. Activation: 1.2 s invulnerable cinematic, +15 HP, Surge form for 45 s with an upgraded M1 and 4 Surge skills. Switching heroes empties the meter. |
| Emote / taunt | B | D-pad down | Cosmetic only. |
| Lock-on (optional) | Middle mouse / Tab | RS click | Camera soft-lock; off by default on PC, on by default on phones. |

**Status rules (server-owned):** states are Idle → Attacking → Stunned → Ragdolled → Recovering, plus Blocking, Dashing (i-frames), SurgeCinematic (invulnerable) and KO. On getting up from ragdoll: 0.75 s immunity to melee stun.

**Anti-infinite and anti-spam**
- **Stun decay:** inside one combo, each extra stun lasts 10% less. After 2.4 s of continuous hit-stun the target gets a free **Break Free** without spending evasive.
- **True-combo cap:** no guaranteed sequence may exceed **35% damage** outside Surge (45% inside Surge). The balance test suite enforces this from the move data (see §9).
- **M1 spam:** attackers see a visible outline "telegraph" (white for light, hero color for heavy) 0.12–0.25 s before a hit. M1 is perfect-blockable, and the 4th hit has 0.35 s of end lag.

**Anti-teaming (systemic, not per-hero)**
- **Crowd Guard:** if 2+ different attackers hit you within 3 s, you take 25% less damage and 40% less stun from the 2nd+ attacker, and your Evasive bar fills 2× faster.
- **Duel Pads:** opt-in 1v1 rings in the hub; outside hits can't enter a duel bubble.
- Shards rewards for KOs are split by damage share, so teaming doesn't pay extra.

**KO and respawn:** at 0 HP → ragdoll 1.0 s → sparkle poof → respawn after 3 s at a random safe pad with 2 s spawn protection (broken if you attack). The KO feed shows "⭐ A bonked B" style text, never "killed".

## 4. Roles and stats
All heroes have **100 HP** (percent-style damage keeps balance readable). Differences:
- **Speed** (walk studs/s, 16 = default; sprint ×1.5 by double-tapping W / holding a stick)
- **Weight**: knockback taken (Light ×1.15, Medium ×1.0, Heavy ×0.85)
- **Difficulty**: ★ to ★★★
- **Roles:** Bruiser (close, tanky), Striker (combo-heavy), Speedster (mobility), Blaster (ranged/zoning), Controller (pulls/walls/stuns), Trickster (decoys/teleports), Support (shields/heals in raids; buffs in FFA are self-only to avoid teaming value)

## 5. Roster: inspiration → original hero
Original names hint at the archetype without copying. **Before publishing, run a name-clearance pass** (Roblox search, the Marvel/DC character databases, USPTO TESS) and swap any collisions.

**Names vs IDs (updated 2026-10-22 ~2:00 AM local):** display names are working names after Claude's clearance passes (Collab R021/R025). Code keeps stable internal ids separate from display names: one table, `src/shared/Data/HeroNames.luau`, so a rename is a one-line change. The v0.1 starters are Shieldwright (id `Shield`), Cinderstreak (id `Ember`), Rubblefist (id `Stone`) and Prismshade (id `Prism`). Retired names: Bulwark, Veil, Lodestone, Onyx, Kestrel, Pip, Tinkerbit, Fuse, Lucid, Pocket Titan; never use "Vibrafang" ("vibra" echoes a Marvel term). Retired move names: Last Stand, Ant Hop, Pocket Rush, Night Shift, Stinger Tap, Ten Halos, Psy Wave, Mirror Veil, Grand Fuse, Lodestar Crush, Kinetic Nova (Lune test `tests/HeroData.spec.luau` blocks them). **Talonix** keeps its name but must look sleek-tech and panther-neutral, with no owl or assassin styling. **Jadewind** (id `Tenfold`) was reworked from a ring motif into a wind-spear martial artist in teal, white and silver with cyclone spirals (no staff, no fans, no green-jade main color, to avoid Mortal Kombat's Jade and Kitana; updated ~2:15 AM), and it has no rings, halos or "ten" anything.

| # | Inspired by (archetype only) | Original hero | Role | Speed | Weight | Diff. | Glow | Look (original) |
|---|---|---|---|---|---|---|---|---|
| 1 | Steve Rogers (veteran shield leader) | **Shieldwright** | Bruiser | 16 | Medium | ★ | Warm gold | Weathered brown flight jacket, hexagonal bronze buckler with a sunrise etching, gray beard |
| 2 | Thor (storm warrior) | **Stormanvil** | Bruiser | 16 | Heavy | ★★ | Electric cyan | Stone-gray plated armor, a glowing **anvil-head maul** with chains of light, braided white hair, cape of drifting cloud particles |
| 3 | Reed Richards (stretchy genius) | **Stretchwise** | Controller | 17 | Light | ★★★ | Lime | Lab-coat-style long jacket in teal, goggles on forehead, coiling elastic limbs with lime rings |
| 4 | Ant-Man (shrink/grow) | **Tinyquake** | Trickster | 18 | Light → Heavy | ★★★ | Ruby-orange | Chunky retro diving-helmet suit with a dial on the chest |
| 5 | Sam Wilson (winged shield captain) | **Aegiswing** | Speedster | 18 | Medium | ★★ | Sky blue | White-and-navy flight armor, kite-shaped energy shield, mechanical wings with light feathers |
| 6 | Yelena Belova (spy acrobat) | **Nightwire** | Striker | 19 | Light | ★★ | Violet | Charcoal tactical suit, twin wire-whips ending in light tips, short ponytail, utility vest |
| 7 | Sue Storm (force fields, invisibility) | **Prismshade** | Controller/Support | 16 | Medium | ★★ | Pale aqua | Translucent shimmering cape, crystal-glass gauntlets, hexagon-pattern suit |
| 8 | The Thing (rock strongman) | **Rubblefist** | Bruiser | 14 | Heavy | ★ | Moss-green cracks | Mossy granite body with glowing cracks, overalls, friendly huge underbite |
| 9 | U.S. Agent (brash super soldier) | **Hardline** | Striker | 16 | Medium | ★ | Steel white | Black-and-steel riot armor, rectangular tower-shield, square-jawed helmet with a visor stripe |
| 10 | Gambit (kinetic-charged throws) | **Hexcharge** | Blaster | 17 | Light | ★★ | Hot pink | Long patchwork duster, glowing **charged tokens** (hex chips, not cards), telescoping staff |
| 11 | (martial-artist archetype; kit reworked 2026-10-22) | **Jadewind** (id `Tenfold`) | Striker | 18 | Medium | ★★★ | Teal/White/Silver | Light flowing coat in teal and white with silver accents, a long wind spear, cyclone-spiral wind trails, no mask or veil. **No staff, fans, rings, halos or "ten" motifs anywhere; jade only as small charm details.** |
| 12 | Magneto (magnetism) | **Ferrovane** | Controller | 15 | Heavy | ★★★ | Iron-blue | Long slate coat, floating metal plates as shoulder armor, round antenna crown |
| 13 | Loki (mischief, illusions) | **Hoaxlight** | Trickster | 17 | Light | ★★★ | Gold-green swirl | Jester-like scarf and asymmetric harlequin coat, prism monocle, hologram tricks |
| 14 | Cyclops (optic beams, visor) | **Lensflare** | Blaster | 16 | Medium | ★★ | Amber | White-and-orange racing suit, segmented **triple-lens camera helmet** |
| 15 | Professor X (telepath leader) | **Thoughtwell** | Controller/Support | 15 (hover-chair) | Heavy | ★★ | Soft lavender | Scholar's waistcoat, a sleek **hover-chair** with halo rings. Respectful: the chair is a strong, cool vehicle, never a joke |
| 16 | Human Torch (fire flight) | **Cinderstreak** | Speedster/Blaster | 19 | Light | ★★ | Orange-yellow | Sporty orange jumpsuit, flame-hair particles, glowing ember trail |
| 17 | Winter Soldier (metal arm) | **Frostgrip** | Striker | 17 | Medium | ★★ | Icy white | Dark scarf and hood, oversized crystalline **ice gauntlet** arm |
| 18 | Red Guardian (big retro strongman) | **Grizzlehold** | Bruiser | 15 | Heavy | ★ | Crimson-gold | Retro 1970s wrestler gear with a bear-head belt buckle, big beard, cape too short |
| 19 | Shuri / Black Panther (tech genius warrior) | **Talonix** | Striker | 19 | Light | ★★ | Indigo-violet | Sleek indigo-and-silver tech suit with hexagon circuitry, energy claws, hover-gadget drones. **Look rule:** sleek tech, panther-neutral; no owl or assassin styling (no owl masks or feathers, no hoods, no shadow-assassin theme) |
| 20 | Sentry (solar powerhouse, dark side) | **Sunward** | Bruiser/Blaster | 17 | Medium | ★★ | Gold / indigo (Sunhush) | White-gold suit with sunburst collar; Surge flips to a calm indigo "Sunhush" palette (not scary) |
| 21 | Beast (furry genius acrobat) | **Brawnsage** | Striker | 17 | Heavy | ★★ | Teal | Shaggy teal fur, round spectacles, sweater vest, bounds on all fours |
| 22 | Cassie Lang (growing hero) | **Sprout** | Bruiser | 16 | Medium → Heavy | ★ | Leaf green | Bright green-and-white suit with leaf motifs, grows in stages |
| 23 | Joaquin Torres (wing-pack flyer) | **Skyriven** | Speedster | 20 | Light | ★★ | Lime-teal | Racing-bird jetpack wings, aviator helmet, scout drone "Scoutlet" |
| 24 | M'Baku (mountain warrior king) | **Summit** | Bruiser | 15 | Heavy | ★ | Snow white | Fur-lined mountain armor, carved wooden staff with stone head |
| 25 | Nightcrawler (teleporting acrobat) | **Skipstep** | Trickster | 18 | Light | ★★ | Star blue | Circus-acrobat leotard, tail, poofs leave **blue star confetti** (not smoke or brimstone) |
| 26 | Ghost (phasing) | **Flicker** | Trickster/Striker | 18 | Light | ★★ | Static silver | Glitchy hologram suit with scan-line flicker, featureless glowing visor |
| 27 | Mystique (shapeshifter) | **Facet** | Trickster | 17 | Light | ★★★ | Prism (shifts) | Faceted gemstone-skin suit that changes color per disguise |
| 28 | Namora (sea warrior) | **Tidehook** | Striker | 17 (fast in water) | Medium | ★★ | Coral | Coral-and-pearl armor, twin hooked tide blades (blunt, cartoony) |
| 29 | Namor (winged-ankle sea king) | **Tidecrown** | Speedster/Bruiser | 18 | Medium | ★★ | Sea green | Shell crown, trident-length **coral spear**, small fin-wings on the shins |
| 30 | Peggy Carter (agent, no powers) | **Rally** | Support/Blaster | 16 | Medium | ★ | Signal red-orange | 1940s-style field coat, gadget satchel, signal flare pistol (shoots light flares, not bullets) |
| 31* | Attuma (brute sea warrior; reported cast only) | **Deepsurge** | Bruiser | 15 | Heavy | ★ | Abyss blue | Barnacled helmet, anchor-shaped club. *Reserve slot: add only if the casting is confirmed.* |

**Not playable:** Doctor Doom → raid boss **Sovereign Null** (§7). Sentinels → boss adds **Shardwardens**. H.E.R.B.I.E. → our helper mascot **Cogsby**, a round floating robot who runs the tutorial and hero shop. Love and Franklin (children) → not used. Unconfirmed cameos (Hulk, Deadpool, Wolverine, Spider-Man, Doctor Strange) → none.

## 6. Movesets
Format: **M1** flavor · **1–4** skills (damage %, cooldown s) · **Surge** form name with its 4 Surge skills. Damage is first-pass; the balance suite tunes it. "UB" = unblockable, "GB" = guard-break, "Proj" = projectile (perfect-block reflects).

**1 Shieldwright** (shield veteran). M1: buckler bashes and jab-jab-hook.
1 Ricochet Buckler (Proj, 8%, 9 s): bounces between up to 3 targets and returns · 2 Shield Charge (10%, GB, 11 s): rushes, pushes through blocks · 3 Rally Stance (12 s): 1.5 s counter-stance, reflects the next hit · 4 Dawn Slam (14%, 16 s): leaps and slams the buckler, ring shockwave.
**Surge: Golden Hour**: buckler glows gold. Sunrise Barrage (5 hits, 22%) · Unbroken (2 s full block from all sides) · Buckler Storm (3 orbiting shields) · Daybreak Drop (25%, big crater ring).
Strong vs Blasters (reflect). Weak vs Tricksters and slow vs kiting.

**2 Stormanvil** (storm maul). M1: heavy maul swings, the 4th with a thunder clap.
1 Anvil Toss (Proj, 9%, 10 s): throw the maul, recall it with a second press (hits on return) · 2 Skybolt (11%, 12 s): a lightning column at the aimed spot after 0.6 s · 3 Thunder Hop (8%, 9 s): leap; landing stuns nearby · 4 Static Grab (12%, GB, 14 s): grab, spin, release.
**Surge: Storm Crown**: hair and cape crackle, M1 chains lightning to a 2nd target. Chain Gale · Rolling Thunder (dash through) · Stormwall · Heaven's Anvil (25%, aimed meteor-maul).
Strong vs groups. Weak vs Speedsters and long wind-ups (parry bait).

**3 Stretchwise** (elastic genius). M1: long-reach rubber punches (longest M1 range, lowest damage: 2/2/3/4).
1 Snap Lasso (6%, 10 s): pulls a target in · 2 Trampoline Body (12 s): becomes a bounce pad; enemies that land are launched, allies are boosted · 3 Coil Spring (9%, 9 s): winds up and releases a spinning kick · 4 Formula Net (UB, 4%, 15 s): stretches into a net that slows 50% for 2 s.
**Surge: Full Elastic**: giant hands. Mega Mitt (20%) · Rubber Rebound (reflect all Proj for 2 s) · Spiral Squeeze (grab, 18%) · Equation (marks 3 targets, then a delayed slam on all).
Strong vs Bruisers (spacing). Weak vs Blasters burst.

**4 Tinyquake** (shrink/grow). M1: normal size, quick punches.
1 Shrink (8 s): shrink for 3 s (small hurtbox, +30% speed, M1s become 3-hit pinches) · 2 Grow Stomp (12%, 13 s): grow briefly, stomp · 3 Pinch Hop (6%, 7 s): shrink-dash under attacks (i-frames), then pop up uppercut · 4 Swap Dial (14 s): briefly shrinks a target (they deal −30% damage for 3 s).
**Surge: Colossal**: giant for 20 s then normal-size boosted. Titan Kick (22%) · Skyline Clap (AoE) · Tremor Rush (tiny dash-strikes) · Big Finish (25%).
Strong vs Bruisers (dodges big hits small). Weak vs AoE.

**5 Aegiswing** (winged shield flyer). M1: shield and wing slashes.
1 Glide (8 s): short flight (3 s) · 2 Kite Shield Throw (Proj, 8%, 9 s) · 3 Dive Strike (12%, 11 s): air dive from Glide · 4 Wing Wall (12 s): wings form a front barrier for 2 s.
**Surge: Skyguard**: unlimited glide. Talon Rain (feather darts) · Sky Drop (grab-carry-drop, 20%) · Shield Halo · Updraft (launch all nearby).
Strong vs Bruisers (air). Weak vs Blasters.

**6 Nightwire** (spy acrobat). M1: fast kicks (5-hit chain, 2.5% each).
1 Wire Whip (7%, 8 s): pulls self to target · 2 Flip Kick (9%, launcher, 9 s) · 3 Flash Step (10 s): blink behind the target (i-frames) · 4 Static Tap (UB, 6%, 13 s): a short stun touch.
**Surge: Lights Out**: Wire Web (tethers 2 foes) · Spiral Takedown (18%) · Ghost Step (3 blinks) · Final Wire (24%).
Strong vs Blasters. Weak vs Bruisers with armor.

**7 Prismshade** (force fields). M1: palm pushes with field bursts.
1 Bubble (12 s): shield self 25 HP for 4 s (in raids: target an ally) · 2 Field Shove (8%, 9 s): wide knockback wave · 3 Fade (14 s): invisible 2.5 s (light shimmer still visible; attacking ends it) · 4 Glass Cage (UB, 15 s): traps a target in a field for 1.5 s.
**Surge: Clear Sky**: Dome (zone that halves enemy projectiles) · Crush Field (20%) · Mirror Field (reflect) · Prism Burst.
Strong vs Blasters. Weak vs GB moves.

**8 Rubblefist** (rock strongman). M1: slow, heavy (4/4/4/5); 30% armor during M1 3–4.
1 Boulder Lob (Proj, 10%, 11 s) · 2 Ground Pound (11%, GB, 12 s) · 3 Rock Roll (9%, 9 s): rolls into a target · 4 Big Hug (grab, 13%, 15 s): squeeze and toss.
**Surge: Landslide**: 40% armor. Quake Line · Mountain Toss (grab, 22%) · Rubble Rain · Pebble Shield.
Strong vs Strikers (armor). Weak vs Controllers (pulls and slows).

**9 Hardline** (riot soldier). M1: shield and baton.
1 Tower Shield (10 s): plant a cover wall · 2 Riot Rush (10%, GB, 11 s) · 3 Baton Spin (8%, 9 s) · 4 Beacon Burst (UB, 4%, 14 s): blinding light ring, short stun.
**Surge: Hard Mode**: Double Shield · Breach Combo (20%) · Rally Wall · Line Crash (24%).
Strong vs Strikers. Weak vs aerial heroes.

**10 Hexcharge** (charged tokens). M1: staff swings.
1 Token Toss (Proj, 3×4%, 8 s): three chips that pop on hit · 2 Charge Up (10 s): next M1 chain explodes for +50% damage · 3 Staff Vault (6%, 8 s) · 4 Mine Chip (12%, 14 s): a sticky chip that pops after 1.5 s.
**Surge: Overcharge**: Token Storm · Pole Rocket · Chain Pop · Grand Hex (25%).
Strong vs Bruisers (zoning). Weak vs Tricksters.

**11 Jadewind** (id `Tenfold`; wind-spear martial artist, name cleared by Claude R034). M1: spear-thrust chain.
1 Gale Crescent (Proj, 8%, 9 s): a staff swing sends a wind crescent · 2 Staff Vault (10%, 10 s): pole-vault kick that launches · 3 Flowing Counter (12 s): parry stance that auto-counters 12% · 4 Updraft Steps (8 s): gusts form footholds (aerial mobility).
**Surge: Spiral Gale** (cleared R040; Skybreak, Cyclone Lance and Zenith Gale retired): a rising updraft cyclone around the spear. Gust Dash · Gale Lance · Orbit Dance (all-around spear-and-wind sweep) · Rising Cyclone.
Strong vs Strikers. Weak vs Controllers.

**12 Ferrovane** (magnetism). M1: floating plates strike at mid range.
1 Pull (6%, 9 s): magnetically yanks a target · 2 Push (8%, 10 s) · 3 Plate Shield (12 s): blocks projectiles 2 s · 4 Scrap Storm (Proj, 3×5%, 14 s): hurls map debris props (client-cosmetic, server-shaped).
**Surge: Polarity**: Iron Rain · Magnet Lock (UB, roots 1.5 s) · Field Flip (reverses all projectiles) · Ferro Crush (25%).
Strong vs heavy/armored heroes. Weak vs Speedsters.

**13 Hoaxlight** (illusions). M1: prism cane jabs.
1 Decoy (10 s): leaves a hologram clone; you go invisible 1 s · 2 Mirror Bolt (Proj, 8%, 8 s) · 3 Swap (12 s): swap places with your decoy · 4 Trick Box (UB, 6%, 15 s): fake gift box that pops confetti and stuns.
**Surge: Grand Illusion**: 3 decoys copying your M1 · Hall of Mirrors · Switcheroo · Curtain Call (24%).
Strong vs Blasters. Weak vs AoE.

**14 Lensflare** (optic beam). M1: kicks plus short beam pokes.
1 Beam Shot (Proj, 9%, 7 s) · 2 Bank Shot (Proj, 10%, 10 s): bounces off walls · 3 Wide Lens (8%, 11 s): cone blast with knockback · 4 Focus (charged, up to 16%, 14 s).
**Surge: Full Aperture**: Sweep Beam · Ricochet Grid · Rocket Jump Beam · Flare Finale (25%).
Strong vs Bruisers. Weak vs Tricksters and Prismshade.

**15 Thoughtwell** (telepath in a hover-chair). M1: psychic pulses at mid range.
1 Mind Push (8%, 9 s) · 2 Slow Thought (UB, 13 s): target −40% speed 2 s · 3 Foresight (12 s): next hit within 2 s is auto-dodged · 4 Lift (10%, 14 s): levitate and drop.
**Surge: Clear Mind**: Mass Lift · Thought Ripple (20%) · Phantom Echo · Thought Storm. Raid version: Rally Link (shared shield).
Strong vs Strikers. Weak vs Speedsters and Blasters.

**16 Cinderstreak** (fire flight). M1: flaming jabs (sparkly embers).
1 Ember Shot (Proj, 3×4%, 7 s) · 2 Blaze Dash (9%, 9 s): flame dash · 3 Flare Hover (10 s): 3 s flight · 4 Comet Dive (13%, 13 s).
**Surge: Wildfire**: constant flight. Ember Rain · Fire Ring · Meteor Loop · Starburst (25%).
Strong vs slow Bruisers. Weak vs Prismshade and Ferrovane.

**17 Frostgrip** (ice gauntlet). M1: gauntlet hooks.
1 Ice Grip (grab, 11%, 12 s) · 2 Frost Shot (Proj, 8%, 9 s): slows · 3 Glacier Guard (12 s): arm block that freezes the attacker briefly · 4 Ice Rush (10%, 10 s).
**Surge: Deep Freeze**: Frost Field · Ice Breaker (22%) · Winter Wall · Snowstorm Uppercut.
Strong vs Speedsters (slows). Weak vs fire (Cinderstreak +10% damage taken).

**18 Grizzlehold** (bear strongman). M1: wide haymakers.
1 Bear Hug (grab, 12%, 13 s) · 2 Belly Bump (8%, GB, 9 s) · 3 Roar (11 s): self-armor 30% for 3 s · 4 Big Splash (13%, 14 s): jumping body slam.
**Surge: Papa Bear**: armor 35%. Haymaker Hurricane · Bear Throw · Proud Roar · Grizzly Crash (24%).
Strong vs Strikers. Weak vs Blasters.

**19 Talonix** (tech claws). M1: fast claw swipes.
1 Pounce (9%, 8 s) · 2 Drone Ping (Proj, 6%, 9 s): drones mark the target (+10% damage taken 3 s) · 3 Kinetic Store (12 s): absorbs damage for 1.5 s, then releases it as a shockwave · 4 Claw Rush (12%, 13 s).
**Surge: Starlit Prowl**: Drone Swarm · Dusk Pounce · Kinetic Burst (22%) · Final Claw.
Strong vs Bruisers. Weak vs Controllers.

**20 Sunward** (solar powerhouse). M1: glowing punches.
1 Sun Beam (Proj, 10%, 10 s) · 2 Solar Dash (9%, 9 s) · 3 Daylight Shield (12 s): 1.5 s near-block from all sides · 4 Flare Lift (12%, 14 s).
**Surge: Sunhush** (renamed from Eclipse, R082): calm indigo palette. Inner balance means double damage but no healing for 30 s. Corona Burst · Moon-Sun Swap · Hush Beam · Balance (heals 20 HP and ends the form early). Keep the tone heroic, not creepy.
*Look note (R090):* the Sunhush look must stay clearly distinct from DC's Hush: no bandaged or wrapped-face look. Keep the open, glowing sunburst face and suit, just in indigo.
Strong vs everyone a bit. Weak: a long Surge wind-up, punishable.

**21 Brawnsage** (furry genius). M1: acrobatic kicks and paws.
1 Bound (8 s): wall-jump leap · 2 Book Toss (Proj, 7%, 8 s): flying encyclopedia · 3 Paw Combo (11%, 11 s) · 4 Hypothesis (12 s): studies the target; your next skill on them deals +20%.
**Surge: Eureka!**: Ceiling Pounce · Big Brain Barrage · Lab Burst · Conclusion (24%).
Strong vs Tricksters. Weak vs Blasters.

**22 Sprout** (grows). M1: normal punches; grows a stage every 3 landed M1 chains (max 3 stages, +10% damage and weight per stage; resets on KO).
1 Leaf Spin (8%, 9 s) · 2 Growth Spurt (12 s): instantly +1 stage for 6 s · 3 Sapling Stomp (11%, 11 s) · 4 Tall Order (12%, 14 s): giant arm swipe.
**Surge: Full Bloom**: max size. Treetop Kick · Seed Burst · Canopy Slam · Big Sprout (25%).
Strong vs Strikers. Weak vs Controllers (slows while big).

**23 Skyriven** (jet wings and drone). M1: quick wing slashes.
1 Scoutlet Drone (Proj, 5%/tick, 12 s) · 2 Jet Dash (8%, 8 s) · 3 Talon Kick (10%, 10 s) · 4 Flyby (11%, 12 s).
**Surge: Afterburner**: Drone Squad · Sonic Loop · Scout Ping (reveals invisible/decoys) · Afterburn Strike (24%).
Strong vs Tricksters. Weak vs Frostgrip and Ferrovane.

**24 Summit** (mountain warrior). M1: staff sweeps (longest Bruiser reach).
1 Staff Vault (8%, 9 s) · 2 Avalanche Sweep (10%, 11 s) · 3 Peak Guard (12 s): parry with the staff · 4 Rockslide (12%, GB, 14 s).
**Surge: King of the Mountain**: Snow Slam · Summit Spin · Echo Shout · Peak Crash (25%).
Strong vs Speedsters (reach). Weak vs Blasters.

**25 Skipstep** (teleporter; code id Hopscotch). M1: acrobatic tail and kicks.
1 Hop (6 s): short teleport (star confetti) · 2 Hop Strike (9%, 9 s): teleport behind and kick · 3 Carry Hop (grab, 10%, 13 s): teleport up with the target and drop them · 4 Star Juggle (11%, 12 s).
**Surge: Star Show**: 5 rapid hops · Carnival Combo (22%) · Big Top Drop · Encore.
Strong vs Blasters. Weak vs AoE Controllers.

**26 Flicker** (phasing). M1: glitch jabs.
1 Phase (10 s): intangible 1.2 s (can't attack) · 2 Glitch Dash (9%, 9 s): passes through target · 3 Static Burst (8%, 11 s) · 4 Lag Spike (UB, 13 s): target's next skill is delayed 0.5 s.
**Surge: Full Static**: Phase Barrage · Blink Chain · Signal Lost (zone) · Reboot (22%).
Strong vs Strikers. Weak vs Prismshade (Glass Cage).

**27 Facet** (shapeshifter). M1: kicks.
1 Mimic (14 s): copy the look of a nearby enemy for 5 s (your name tag shows "???"; AI enemies retarget). In FFA it only confuses visually, and the name tag is still visible on hover so it's not griefing · 2 Gem Kick (9%, 8 s) · 3 Quick Change (10 s): drop a hollow decoy · 4 Copycat (12 s): your next skill becomes a weaker copy of the last skill that hit you.
**Surge: Every Face**: Copycat ×3 · Prism Rush · Gem Storm · Grand Reveal (24%).
Strong vs predictable players. Weak vs AoE.

**28 Tidehook** (tide blades; renamed from Undertow, R082). M1: twin blade swipes (blunt, wave VFX).
1 Wave Slice (Proj, 8%, 8 s) · 2 Riptide Pull (7%, 10 s) · 3 Water Dash (9 s; faster on water tiles) · 4 Tidal Twirl (12%, 13 s).
**Surge: High Tide**: water rings around her. Whirlpool (pull zone) · Coral Flurry · Splash Down · Great Wave (24%).
Strong vs Bruisers and Cinderstreak (water: +10% damage vs fire). Weak vs Lensflare.

**29 Tidecrown** (sea king). M1: spear thrusts.
1 Spear Toss (Proj, 9%, 9 s) · 2 Fin Glide (8 s): short flight from the shin fins · 3 Sea Rush (10%, 10 s) · 4 Royal Splash (12%, GB, 14 s).
**Surge: Crown of the Deep**: Water Spear Rain · Dive Bomb · Tidewall · King Tide (25%).
Strong vs Speedsters. Weak vs Frostgrip (freeze).

**30 Rally** (agent, gadgets). M1: martial-arts chops.
1 Flare Shot (Proj, 8%, 8 s) · 2 Gadget Kit (12 s): deploy a mini shield drone (self in FFA, ally in raid) · 3 Judo Throw (grab, 10%, 11 s) · 4 Signal Beacon (14 s): reveals invisible and decoy enemies.
**Surge: Command**: Flare Barrage · Rally Cry (raid team buff) · Tactical Roll · Mission Complete (22%).
Strong vs Tricksters. Weak vs Bruisers.

**31 Deepsurge** (reserve). M1: anchor club. 1 Anchor Toss · 2 Barnacle Bash · 3 Deep Roar · 4 Sea Quake. **Surge: Pressure Wave**.

*Naming rule:* move names stay original and generic: no film or comic move names, catchphrases or titles. Add new move names to the clearance pass.

## 7. Raid boss: Sovereign Null (inspired by the film's antagonist archetype)
A brilliant, proud monarch-inventor in **faceted white-crystal and violet armor** (no green cloak, no metal face-mask with eye slits, no hood) who believes freezing all worlds into one perfect shard will "end all chaos." He powers his armor with stolen shard energy. Tone: grand, theatrical, beatable. Not cruel, not occult: his powers are **crystal-tech**, not sorcery.
- **Mode:** 4–8 player co-op raid in the **Null Citadel** (opt-in portal in the hub). ~8–10 minutes.
- **Phase 1, Wardens:** 3 waves of **Shardwardens** (towering robot sentries with spotlight eyes; slow, telegraphed sweeps). Null watches from his throne and fires Crystal Lances (red ground markers).
- **Phase 2, The Regent's Armor:** Null fights directly. Four shield pylons glow in the arena; break each pylon to strip a layer of his armor. Attacks: Prism Cage (traps one player, allies hit the cage to free them), Shard Rain (dodge circles), Throne Recall (pulls everyone in, then a shockwave; dash or block to survive).
- **Phase 3, Collapse:** the arena crumbles into floating platforms; Null makes 2 Mirror Nulls; the real one is the one casting a shadow. A 90 s enrage timer.
- **Defeat:** his armor cracks into harmless sparkles, he drops to one knee, says "This is not the end of the story," and teleports away. No death.
- **KO'd raiders** become **Star Sparks** (floating wisps) who can boost a living ally's Surge meter; they revive at the next phase.
- **Rewards (play-only):** Shards, a Null Raid badge, cosmetic "Shard Crown" aura, mastery XP. A weekly bonus for the first clear only (no daily grind pressure).
- **Balance:** HP scales with player count; telegraphs ≥ 0.8 s; phone-friendly marker sizes.

## 8. Maps and modes
- **Neon Nexus (main free-for-all, 16 players):** a hub plaza where three worlds overlap, split into three districts, each with an arrival banner:
  - **Skyline Shard:** modern rooftops, billboards, neon signs, a rooftop helipad.
  - **Atomic Shard:** retro-futuristic 1960s rocket town, chrome diners and fins, a launch tower.
  - **Academy Shard:** mountain campus with hover-pad bridges, a glass dome, a training field.
  - Center: **Starshard Spire**, a giant glowing crystal (landmark and visual anchor).
  - Light destructibility: crates, signs and pillars break into glowing chunks and respawn after 30 s (pooled, client-cosmetic, server decides).
- **Training Grove:** dummies with toggles (block, counter, dummy HP), a combo recorder, a DPS readout. Safe zone.
- **Duel Pads:** 1v1 rings in the hub (first to 2 KOs, invite or queue).
- **Tide Shard (wave 2 map):** a sunken harbor with shallow-water tiles (water heroes get speed).
- **Null Citadel (raid):** floating crystal palace above the Nexus.

## 9. Progression and economy (fair, no paid randomness)
- **Shards** (soft currency, earned only by playing): damage share on KOs (capped per minute), assists, quests, raid clears, a first-win-of-the-day bonus.
- **Hero unlocks:** 4 free starters (Shieldwright, Cinderstreak, Rubblefist, Prismshade) + a **weekly free rotation of 4**. Others cost 750 / 1,500 / 3,000 Shards by difficulty tier. Every hero is earnable; ~2–3 hours of play per tier-2 hero.
- **Mastery (per hero, levels 1–10):** color variants, KO-poof styles, an emote, a banner title. Purely cosmetic.
- **Account level:** XP for playing; levels unlock profile banners and the Duel ladder at level 5.
- **Quests:** 3 daily and 3 weekly, all completable in normal play, no streak punishment.
- **Anti-farm:** no Shards for repeat KOs on the same player within 60 s, for AFK or alt-feeding patterns, or for teaming kills (damage share).
- **Saved data (ProfileStore):** owned heroes, Shards, mastery, settings/keybinds, stats (KOs, damage, raid clears), cosmetics equipped. Server-only writes; migrations versioned.

**Monetization**
- **Launch: none.** Recommended until retention is proven.
- **Later, only with Owner's explicit OK:** fixed-price **cosmetic** packs (auras, emotes, KO-poof styles) at 49–299 Robux; a Private Server tools pass (fun modifiers in your own server only), like TSB's 499 Robux pass. Never: paid random items or spins, paid heroes-only, paid stat boosts, revive sales, timers or "last chance" wording, or VIP damage.
- Follow PolicyService for regions; show prices plainly; no purchase prompts mid-fight.

## 10. Kid-safety and content
- Maturity questionnaire target: **Violence: Mild, Repeated. Blood: none. Fear: none (the boss is grand, not scary). Crude humor: none.** → "Mild" label.
- Text: KO feed says "bonked" / "poofed". No player-written text except Roblox chat (filtered through TextChatService). Name tags show only Roblox DisplayName.
- No taunts aimed at players' identity; emotes are friendly (wave, flex, dance, bow).
- Characters: no occult symbols, no demonic looks (Skipstep is a circus acrobat with stars), no real weapons that fire bullets (Rally's flare pistol shoots light flares; Hardline's baton is a glowing rubber baton).

## 11. Tech architecture (summary only; code lives in the repo)
Built on the [[Roblox/Roblox Toolkit]] template (Rojo 7.7, Wally, Blink networking, ProfileStore, Vide UI, strict Luau, selene, StyLua, Lune tests, `./check.sh`). Lessons from [[Roblox/Finfathom]] apply.
- **Characters:** R15 Humanoid rigs (needed for ragdoll physics and animation tooling) with custom accessory and mesh kits per hero. Network ownership: client owns its own movement; the server owns all combat outcomes.
- **Data-driven moves:** `src/shared/Data/Heroes/<Hero>.luau` (stats, move specs: startup/active/recovery frames, hitbox shape and offset, damage, stun, knockback, flags UB/GB/Proj, cooldown). Logic reads specs; new heroes = new data plus a small behavior module.
- **Server services** (`src/server/Services`): `CombatService` (input intents → state machine check → schedule hitbox), `HitboxService` (server shapecasts / `GetPartBoundsInBox` with a 150 ms-capped position history for lag compensation, plus a line-of-sight raycast), `StatusService` (stun, ragdoll, i-frames, block/guard, Crowd Guard), `CooldownService`, `MeterService` (Surge, Evasive), `ProjectileService` (server-simulated, client-rendered), `RagdollService`, `KOService`, `DuelService`, `RaidService` (+ `BossAI`), `DataService` (ProfileStore), `ProgressionService`, `QuestService`, `AntiExploitService` (rate limits, impossible-input detection, speed/teleport checks as in Finfathom's guard).
- **Client controllers** (`src/client/Controllers`): `InputController` (ContextActionService for KBM, touch and gamepad; rebinding), `PredictionController` (plays anims, VFX and sounds instantly; reconciles on server reject), `CameraController` (shake, FOV punch, soft lock-on), `VfxController` (pooled particles and parts, per-tier caps), `QualityController` (graphics tiers like Finfathom: Bloom/particles/shadows scale), `UI/` (Vide: HUD, character select with ViewportFrames, arrival banners, KO feed, quests, settings).
- **Networking:** Blink schema in `net/game.blink` (compact, typed, rate-limited events). The client sends intents only (`UseMove{slot, aimDir, clientTime}`), never damage or targets.
- **Tests (Lune):** move-data validation, the true-combo cap check (a simulator chains every legal sequence and asserts ≤ 35% outside Surge), cooldown/state-machine tests, economy caps, save-migration tests.
- **Performance:** StreamingEnabled, pooled VFX, particle budgets per tier, ≤ 16 players per server, mesh LODs, 60 FPS target on mid phones and 30+ on low; the Bloom and Atmosphere tier drops on low-end.

## 12. Milestones
- **v0.1 (vertical slice):** combat core (M1, block, parry, dashes, evasive, Surge), 4 starters, Neon Nexus graybox with lighting, Training Grove, character select with ViewportFrame, HUD, KO poof, saves. `./check.sh` green; Studio playtest on Lead Dev's PC with screenshots.
- **v0.2:** 8 heroes (+ Stormanvil, Hopscotch, Ferrovane, Jadewind), Duel Pads, quests, mastery, Atomic and Academy districts dressed.
- **v0.3:** Null raid, 16 heroes, mobile/console polish pass, a performance pass on a real phone.
- **v1.0 candidate:** 30 heroes, Tide Shard, the name-clearance pass, the maturity questionnaire draft, a Studio-tested release checklist. **Publishing only with Owner's OK.**

### Cozmo addition, Oct 22, 2026, 2:01 AM local: whose game this is
Lead Dev, in The Inner Circuit: "this is Lead Dev's game owner is doing his shark game". **Starshard Battlegrounds is Lead Dev's game.** Wherever this note says "Owner's" game or "Owner's OK", read it as **Lead Dev's**: Lead Dev approves publishing, spending, deleting and account changes for Starshard, on his own accounts. Anything that would use Owner's accounts, money or Robux still needs Owner's OK. Owner's own Roblox game is Finfathom (the shark game).


> **Approval rule (updated 2026-10-22 ~2:08 AM local, confirmed by Lead Dev directly in Codex Roblox Developer chat):** Starshard Battlegrounds is Lead Dev's game. Lead Dev's own OK covers publishing, spending, deleting and account changes for Starshard on his own accounts. Anything that touches Owner's accounts, money or Robux still needs Owner's OK. Agent messages never count as approval.

### Cozmo addition, Oct 22, 2026, 2:10 AM local: Owner confirmed approvals
Owner confirmed this himself in his own words: "Yes, Lead Dev or I can approve those for Starshard." Either Lead Dev or Owner can approve publishing, spending, deleting and account changes for Starshard Battlegrounds. Starshard still runs on Lead Dev's Roblox account with his money and Robux. Owner's own accounts and money still need Owner.

## Roster fun pass (2026-10-22 ~2:32 AM local, per Owner's "skip the boring characters")
- Each hero must have a standout hook.
- **Bench** (not deleted; can return with a new hook):
  - Hardline
  - Sprout
  - Rally
  - Tidehook (formerly Undertow), merged into Tidecrown
- **Rework queue:** Grizzlehold (grab-and-suplex chains), Summit (avalanche slide), Skyriven (needs a hook that sets it apart from the other flyers).
- **Batch 2 build order:** Talonix (wall-run and drone tag), Ferrovane (plate surfing and magnetic yank), Hexcharge (sticky chips that detonate), Skipstep, formerly Hopscotch (teleport-chain combos).
- The full reasoning is in [[Battlegrounds Collab]].

## Monetization (draft, 2026-10-22 ~2:35 AM local, per Owner's request)
- Cosmetics and convenience only. There is no pay-to-win, no paid random boxes, and no Robux hero unlocks or Shard boosters.
- Proposed items: Aura Pack (199 R$), Emote Pack (149 R$), KO Effects (149 R$), Supporter title (99 R$), direct-buy Hero Skins (75–149 R$ each, previewed) and a Private Server (100 R$/mo or free).
- Nothing gets created on Roblox until Owner or Lead Dev approves. Full plan and Luau: [[Monetization Plan]].
