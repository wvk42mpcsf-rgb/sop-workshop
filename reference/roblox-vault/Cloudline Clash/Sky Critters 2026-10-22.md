---
tags: [roblox, cloudline-clash, critters, 3d]
---
# Cloudline Clash: Sky Critters (2026-10-22)

Roblox Dev shift, Oct 22, 2026, ~10:25–10:40 PM local. Repo `/workspace/roblox/cloudline-clash`, branch
`vfx-critters-coplay` (own worktree), merged to master as `885bfa3` after `./check.sh` ALL GREEN (390 Lune tests).
Theme/Hud/Screens/Lobby files untouched. Nothing published, uploaded or paid for.
Back to [[Roblox/Cloudline Clash]] · [[Agents/Roblox Dev]] · [[Conversations/Roblox Dev/2026-10-22]].

## Why
Owner's TikTok reference ("do this aswell"): a creature-building video. Built **original** creatures that fit
Cloudline's sky-island world. They are not copies of the video's creatures.

## What (commit `ebfc37c`; codex + previews `7855068`)
- **Spec format** (`Logic/Critters/Spec`): a critter is a table of parts (shape, size, colour, glow, role) hung off
  earlier parts by joints. The validator checks the critter is 8–20 studs, has 6–24 parts and at most 6 glowing, that
  every joint has a parent, and that the name/blurb use kid-safe words.
- **Builder** (`Controllers/Critters`): builds each critter from Motor6Ds on the client. It adds nameplates and stops
  animating when the critter is far away.
- **Idle animation** (`Logic/Critters/Idle`, procedural, no animation assets): bob and hover, a slow sway, wing/fin
  flaps, tails rippling down the chain, and the head glancing at a nearby player (capped). Reduced motion scales every
  swing to 40%.
- **Critter Showcase**: a sky deck high above the hub with all 10 critters in two rows. Players use the left-dock
  *Sky Critters* button to go and *Back to Kitehaven* to return to where they were.
  - The server owns the trip (`Services/ShowcaseService`, rules in `Logic/Critters/Visit`).
  - Visits are refused with a friendly toast during a bout, race, Gauntlet or the tutorial.
  - A player who falls off the deck is caught and put back on the pad.
- Four critters (Nimbus, Zephyr, Solenne, Drift) also fly slow loops around the islands.
- **Ambient only:** nobody can own, buy, hatch or roll for a critter, and everyone sees the same ones. There are no
  Robux and no random rewards.
- `lune run tools/critters.luau` regenerates the codex in `docs/critters/`. Preview renders:
  `~/bin/blender -b --factory-startup --python tools/render_critters.py`. The lineup render is mirrored left-to-right
  compared with the game.

![[sky_critters_lineup.jpg]]

## Codex (the 10 critters)
Generated from the live roster. Parts tables are in the repo (`docs/critters/<id>.md`).

### Nimbus, the Cloud Whale

> A gentle giant who swims slow laps through the cloud sea, humming low songs that make the islands sway.

![[critter_nimbus.jpg|256]]

| | |
|---|---|
| **Id** | `nimbus` |
| **Home** | The cloud sea under the hub |
| **Gait** | float: floats (a slow hover and drift) |
| **Size** | 16.7 × 9.8 × 19.4 studs (longest side 19.4) |
| **Parts** | 15 (1 glowing) |
| **Joints** | 14 Motor6Ds: body ×1, deco ×9, head ×1, tail ×2, wing ×2 |
| **Palette** | `#C8DCFA` `#F0F6FF` `#262E4E` `#FFACC4` `#FFD66E` `#B4CDF5` |
| **Showcase spot** | front row, x = -52 |
| **Roams the sky** | yes: a loop of radius 120 studs at 5 studs/s |
| **Validator** | passes (tests/Critters.spec.luau) |

**Idle animation** (procedural, `Logic/Critters/Idle.luau`)

- Body: bob 0.8 studs at 0.9 Hz, hover 3.0 studs; a slow pitch/roll sway.
- Wings/fins flap at 1.3 Hz (amplitude 0.3); tails and ribbons ripple down the chain.
- The head turns gently toward a nearby player (look-at, capped).
- Reduced motion: every swing is scaled to 40%. Off-screen (far away) critters stop animating.

### Zephyr, the Kite Dragon

> Rides the breeze on wings like festival kites, trailing ribbons. Loves racing anyone who wall-runs past.

![[critter_zephyr.jpg|256]]

| | |
|---|---|
| **Id** | `zephyr` |
| **Home** | Gale's island, riding the updrafts |
| **Gait** | fly: flies (wing beats, a higher hover) |
| **Size** | 15.5 × 7.0 × 19.8 studs (longest side 19.8) |
| **Parts** | 19 (3 glowing) |
| **Joints** | 18 Motor6Ds: body ×1, deco ×8, head ×1, leg ×2, neck ×1, ribbon ×1, tail ×3, wing ×2 |
| **Palette** | `#68CED6` `#F0ECC8` `#262E4E` `#FFD66E` `#FFC482` `#FF8CC4` |
| **Showcase spot** | front row, x = -26 |
| **Roams the sky** | yes: a loop of radius 95 studs at 14 studs/s |
| **Validator** | passes (tests/Critters.spec.luau) |

**Idle animation** (procedural, `Logic/Critters/Idle.luau`)

- Body: bob 1.1 studs at 1.4 Hz, hover 4.0 studs; a slow pitch/roll sway.
- Wings/fins flap at 4.2 Hz (amplitude 0.5); tails and ribbons ripple down the chain.
- The head turns gently toward a nearby player (look-at, capped).
- Reduced motion: every swing is scaled to 40%. Off-screen (far away) critters stop animating.

### Pip, the Thunder Pup

> Bounces from cloud to cloud with a tail shaped like a little lightning bolt. Its happy bark sounds like distant thunder.

![[critter_pip.jpg|256]]

| | |
|---|---|
| **Id** | `pip` |
| **Home** | The hub plaza, chasing jump pads |
| **Gait** | walk: walks (no hover; a gentle bob and leg sway) |
| **Size** | 4.2 × 8.8 × 12.9 studs (longest side 12.9) |
| **Parts** | 17 (2 glowing) |
| **Joints** | 16 Motor6Ds: body ×1, deco ×6, ear ×2, head ×1, leg ×4, tail ×3 |
| **Palette** | `#FFDE78` `#FFF6DC` `#262E4E` `#F0C45A` `#F0F6FF` `#FFD66E` |
| **Showcase spot** | front row, x = 0 |
| **Roams the sky** | no (showcase only) |
| **Validator** | passes (tests/Critters.spec.luau) |

**Idle animation** (procedural, `Logic/Critters/Idle.luau`)

- Body: bob 0.1 studs at 1.6 Hz, hover 0.0 studs; a slow pitch/roll sway.
- Wings/fins flap at 2.2 Hz (amplitude 0.2); tails and ribbons ripple down the chain.
- The head turns gently toward a nearby player (look-at, capped).
- Reduced motion: every swing is scaled to 40%. Off-screen (far away) critters stop animating.

### Gustling, the Puff Bird

> A round little bird who puffs up into a ball when the wind blows, then floats along like a dandelion seed.

![[critter_gustling.jpg|256]]

| | |
|---|---|
| **Id** | `gustling` |
| **Home** | Hedges and jump pads on every island |
| **Gait** | walk: walks (no hover; a gentle bob and leg sway) |
| **Size** | 5.5 × 9.6 × 7.9 studs (longest side 9.6) |
| **Parts** | 16 (1 glowing) |
| **Joints** | 15 Motor6Ds: body ×1, deco ×8, ear ×1, head ×1, leg ×2, tail ×1, wing ×2 |
| **Palette** | `#AAD6FF` `#F0F6FF` `#FFD66E` `#262E4E` `#FFACC4` `#BEF0FF` |
| **Showcase spot** | front row, x = 26 |
| **Roams the sky** | no (showcase only) |
| **Validator** | passes (tests/Critters.spec.luau) |

**Idle animation** (procedural, `Logic/Critters/Idle.luau`)

- Body: bob 0.1 studs at 1.6 Hz, hover 0.0 studs; a slow pitch/roll sway.
- Wings/fins flap at 2.2 Hz (amplitude 0.2); tails and ribbons ripple down the chain.
- The head turns gently toward a nearby player (look-at, capped).
- Reduced motion: every swing is scaled to 40%. Off-screen (far away) critters stop animating.

### Solenne, the Sunbeam Manta

> Glides through the golden hour soaking up sunlight, then glows softly all night so no one gets lost.

![[critter_solenne.jpg|256]]

| | |
|---|---|
| **Id** | `solenne` |
| **Home** | High above Ember's island at sunset |
| **Gait** | fly: flies (wing beats, a higher hover) |
| **Size** | 16.6 × 2.9 × 16.1 studs (longest side 16.6) |
| **Parts** | 14 (4 glowing) |
| **Joints** | 13 Motor6Ds: body ×1, deco ×6, fin ×2, head ×1, tail ×2, wing ×2 |
| **Palette** | `#FFC478` `#FFEED2` `#F0A05A` `#262E4E` `#FFECA0` `#FFD66E` |
| **Showcase spot** | front row, x = 52 |
| **Roams the sky** | yes: a loop of radius 140 studs at 10 studs/s |
| **Validator** | passes (tests/Critters.spec.luau) |

**Idle animation** (procedural, `Logic/Critters/Idle.luau`)

- Body: bob 1.1 studs at 1.4 Hz, hover 4.0 studs; a slow pitch/roll sway.
- Wings/fins flap at 4.2 Hz (amplitude 0.5); tails and ribbons ripple down the chain.
- The head turns gently toward a nearby player (look-at, capped).
- Reduced motion: every swing is scaled to 40%. Off-screen (far away) critters stop animating.

### Mossy, the Mistshell Tortoise

> Carries a little garden of cloud crystals on its shell. Very slow, very wise, and always happy to share its shade.

![[critter_mossy.jpg|256]]

| | |
|---|---|
| **Id** | `mossy` |
| **Home** | Bulwark's island, by the stone gate |
| **Gait** | walk: walks (no hover; a gentle bob and leg sway) |
| **Size** | 8.4 × 9.7 × 10.7 studs (longest side 10.7) |
| **Parts** | 17 (3 glowing) |
| **Joints** | 16 Motor6Ds: body ×1, deco ×10, head ×1, leg ×4, tail ×1 |
| **Palette** | `#A0CEA8` `#78AADE` `#8CBEEB` `#6496CD` `#AAF0FF` `#C8DCFF` |
| **Showcase spot** | back row, x = -52 |
| **Roams the sky** | no (showcase only) |
| **Validator** | passes (tests/Critters.spec.luau) |

**Idle animation** (procedural, `Logic/Critters/Idle.luau`)

- Body: bob 0.1 studs at 1.6 Hz, hover 0.0 studs; a slow pitch/roll sway.
- Wings/fins flap at 2.2 Hz (amplitude 0.2); tails and ribbons ripple down the chain.
- The head turns gently toward a nearby player (look-at, capped).
- Reduced motion: every swing is scaled to 40%. Off-screen (far away) critters stop animating.

### Glimmer, the Skyhorn Deer

> Its crystal antlers catch starlight and glow. Shy at first, but it will follow you around if you stand still.

![[critter_glimmer.jpg|256]]

| | |
|---|---|
| **Id** | `glimmer` |
| **Home** | The quiet edge of Tide's island |
| **Gait** | walk: walks (no hover; a gentle bob and leg sway) |
| **Size** | 3.1 × 11.7 × 8.9 studs (longest side 11.7) |
| **Parts** | 17 (4 glowing) |
| **Joints** | 16 Motor6Ds: body ×1, deco ×7, ear ×2, head ×1, leg ×4, neck ×1, tail ×1 |
| **Palette** | `#D6C8FF` `#F5ECFF` `#262E4E` `#96EBFF` `#F0F6FF` |
| **Showcase spot** | back row, x = -26 |
| **Roams the sky** | no (showcase only) |
| **Validator** | passes (tests/Critters.spec.luau) |

**Idle animation** (procedural, `Logic/Critters/Idle.luau`)

- Body: bob 0.1 studs at 1.6 Hz, hover 0.0 studs; a slow pitch/roll sway.
- Wings/fins flap at 2.2 Hz (amplitude 0.2); tails and ribbons ripple down the chain.
- The head turns gently toward a nearby player (look-at, capped).
- Reduced motion: every swing is scaled to 40%. Off-screen (far away) critters stop animating.

### Prism, the Sky Koi

> Swims through the air as if it were water. When sunlight hits its fins it scatters little rainbows on the ground.

![[critter_prism.jpg|256]]

| | |
|---|---|
| **Id** | `prism` |
| **Home** | Rhythm's island, circling the bandstand |
| **Gait** | swim: swims through the air (fins and tail ripple) |
| **Size** | 6.4 × 7.8 × 15.4 studs (longest side 15.4) |
| **Parts** | 14 (4 glowing) |
| **Joints** | 13 Motor6Ds: body ×1, deco ×4, fin ×3, head ×1, ribbon ×2, tail ×3 |
| **Palette** | `#FF9670` `#F0F6FF` `#262E4E` `#FFD66E` `#FFC8E6` `#AADCFF` |
| **Showcase spot** | back row, x = 0 |
| **Roams the sky** | no (showcase only) |
| **Validator** | passes (tests/Critters.spec.luau) |

**Idle animation** (procedural, `Logic/Critters/Idle.luau`)

- Body: bob 0.6 studs at 1.1 Hz, hover 3.0 studs; a slow pitch/roll sway.
- Wings/fins flap at 2.4 Hz (amplitude 0.3); tails and ribbons ripple down the chain.
- The head turns gently toward a nearby player (look-at, capped).
- Reduced motion: every swing is scaled to 40%. Off-screen (far away) critters stop animating.

### Comet, the Star Fox Kit

> Was born from a shooting star that landed softly. Its tail leaves a sparkly streak when it zooms past.

![[critter_comet.jpg|256]]

| | |
|---|---|
| **Id** | `comet` |
| **Home** | Orbit's island, star-gazing at night |
| **Gait** | walk: walks (no hover; a gentle bob and leg sway) |
| **Size** | 2.6 × 7.9 × 13.7 studs (longest side 13.7) |
| **Parts** | 17 (3 glowing) |
| **Joints** | 16 Motor6Ds: body ×1, deco ×6, ear ×2, head ×1, leg ×4, tail ×3 |
| **Palette** | `#FFAA5C` `#FFF6DC` `#262E4E` `#FFD66E` `#785046` `#FFEEB4` |
| **Showcase spot** | back row, x = 26 |
| **Roams the sky** | no (showcase only) |
| **Validator** | passes (tests/Critters.spec.luau) |

**Idle animation** (procedural, `Logic/Critters/Idle.luau`)

- Body: bob 0.1 studs at 1.6 Hz, hover 0.0 studs; a slow pitch/roll sway.
- Wings/fins flap at 2.2 Hz (amplitude 0.2); tails and ribbons ripple down the chain.
- The head turns gently toward a nearby player (look-at, capped).
- Reduced motion: every swing is scaled to 40%. Off-screen (far away) critters stop animating.

### Drift, the Cumulus Jelly

> A cloud that learned to float on purpose. Its glowing streamers twinkle like fairy lights after dark.

![[critter_drift.jpg|256]]

| | |
|---|---|
| **Id** | `drift` |
| **Home** | Drifting between the islands at night |
| **Gait** | float: floats (a slow hover and drift) |
| **Size** | 6.2 × 11.0 × 6.2 studs (longest side 11.0) |
| **Parts** | 19 (6 glowing) |
| **Joints** | 18 Motor6Ds: body ×1, deco ×12, ribbon ×6 |
| **Palette** | `#CEDEFF` `#E1EBFF` `#F0F6FF` `#262E4E` `#FFACC4` `#FFD66E` |
| **Showcase spot** | back row, x = 52 |
| **Roams the sky** | yes: a loop of radius 70 studs at 3 studs/s |
| **Validator** | passes (tests/Critters.spec.luau) |

**Idle animation** (procedural, `Logic/Critters/Idle.luau`)

- Body: bob 0.8 studs at 0.9 Hz, hover 3.0 studs; a slow pitch/roll sway.
- Wings/fins flap at 1.3 Hz (amplitude 0.3); tails and ribbons ripple down the chain.
- The head turns gently toward a nearby player (look-at, capped).
- Reduced motion: every swing is scaled to 40%. Off-screen (far away) critters stop animating.

## Safety & fairness
Every critter is friendly, with no gore and no scary or occult themes; the validator checks names and blurbs. They are
ambient scenery, not pets, drops or purchases.

## To check in Studio
- The showcase trip there and back, nameplates, idle motion, no clipping, the fall catch, and refusals during a
  bout/race/tutorial.
- Roamers don't hit islands, and FPS stays steady.
