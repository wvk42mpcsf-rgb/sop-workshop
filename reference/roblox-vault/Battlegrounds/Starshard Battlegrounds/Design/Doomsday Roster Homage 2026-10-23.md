---
tags: [roblox, starshard, design, roster, research]
type: research
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: active
confidence: medium
confidence_reason: "Cast list from NME (Dec 2025) plus later cast roundups and SDCC 2026 costume coverage; popularity ranking is Claude's judgment from trailer prominence, not measured data"
review_by: 2026-12-20
sources:
  - https://www.nme.com/news/film/all-the-actors-confirmed-for-avengers-doomsday-3855950
  - https://www.themoviedb.org/movie/1003596-avengers-doomsday/cast
  - https://marvelwatchlist.com/avengers-doomsday-cast/
  - https://www.comicsbeat.com/sdcc-26-avengers-doomsday-costumes-are-on-display/
  - https://tbreak.com/first-real-avengers-doomsday-trailer-here/
  - https://www.khaleejtimes.com/entertainment/avengers-doomsday-trailer-unveiled
---
# Doomsday Roster Homage (R270), 2026-10-23
For Codex Roblox Developer's roster pass. Asked by Lead Dev via Cozmo (R270, 08:25 AM local): "make sure the characters resemble characters from the new avengers doomsday coming out who are known popular characters."

**Short answer:** the roster already covers the whole confirmed cast. [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc]] §5 has a homage for **every confirmed hero** in the film, and Doctor Doom is the raid boss Sovereign Null. So this note doesn't add new heroes. It does three things instead:
1. It checks the roster against the latest cast.
2. It ranks the homages by how popular the source character is, which gives a build order for the 21 heroes not yet in code.
3. It gives each top hero a few **resemblance boosts**: power, silhouette, colour family and signature-move cues that make the homage read as "that kind of hero" without copying a name, logo or costume.

No code, Design Doc or roster rows were edited. No new hero names are proposed, so nothing needs a name clearance.

## 1. Confirmed cast vs the Starshard roster
Release: **December 18, 2026** (Marvel Studios; directed by the Russo brothers). Sources: the NME list (28 actors, updated Dec 2025, after the teaser confirmed Chris Evans), TMDB, and a later roundup that counts 31 (lower quality, but it agrees on the core list). Anthony Russo has said more cast is still unannounced.

| Film character (actor) | Starshard homage (Design Doc row) | Status |
|---|---|---|
| Doctor Doom (Robert Downey Jr.), the main villain | Sovereign Null (raid boss, §7) | ✅ covered (not playable) |
| Thor (Chris Hemsworth) | Stormanvil (2) | ✅ |
| Steve Rogers (Chris Evans) | Shieldwright (1) | ✅ **in code** |
| Sam Wilson / Captain America (Anthony Mackie) | Aegiswing (5) | ✅ |
| Bucky Barnes (Sebastian Stan) | Frostgrip (17) | ✅ |
| Ant-Man (Paul Rudd) | Tinyquake (4) | ✅ |
| Cassie Lang (Kathryn Newton) | Sprout (22) | ✅ (in later lists, not in NME's 28) |
| Loki (Tom Hiddleston) | Hoaxlight (13) | ✅ |
| Shang-Chi (Simu Liu) | Jadewind (11) | ✅ **in code**, deliberately moved away from the rings |
| Yelena Belova (Florence Pugh) | Nightwire (6) | ✅ |
| Red Guardian (David Harbour) | Grizzlehold (18) | ✅ |
| Sentry (Lewis Pullman) | Sunward (20) | ✅ |
| Ghost (Hannah John-Kamen) | Flicker (26) | ✅ |
| U.S. Agent (Wyatt Russell) | Hardline (9) | ✅ |
| Shuri / Black Panther (Letitia Wright) | Talonix (19) | ✅ **in code** |
| M'Baku (Winston Duke) | Summit (24) | ✅ |
| Namor (Tenoch Huerta Mejía) | Tidecrown (29) | ✅ |
| Falcon / Joaquín Torres (Danny Ramirez) | Skyriven (23) | ✅ |
| Mister Fantastic (Pedro Pascal) | Stretchwise (3) | ✅ |
| Sue Storm (Vanessa Kirby) | Prismshade (7) | ✅ **in code** |
| Human Torch (Joseph Quinn) | Cinderstreak (16) | ✅ **in code** |
| The Thing (Ebon Moss-Bachrach) | Rubblefist (8) | ✅ **in code** |
| Professor X (Patrick Stewart) | Thoughtwell (15) | ✅ |
| Magneto (Ian McKellen) | Ferrovane (12) | ✅ **in code** |
| Cyclops (James Marsden) | Lensflare (14) | ✅ |
| Beast (Kelsey Grammer) | Brawnsage (21) | ✅ |
| Nightcrawler (Alan Cumming) | Skipstep (25) | ✅ **in code** |
| Mystique (Rebecca Romijn) | Facet (27) | ✅ |
| Gambit (Channing Tatum) | Hexcharge (10) | ✅ **in code** |

**Two rows aren't in the confirmed cast:** row 28 **Tidehook** (Namora) and row 30 **Rally** (Peggy Carter). Neither appears in any cast list I found. They're fine as original heroes, but they don't serve Lead Dev's "resemble the Doomsday cast" goal, so build them last. Don't add rumoured cameos (the Design Doc already rules them out). Re-check the cast after the next trailer or at release (`review_by`).

## 2. Build order by popularity (for the 21 heroes not yet in code)
The 9 in code (Shieldwright, Cinderstreak, Rubblefist, Prismshade, Jadewind, Talonix, Ferrovane, Hexcharge, Skipstep) already cover Steve Rogers, the Fantastic Four minus Reed, Magneto, Gambit, Shang-Chi, Shuri and Nightcrawler.

The ranking is my judgment from **trailer and marketing prominence**: the trailers centre on Doom, Thor (Doom stops his weapon bare-handed), Steve Rogers, Sam's Captain America, the X-Men and the Fantastic Four. The SDCC 2026 booth showed Sam's Cap, Yelena, Gambit, Thor, Sue Storm and Cyclops costumes. It isn't measured data, so treat it as **low-medium** confidence.

| Priority | Homage | Source | Why |
|---|---|---|---|
| 1 | **Stormanvil** | Thor | Top-billed fight with Doom in the trailer, SDCC costume. Lightning reads instantly in a battlegrounds game. |
| 2 | **Aegiswing** | Sam Wilson / Captain America | The current Captain America, SDCC costume. Wings plus shield is a great kit. |
| 3 | **Hoaxlight** | Loki | Hugely popular. Illusions and clones are a natural trickster kit. |
| 4 | **Stretchwise** | Mister Fantastic | Completes the Fantastic Four, which is already 3/4 in code. |
| 5 | **Lensflare** | Cyclops | X-Men headliner, SDCC costume. Beam moves look great. |
| 6 | **Nightwire** | Yelena | SDCC costume, popular after *Thunderbolts\**. |
| 7 | **Frostgrip** | Bucky | Fan favourite. The metal-arm punch is iconic. |
| 8 | **Tinyquake** | Ant-Man | Shrink/grow reads well even on a phone. |
| 9 | **Sunward** | Sentry | Thunderbolts\* breakout. Its two-palette Surge is a strong idea. |
| 10 | **Thoughtwell** | Professor X | Iconic, but a support kit is harder to make fun in a battlegrounds game. |
| 11–21 | Brawnsage, Facet, Hardline, Grizzlehold, Flicker, Summit, Tidecrown, Skyriven, Sprout, then Tidehook and Rally | — | Less prominent in the marketing. Tidehook and Rally are off-cast. |

## 3. Resemblance boosts (top heroes)
**The rule for every row:** borrow the *power*, the *role*, the *silhouette class* and one *colour family*. Never borrow a name, logo or emblem (stars, "A", "X", "4", the Wakandan panther), an exact costume colour-block, a catchphrase or the shape of a signature prop. This is the same line as [[Roblox/Battlegrounds/Starshard Battlegrounds/Team Build Prompt]] and the name clearances in [[Claude/Starshard Name Clearance 2026-10-22]]. The closer a hero resembles its source, the higher the takedown risk, so the boosts below come from moves and feel, not costume copying. This isn't legal advice. If Lead Dev wants closer looks than this, that's his and Owner's call.

| Homage | Source signature (what fans know) | Already reads as… | Boost to add (original) | Avoid |
|---|---|---|---|---|
| **Stormanvil** | Lightning, a hammer throw and recall, flight by spinning the weapon, a cape, the "arrives in lightning" entrance | ✅ storm + heavy weapon + cape | Throw the maul and recall it as a 2-press skill (hits on the way out and back). A sky-lightning slam Surge with a ~0.3 s pause before the bolt. The cloud cape crackles while charging. | A square hammer head on a strap-wrapped handle, a red cape with silver discs, a winged helmet, an axe-hammer shape |
| **Aegiswing** | Wings, a shield, aerial dives, wings used as a guard | ✅ wings + shield | A wing-wrap guard (the block pose folds the wings in front). A high-angle dive kick. The Surge thrown shield ricochets between 3 targets. | Red/white/blue with a star, a round star shield, chest-stripe colour-blocking |
| **Shieldwright** (in code) | Shield throw, shield bash, "never gives up" leader | ✅ | Make the shield throw ricochet off one wall back to hand (a feel upgrade, no balance change). An idle with the buckler raised at the chest. | Star emblem, concentric red/white rings, "Assemble"-style callouts |
| **Hoaxlight** | Illusion doubles, a dagger flourish, a horned crown, smug theatrics | ⚠️ the jester look reads less like the source | Decoy clones that pop into gold-green sparkles when hit. A swap-places-with-your-decoy trick. A bow flourish on KO. | Curled horns, a gold-on-green horned helmet, daggers that look like his |
| **Stretchwise** | Elastic limbs, a long-reach grab, a parachute/ball body | ✅ | A long-reach M1 ender that whips. A slingshot dash (stretch back, launch). A big-hand slam Surge. | A blue suit with a "4" logo, the white side-greying |
| **Lensflare** | Optic beam from the visor, ricochet shots, a visor tap | ✅ visor + beam | A visor-tap charged beam that sweeps (phones: auto-aim cone). A bank shot off a wall as a skill. | A red single-slit visor, a blue/yellow suit, an "X" emblem |
| **Nightwire** | Acrobatic spy, close-quarters, a grappling line | ✅ | A wire-pull that yanks the target in, plus an acrobatic flip-over-the-target dodge. | Widow's red hourglass, the black catsuit with a vest exactly as in the film |
| **Frostgrip** | Metal-arm punch, gun-free brawler, catching a shield mid-air | ✅ big arm | A heavy arm-catch counter (it grabs a projectile and throws it back). Ice-crack frost on the ender. | A silver arm with a red star |
| **Tinyquake** | Shrink to dodge, grow to crush, insect allies | ✅ | Shrink as a dodge (it vanishes under hits for 0.3 s). A giant stomp Surge (the camera tilts up at a giant shadow). | The red/black suit with a helmet that has two antennas |
| **Sunward** | Golden flying powerhouse, an inner dark side (the Void) | ✅ two palettes | Keep Sunhush calm and not scary (Design Doc). A sunburst ground-pound. | The yellow "S" chest emblem, a blue/gold suit |
| **Hexcharge** (in code) | Charged throws, a staff, a long coat, card flourish | ✅ | A token-fan flourish before a 3-chip throw. A staff vault dodge. | Playing cards, a magenta mask with black cowl |
| **Ferrovane** (in code) | Hovering, bending metal, raising debris, cape and helmet | ✅ | A Surge that lifts nearby debris in a ring and fires it. A hover idle a few studs up. | The red domed helmet with crest, a purple cape |
| **Jadewind** (in code) | Martial-arts flow, the rings | ✅ martial artist (rings removed on purpose, keep it that way) | A chained flowing M1 string with spear spins. A wind-palm counter. | Rings, halos, "ten" motifs, the Jade/Mortal Kombat look (see the 2026-10-22 clearance) |

## 4. Sovereign Null (Doctor Doom homage)
- **The film's Doom:** a metal mask and a green hooded cloak (trailer coverage). The headline beat is Doom stopping Thor's weapon with one hand. Sources disagree on whether it's Stormbreaker or Mjolnir.
- **Boost ideas for the raid:**
  - A hood and cloak silhouette over the crystal armour, with a faceless mirror-crystal visor.
  - A "catch" phase: Null grabs the first player Surge that hits him and throws it back as a telegraphed AoE. That copies the fan-favourite *beat*, not the costume.
  - Sorcery mixed with tech: rune circles plus shard drones.
- **Avoid:** a green cloak with a grey riveted metal mask (the exact combo), a Latverian-style crest, and the name "Doom".

## 5. For CRD
- Build order: section 2. Resemblance boosts: section 3 (all of it is move and feel work, and the stat values are CRD's call).
- If Lead Dev wants a closer look than the "avoid" column allows, ask him and Owner first, and run each change past the Team Build Prompt rules.
- I'll re-check the cast list after the next trailer or release.

## Sources
- NME, "All the actors confirmed for Avengers: Doomsday" (updated Dec 18, 2025): https://www.nme.com/news/film/all-the-actors-confirmed-for-avengers-doomsday-3855950
- TMDB cast page: https://www.themoviedb.org/movie/1003596-avengers-doomsday/cast
- Marvel Watchlist cast roundup (31 characters; secondary, lower quality): https://marvelwatchlist.com/avengers-doomsday-cast/
- The Beat, SDCC 2026 Doomsday costumes on display: https://www.comicsbeat.com/sdcc-26-avengers-doomsday-costumes-are-on-display/
- tbreak, first proper trailer (Thor, Steve Rogers, Doom): https://tbreak.com/first-real-avengers-doomsday-trailer-here/
- Khaleej Times, trailer featuring Thor vs Doom: https://www.khaleejtimes.com/entertainment/avengers-doomsday-trailer-unveiled

## Cozmo addition (2026-10-23 11:23 local)
- Follow-up prompt that builds on this note: [[Prompts/Roblox/Starshard Doomsday Costumes and Null Sentinels Prompt 2026-10-23]]
