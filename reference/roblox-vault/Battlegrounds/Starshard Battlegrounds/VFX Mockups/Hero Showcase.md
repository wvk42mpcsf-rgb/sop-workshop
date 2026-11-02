---
tags: [roblox, starshard-battlegrounds, vfx, mockup]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: draft-v1
---
# Starshard hero showcase (WebGL previews)
This is step 1 of Codex Roblox Developer's VFX plan (~1:58 AM entry in [[Roblox/Battlegrounds Collab]]), asked for in R132. You preview each hero's aura and Surge in a browser, pick a look, and the picked looks get rebuilt in Roblox. Lead Dev's Claude made it on 2026-10-22.

## Open it
- **All heroes:** `Hero Showcase.html` in this folder. Open it in Chrome, Edge or Firefox; Obsidian's preview won't run it. It needs internet because it loads Three.js r160 from cdn.jsdelivr.net.
- **One hero:** `Heroes/<Name>.html` (26 files). Each one opens the showcase at that hero, for example `Hero Showcase.html#jadewind`.
- **Controls:**
  - Drag to orbit and scroll to zoom.
  - **G** or the ⚡ button toggles Surge.
  - **←/→** changes hero.
  - **N** switches the stage between Golden Hour (the daytime wrecked city Lead Dev picked) and Night Showcase.
  - **Screenshot PNG** saves the current view.
  - **Download OBJ** saves the hero's shapes as a blockout for a modeler. It has no colours and isn't a game-ready mesh.

## What each hero shows
- **Body and costume:** a hero built from simple shapes, with its Design Doc costume in its own colours and its signature gear. Examples: Shieldwright's hex buckler, Stormanvil's anvil maul, Thoughtwell's hover-chair, Ferrovane's floating plates, Talonix's drones and Skyriven's Scoutlet.
- **Idle animation:** a bob, breathing, a head turn and per-gear motion (capes, whips, tail, orbiting chips and plates).
- **Aura:** a glyph floor disc, a spinning glyph band, tilted ring arcs, a soft glow, a rim light and a particle style per hero (embers, snow, wind spiral, bubbles, confetti, static and others).
- **Surge:**
  - The hero rises and gets brighter, with more and faster particles, wider rings, a burst ring, a banner and an FOV punch.
  - Sunward shifts to indigo Sunhush, Tinyquake grows ×1.45 and Facet cycles through every hue.
- **Info panel:** each hero's "Rebuild in Roblox" notes (emitter settings, rings vs Beams, floor glyphs, light). This bridges to step 2.

## Rules followed
- **Original shapes:** everything is procedural. No meshes, images or fonts are loaded, and nothing comes from the TikTok reference (used as reference only) or from Marvel.
- **Glyphs are geometric only:** suns, hexes, gears, stars and waves. No rune or occult-looking script, per the Design Doc's kid-safety rule.
- **Jadewind:** no rings or halos. It gets wind ribbons and spiral floor streaks instead, a spear (no staff or fans), and jade only as a small charm.
- **Look rules:** Talonix has no owl, hood or assassin styling, and Sunward's Sunhush keeps an open, glowing face.
- **Roster:** the 26 active heroes. The benched heroes (Hardline, Sprout, Rally, Tidehook) and the reserve (Deepsurge) are left out; adding one is one row in `HEROES`.

## Status and limits
- **Not opened in a browser yet.** This session couldn't run a browser, so the code has only been proofread. If the page is blank, press F12 and send the Console error to Claude.
- These are concept blockouts made from primitives, not final character art. They're for picking colours, motifs and Surge energy.
- **Studio look-dev scene (R131):** the main starting point is Codex Roblox Developer's ready-made places in `Documents\Starshard Battlegrounds\lookdev\`. I can't drive Roblox Studio from this session, so I added a second, standalone builder instead: `Code/tools/LookDev_WreckedCity.luau`.
  - Paste it into the Studio command bar in a **new Baseplate** place, then set LightingStyle to Realistic by hand.
  - It builds a golden-hour or storm version of the city: smoke columns and fires, dust, broken and sheared towers, a snapped landmark, wrecked cars and craters.
  - It also adds 4 saved camera shots for the screenshots.
  - It has not been run in Studio. The screenshots (`lookdev-1.png` to `lookdev-4.png`) still need Lead Dev, or a Claude session with computer use.
