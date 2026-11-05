# ITEM REVAMP PLAN - Survive On Pillars (SOP Test)

State recorded: Nov 5, 2026, ~7:45 AM ET. Live test place: **v721 PRIVATE**. Written by Instinct; covers the Nov 4 11 PM brief (owner iMessage).

## Rules in force (from the Nov 4 brief + INSTINCT_HANDOFF.md)
- SOP Test only, PRIVATE. Never NEWSOP, never public, never the gamepass or player data.
- **ZERO new asset uploads from Nov 5 7:35 AM ET onward** (owner: account is one moderation strike from a 7-day ban - his words, standing not independently verified). VFX from built-ins + existing assets only.
- Locked byte-identical: Shop, DataSaveCore, DataManager, Battle Pass, purchase logic, KitAbilityUI/SOPActionHUD, CenterLootSpawner, FontEnforcer, RoundSystem, PillarCollapse, Water* scripts, Chronos cutscene, Neo reveal, 7 blessing cutscene modules. No odds/economy changes. No blessing/avatar changes.
- Kid-friendly art rules; player-facing text says "blessing"; FredokaOne; 0 new compile errors (51 pre-existing).
- No aim assist (owner rejected it Nov 2). The Nov 4 brief asks for range FEEDBACK (in-range coloring, ground previews, ghost placement, hit markers) - feedback, not assist. Latest brief governs this scope.

## What shipped overnight (v714 -> v721, all PRIVATE, all byte-verified after publish)
**Nothing below has been runtime-tested.** Payload wiring is verified in source; actual in-game behavior is unobserved. Needs the Studio multiplayer pass in section 6 of the brief before any of it is called working.

| Ver | Change |
|---|---|
| v714 | Crosshair + use-feedback revamp (kid-friendly reticle states, hit-confirm markers, use pulses) |
| v716 | 3 new items: Tide Wave (AoE slam), Pillar Pop (temporary pillar), Gull Call (dive-bomb) - defs, server/client handlers, FX, sounds, bot routes |
| v717 | 3 new-item icons (frameless transparent renders) |
| v718 | 6 dark-on-dark glossy icons rim-lit for dark slots (Wrecking Ball, Bowling Ball, Anvil Drop, Swing Hook, Climbing Claws, Pillar Cannon; Iron Anchor also rim-fixed then fully restyled in v719) |
| v719 | 23 flat-2D icons restyled to glossy 3D frameless (18 combat, 5 movement); Kick Me Sign deliberately untouched |
| v720 | Tide Wave aim ring at its real 14-stud radius (AimCore) |
| v721 | Snow Plow charge-lane aim dots + Gull Call 30-stud range ring |

Icon note: the 32 icon images live in v721 were uploaded BEFORE the zero-upload rule arrived (Nov 5 7:35 AM). All passed moderation. No uploads since; none planned. 1 uploaded id is unreferenced (superseded Iron Anchor rim-fix).

## Verified against the brief's hard rules
- Locked scripts incl. FontEnforcer + cutscene modules: programmatic v713->v721 comparison, 0 changed/missing/new.
- All 17 KitRigs present (KW = "Keyboard Warrior").
- Compile parity 51=51. PRIVATE confirmed after every publish. Rollbacks v712-v721 retained.
- Give contract: RoundSystem picks UNIFORMLY by tool name from ServerStorage.Items (source-verified). CenterLootSpawner same folder, uniform. The ui.rarity weight table feeds only the dormant ItemsV2 pool (no live caller) + Index grouping. Adding 3 tools keeps the contract exactly; per-give chance per item moved 1/76 -> 1/79, the inherent cost of "new ones too." No odds logic or weight tables touched.

## The roster (79 items) vs the brief's wish list

The brief's ~24 mechanics ideas map almost 1:1 onto the EXISTING roster:

| Brief idea | Already in game as |
|---|---|
| Boxing Glove Punch | Spring Glove |
| Wind Gust / Leaf Blower | Gust Fan |
| Bouncy Ball launcher | Rubber Ball / Bowling Ball |
| Shockwave Stomp | Shockwave Drum / Slam Hammer / Tide Wave |
| Pie Throw (blind) | Flash Bomb / Smoke Bomb |
| Banana Peel | Banana Peel (exact) |
| Bounce Pad | Launch Pad / Trampoline |
| Grapple Hook | Hookshot / Swing Hook |
| Glider / slow-fall | Phoenix Feather / Balloon Bundle |
| Rocket Boots dash | Dash Boots / Jetpack |
| Jump Boost | Spring Boots / Turbo Soda / Bounce Helmet |
| Plank Bridge | Plank Bridge (exact) |
| Platform Block | Pillar Pop (NEW, v716) |
| Wall | Jelly Wall |
| Bubble Shield | Shield |
| Anchor | Iron Anchor (exact) |
| Feather (fall save) | Phoenix Feather / Life Buoy |
| Freeze Ray | Freeze Ray (exact) |
| Swap | Swap Blaster |
| Magnet pull | Black Hole Bomb (pull) |
| Gravity Flip | Moon Milk |
| Chaos dive-bomb | Gull Call (NEW, v716) |

Genuine gaps (in the brief, not in the game): snowball volley, a true magnet item, shrink/grow, pie-in-face splat UI.

**Recommendation (needs owner OK):** do NOT cut 79 -> 12-16. The brief's own ideas mostly ARE the current roster; cutting would remove mechanics the owner asked for by name. Treat 12-16 as the flagship mix the round experience should lean on, and rework weak items in place, in playtested batches, instead of bulk removal. No items were removed overnight.

## Full audit (all 79 items, from live v721 defs)

### Core (13 meter/charge/melee/throw staples)
| Item | Rarity | Uses/CD | What it does |
|---|---|---|---|
| Banana Peel | Common | 2 / 0.6s | Throw it (2 peels). Hit someone = a small knock back. Miss = it lands as a slip trap: whoever steps on it slides away. Never you. |
| Black Hole Bomb | Epic | 1 / 0.8s | Throw it: a mini black hole PULLS everyone nearby in for a second, then pops them all out. |
| Bubble Wand | Epic | 3 / 1.5s | Blow a big wobbly bubble. Whoever it touches gets trapped inside, lifted up and floated away for 1.5 s, then POP! 3 bubbles. |
| Comet Gauntlet | Epic | 3 / 2.0s | Leap high toward where you aim and crash down like a comet: a shockwave blasts everyone around where you land. Never jumps you ... |
| Fireball | Common | 2 / 0.8s | Throw it: it explodes where it lands and blasts everyone nearby away. 2 throws. |
| Firework Rocket | Rare | 3 / 1.0s | Fire a rocket straight where you aim. At the end of its flight (or when it hits someone) it bursts into a 5-arm STAR of sparks ... |
| Freeze Ray | Rare | 2 / 1.5s | Freeze someone in a block of ice for 1.5 s. Hit the ice and it shatters, sending them flying. 2 zaps. |
| Frost Axe | Rare | 4 / 0.4s | Throw it and it spins out and boomerangs back. On the way out it FREEZES whoever it hits for 1 s; on the way back it smashes th... |
| Gust Fan | Common | 0 / 0.2s | Hold to blow: everyone in front of you is pushed back in steady gusts. 3 s of wind. |
| Hookshot | Rare | 3 / 1.2s | Fire the claw. Hit a pillar: you get reeled over. Hit a player: you YANK them toward you. 3 shots. |
| Jelly Wall | Rare | 2 / 1.0s | Throw it: a wobbly jelly wall pops up where it lands, across your throw, for 6 s. It blocks shots, and anyone who runs or flies... |
| Launch Pad | Common | 1 / 0.5s | Throw it: it lands as a launch pad facing the way you threw. Step on it to launch ~50 studs that way. An enemy launched off cou... |
| Longbow | Common | 5 / 0.75s | Hold to draw, release to shoot. 5 arrows; a full draw flies far and hits hard. |
| Magma Wrench | Epic | 3 / 1.8s | Wind up and SLAM: a line of 4 fire geysers bursts out in front of you and pops everyone it catches up into the air. 3 slams. |
| Mirror Decoy | Rare | 1 / 1.0s | Throw the mirror: a shiny copy of you appears where it lands and runs on for 4 s. The first enemy to touch or hit it makes it p... |
| Phoenix Feather | Rare | 0 / 0.2s | Hold while falling to glide, tap in the air to flap back up. 5 s of fire, then it burns out. |
| Rubber Ball | Common | 3 / 0.7s | Throw a bouncy ball: it bounces off pillars and the ground up to 3 times. Every bounce before it hits someone makes the hit har... |
| Shadow Knife | Epic | 4 / 1.4s | Click: blink BEHIND the nearest enemy in front of you and stab them back the way you came. Nobody close? A quick shadow dash. 4... |
| Shield | Rare | 0 / 0.2s | Hold to raise it: nothing can push, pull, swap or freeze you while it's up. 7 s meter that recharges. |
| Slam Hammer | Epic | 3 / 1.6s | Raise it and SLAM: everyone around you (8 studs, every side) gets popped up and away. 3 slams. |
| Spring Glove | Rare | 0 / 1.1s | Click: a boxing glove shoots out on a spring and KAPOWs whoever is in its path, up to 16 studs away, even across the gap to the... |
| Swap Blaster | Epic | 1 / 0.5s | Aim at someone and click to swap places with them. |
| Thunder Bat | Epic | 6 / 1.0s | Hold to charge, let go to swing. A full charge calls lightning on whoever you hit, with a shockwave and a chain to the next ene... |
| Turbo Soda | Common | 1 / 0.5s | Drink it: run 35% faster and jump 50% higher for 8 s. |
| Wind Sword | Rare | 0 / 0.9s | Slash: hits close up AND sends a wide wind wave forward that shoves everyone it passes. No ammo: just a cooldown. |

### Combat extras (27)
| Item | Rarity | Uses/CD | What it does |
|---|---|---|---|
| Anvil Drop | Rare | 2 / 1.4s | Aim at a spot and click: a shadow marks it, then an anvil SLAMS down there and knocks everyone under it away. Everyone can see ... |
| Bear Trap | Rare | 2 / 1.0s | Set a trap where you aim. The first enemy who steps on it gets SNAPPED and can't move or jump for 1.4 seconds. Then knock them ... |
| Bola | Common | 2 / 1.2s | Aim and throw: the bola wraps around the first person it reaches. For 2.5 seconds they're tangled: half speed and NO jumping. A... |
| Bowling Ball | Common | 2 / 1.2s | Bowl it along the ground: the ball rolls straight ahead, hops narrow gaps, and knocks over everyone in its lane. STRIKE! Jump o... |
| Bumper Post | Rare | 2 / 1.0s | Plant a pinball bumper where you aim. For 12 seconds anyone who runs into it gets BOINGED away hard. Guard your edge with it! Y... |
| Cactus Suit | Rare | 2 / 2.0s | Put on a spiky cactus suit for 6 seconds: anyone who gets close to you gets PRICKED and bounced away. Nobody can rush you! 2 su... |
| Flash Bomb | Common | 2 / 1.4s | Lob it: it pops in a blinding FLASH. Everyone nearby who's looking at it can't see for almost 2 seconds. Look away to dodge it!... |
| Frying Pan | Rare | 3 / 1.6s | Raise the pan at the right moment: if anyone hits you in that split second, CLANG! Their hit is cancelled and THEY get blasted ... |
| Glue Bottle | Common | 2 / 1.2s | Lob it at a spot: it splats into a sticky glue puddle for 8 seconds. Anyone standing in it walks super slowly and can't jump. G... |
| Grabby Hand | Epic | 1 / 1.0s | Aim at someone right in front of you to grab them, lift them over your head and THROW them wherever you aim. Aim at the water! ... |
| Gull Call | Epic | 2 / 2.5s | Cry out: a seagull swoops in and DIVE-BOMBS the nearest enemy within 30 studs, knocking them the way it's diving. Nobody close ... |
| Iron Anchor | Rare | 1 / 1.0s | Drop anchor: for 6 seconds you're HEAVY. Every hit on you only moves you 40% as far, but you walk a bit slower. 1 anchor. |
| Kick Me Sign | Rare | 1 / 1.0s | Slap the sign on whoever is right in front of you. For 7 seconds every hit on them sends them 1.5x as far. Everyone can see it.... |
| Lasso | Rare | 2 / 1.5s | Aim and throw: the loop flies straight out up to 26 studs and the first person it catches gets YANKED about 8 studs toward you.... |
| Life Buoy | Epic | 1 / 1.0s | Put it on: for 25 seconds, the first time you get knocked off, the buoy catches you and floats you back up onto the nearest pil... |
| Shockwave Drum | Rare | 3 / 1.8s | Bang the drum: a shockwave rolls out along the ground up to 18 studs, even onto the next pillar. Everyone standing on the groun... |
| Smoke Bomb | Common | 2 / 1.5s | Slam it down: a thick smoke cloud hides you for 6 seconds (nobody outside can see in) and you get a quick burst of speed to sli... |
| Snow Plow | Rare | 2 / 1.5s | Charge forward behind a big plow for 3 seconds: everyone in front of you gets shoved along ahead of you, then HEAVED at the end... |
| Spud Bomb | Rare | 1 / 1.2s | Throw a ticking SPUD BOMB at someone: in 4 seconds it explodes and blasts whoever is holding it! They can pass it on by touchin... |
| Sticky Bomb | Rare | 2 / 1.4s | Lob it at someone: it STICKS to them (or the floor), beeps, and blows up 2 seconds later, blasting them and everyone near them ... |
| Thunder Cloud | Epic | 1 / 1.0s | Aim at a spot: a storm cloud forms just short of it and rolls straight onto it, then lightning STRIKES exactly there and blasts... |
| Tide Wave | Rare | 2 / 2.5s | Raise it and SLAM: a ring of sea water washes everyone around you (14 studs, every side) straight back away from you. 2 slams. |
| Tornado Jar | Epic | 1 / 1.0s | Uncork it: a tornado spins out the way you aim and drifts across the pillars for 3.6 s. Anyone it touches gets sucked up, spun ... |
| Trip Wire | Common | 2 / 1.2s | String a wire along the floor to where you aim. Anyone who RUNS across it trips and goes flying forward the way they were runni... |
| Whoopee Cushion | Common | 2 / 1.0s | Hide a whoopee cushion on the ground where you aim. The first enemy who steps on it gets launched high into the air with a very... |
| Wind-Up Chomper | Rare | 2 / 1.5s | Wind it up and set it down: the clattering teeth march straight the way you aim and CHOMP the first person in their path off th... |
| Wrecking Ball | Epic | 1 / 1.0s | Point it down a lane: a shadow marks the path, then a giant wrecking ball swings down and smashes through everyone in it, sendi... |

### Movement extras (27)
| Item | Rarity | Uses/CD | What it does |
|---|---|---|---|
| Balloon Bundle | Rare | 1 / 0.5s | Click: the balloons lift you UP, then you drift down slowly for 6 s and can steer anywhere, even back to a pillar after a hit. ... |
| Blink Crystal | Rare | 2 / 1.0s | Aim at the ground and click: you BLINK there in a flash of violet, up to 48 studs away, even across the gap to the next pillar.... |
| Bounce Helmet | Rare | 1 / 1.0s | Put it on for 10 seconds: land on someone's head and you BOING sky-high, while they get squashed and shoved aside. Chain it fro... |
| Climbing Claws | Rare | 1 / 0.5s | Put them on: for 20 s, hit a pillar's side in the air and you GRAB it, climb up and vault onto the top. Knocked off? Steer back... |
| Cloud Walkers | Rare | 1 / 1.0s | Lace them up and WALK ON AIR for 3.5 seconds at the height you're standing: clouds puff under every step, so you can stroll rig... |
| Cloud in a Bottle | Rare | 2 / 0.8s | Uncork it: a fluffy cloud puffs out where you aim, a stepping stone over the water. Falling? Look down and pop one right under ... |
| Dash Boots | Rare | 4 / 0.7s | Click: ZIP! A quick 18 stud dash where you're looking, on the ground or in mid-air. Stretch a jump across a gap or dash back af... |
| Frog Charm | Common | 1 / 0.5s | Click: ribbit! For 14 s you can jump again in mid-air (up to 4 extra jumps). Hop further, dodge, or jump back after a hit. 1 use. |
| Hover Board | Epic | 1 / 1.0s | Hop on: for 6 s you surf a hover board. It holds you up at your height (sinking slowly over the gap), goes where you steer, fas... |
| Jetpack | Epic | 3 / 1.1s | Aim and click: the jetpack fires for 1 s and rockets you where you're aiming (always a little upward). One burst crosses a gap;... |
| Moon Milk | Rare | 1 / 0.5s | Drink it: LOW GRAVITY for 9 s! You jump way higher and float down slowly: hop up onto higher pillars, dodge everything, and dri... |
| Pillar Cannon | Epic | 2 / 1.5s | Aim at a pillar and click: BOOM! You're fired in a big arc and land right where you aimed, up to 70 studs away. No ground there... |
| Pillar Pop | Rare | 2 / 1.5s | Pop a stubby stone pillar up out of the water where you aim (or right under you while falling). Stand on it, hop from it, save ... |
| Plank Bridge | Common | 1 / 1.0s | Face the next pillar and click: a wooden bridge slams down from the edge across the gap (up to 48 studs). It holds for 7 s, cre... |
| Pogo Stick | Common | 1 / 0.5s | Click: hop on! For 8 s you bounce on your own, higher with every bounce, and you steer where you go. Bounce over everyone's hea... |
| Pole Vault | Rare | 2 / 1.0s | RUN, then plant the pole: you vault up and forward the way you aim. The faster you're running, the farther you fly (standing st... |
| Recall Bell | Rare | 2 / 0.6s | Ring it while standing on a pillar to mark your spot (lasts 15 s). Ring it again, even while falling, and you warp back to the ... |
| Rewind Hourglass | Rare | 2 / 0.8s | Turn it: after a short whirr you are pulled back to where you were standing about 3 seconds ago. Knocked off your pillar? Rewin... |
| Rope Ladder | Common | 1 / 1.0s | Face the edge and click: a rope ladder unrolls down your pillar's side (36 studs). For 15 s anyone who falls off can steer into... |
| Sky Stairs | Rare | 1 / 1.0s | Face where you want to go and click: a glowing staircase builds up into the sky in front of you. Run up it to a higher pillar, ... |
| Spring Boots | Common | 3 / 0.9s | Click: BOING! A giant springy jump, way up high and forward where you're looking. Great for dodging slams and getting above eve... |
| Stomp Boots | Common | 3 / 1.2s | Click: a little hop, then you SLAM straight down. Where you land, a shockwave knocks everyone within 7 studs away. Jump first a... |
| Swing Hook | Rare | 2 / 1.2s | Face the next pillar and click: a hook bites the sky over the gap and you SWING across on its rope, then let go onto the far pi... |
| Trampoline | Common | 1 / 1.0s | Set up a trampoline where you aim (on a pillar, up to 20 studs). For 12 s anyone who lands on it BOUNCES, higher every bounce i... |
| Updraft Vent | Rare | 1 / 1.0s | Place a wind vent where you aim (on a pillar, or floating over the gap, up to 22 studs). For 9 s a column of wind lifts ANYONE ... |
| Warp Pads | Epic | 1 / 1.0s | Click: a warp pad drops at your feet and its twin lands where you aim (up to 60 studs, only on solid ground). For 12 s anyone w... |
| Zipline Gun | Epic | 1 / 1.0s | Aim at another pillar and fire: a zipline shoots across (up to 80 studs, level or downhill) and you ZIP along it. For 10 s anyo... |

## What is NOT done
- Existing items' gameplay function and VFX are NOT revamped. The overnight work shipped icons, crosshair/use feedback, 3 new items, and aim previews. Reworking 76 existing items' mechanics/effects is the open body of work.
- No Studio multiplayer testing (no runtime access): R6 blessing morphs, Closing Pillars on/off, water/collapse/round-end cleanup, phone layout, clips - all outstanding per brief section 6.
- Per-item impact audit ("does it actually do anything") requires that playtest; code reading can't answer it.

## Direction (from the brief, settled unless the owner says otherwise)
1. Range feedback reticles are AUTHORIZED by the Nov 4 brief (in-range coloring, ground previews, ghost placement, hit markers); the Nov 2 no-color-on-people preference is superseded for this scope. Aim assist stays OFF.
2. The ~12-16 item list is the brief's suggested flagship mix, not a cut order. Working recommendation: keep all 79, rework in place in playtested batches; propose a cut list only if the owner asks for one.
3. Runtime testing: no route from Instinct's side. If a route appears (owner or anyone with Studio), section 6 of the brief is the test plan.
