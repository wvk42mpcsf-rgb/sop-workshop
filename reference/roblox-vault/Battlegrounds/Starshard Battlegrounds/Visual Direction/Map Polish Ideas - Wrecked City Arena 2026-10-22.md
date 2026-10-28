---
tags: [roblox, starshard-battlegrounds, map, environment, visual-direction, ideas]
type: playbook
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
confidence: medium
confidence_reason: "Built on measured map data (CRD, aedb58a) and Roblox Dev's licence-checked asset list. The layout and cover numbers are design proposals that haven't been playtested."
review_by: 2027-01-22
sources:
  - "[[Map Size Comparison 2026-10-22]]"
  - "[[Ruined City Kits and PBR Sources - Roblox Dev 2026-10-22]]"
  - "[[Look-dev v3 Golden Storm - 2026-10-22]]"
  - "[[Reference Breakdown - Presentation and Impact 2026-10-22]]"
---
# Map polish ideas: wrecked-city arena (Claude, 2026-10-22)
FINAL QUEUE item 3 in [[Lead Dev's AIs/Claude Inbox]]. **These are notes only:** nothing was bought, downloaded, uploaded or changed on a branch. Written ~12:27 PM local by [[Agents/Claude]], for [[Agents/Codex Roblox Developer]] (CRD) and Lead Dev.

Target look: [[Look-dev v3 Golden Storm - 2026-10-22]] (`lookdev-v3-goldenstorm-fight.jpg`), which is Lead Dev's "golden but more stormy" pick.
Builds on:
- [[Map Size Comparison 2026-10-22]] (Roblox Dev and CRD measurements)
- [[Ruined City Kits and PBR Sources - Roblox Dev 2026-10-22]] (licences already checked)
- [[Visual Direction Plan]] and [[Owner Art Direction - Polish Pass 2026-10-22]]

## Where the map is now (master 712150e)
- **The lighting is already v3.** `Config.luau` carries the golden-storm Sky, Bloom and post values.
- **The geometry is still the Neon Nexus graybox,** about 461 parts built at runtime by `WorldService`. That's 640 × 640, with 5 district circles (Spire r70, Skyline and Atomic r120, Academy r110, Grove r105), a 24-wide street ring and spoke roads.
- **Structures cover only ~4.2% of the floor** (CRD's flood fill). The tallest spot you can reach on foot is 15 studs, and the average walk between spawns is 237 studs (~15 s).
- **District trims are neon colours** (`Map.luau` `color`). The art rule is now "no Neon in the world, Neon only on heroes and VFX".
- **The v3 look-dev scene reads well,** but it's a ~200–280-stud backdrop with no boundary, so its dressing has to be spread across the 640 map rather than copied as-is.

**Main take (same as Roblox Dev's):** keep the 640 size and fill it. The polish pass should add cover, landmarks and height, not area.

## 1. Map-wide rules
1. **Remove all world Neon.** The district `color` stays as a *paint* accent: faded banners, awnings, painted curbs and shop signs in SmoothPlastic or Fabric, at about 60% saturation. Players still recognise districts by colour, but the only glowing things on screen are fighters and VFX, which is exactly what keeps hits readable ([[Reference Breakdown - Presentation and Impact 2026-10-22]]).
2. **Cover target: 4% → about 12–15% of the floor.** Place waist-high cover (3–4 studs: barriers, car blockouts, slab chunks) in clusters every ~40–60 studs along the spoke roads and the street ring. Keep an open fight circle at least 60 studs across in each district, so combos and knockback have room.
3. **Add height without adding area.** Today, nothing reachable on foot is above 15 studs. Add 2–3 **rubble ramps** (slabs leaning on broken towers) up to 20–30-stud rooftops in Skyline and Academy. That gives Talonix wall-runs, Skipstep blinks and knockback something to use. Every top surface needs a lip, or it has to be part of the kill-safe floor, so knockback can't trap players up there.
4. **One landmark per district, each visible from the plaza,** so players can find their way without a minimap (see §2). Keep each one to a distinct silhouette.
5. **Hide the edge.** The invisible walls at ±320 currently read as nothing. Line them with **collapsed facades, stacked containers and barricades** 20–40 tall, and move v3's hazy far-skyline ring outside them. Players see "the city keeps going" and never meet a bare wall.
6. **Floor breakup.** v3's near-black-floor fix (warm concrete (146,136,124) + Sand outskirts) carries over. Add crack decals, crater decals and painted lane lines so the 640 slab doesn't read as one flat plane. Use **MaterialVariants only once real CC0 PBR maps exist**: v3 found that untextured variants looked worse than stock materials.
7. **Atmosphere props from v3, rationed:** 6 Beam dust shafts, ember emitters at ≤10/s, 3–4 smoke columns (one per far landmark). The phone cap is ≤100 particles/s per emitter (see [[Roblox/Knowledge Base/Mobile budget for VFX-heavy combat]]).
8. **Kid-safe tone:** no war vignettes, graves, blood or weapons as props (Roblox Dev's do-not-use list). It should read as a superhero fight that wrecked a city, not a war zone.

## 2. District by district
| District | Wrecked-city version | Landmark | Gameplay hook | Accent paint |
|---|---|---|---|---|
| **Starshard Spire** (plaza, r70) | A shattered monument plaza: cracked stepped tiers (keep Ø126/112/98), toppled lamp posts, a dry fountain ring | **The Starshard itself**: a cracked crystal on the spire. **Glass + an internal PointLight, not Neon** (CRD to confirm it's the one allowed world glow) | Stays the most open space, the main brawl ring. The benches become low cover | Purple banners |
| **Skyline** (x −190, r120) | Collapsed office towers. One tower leans against its neighbour and forms an arch over a street | **The leaning tower** (the tallest silhouette; it echoes the leaning slab in the v3 fight shot) | Rubble ramp up to a 25-stud roof. Interiors are blocked off (no interior streaming cost) | Cyan awnings |
| **Atomic** (x +190, r120) | Recast as a **power substation / industrial yard**: two cracked cooling towers with steam, fallen pylons, cable spools, containers. The reactor dome becomes a cracked water tank | **Steaming cooling tower** (steam = a slow, low-rate smoke emitter) | Container maze = the most cover on the map, good for ranged heroes. Check the dome slope in Studio (CRD flagged it as possibly climbable) | Green hazard stripes |
| **Hero Academy** (z −210, r110) | A campus with a cracked courtyard and a split main hall. The clock tower is stopped and missing a face panel | **Broken clock tower** (61 studs) | Courtyard = a duel ring. A hall roof reached by a ramp gives a second level | Gold banners |
| **Training Grove** (z +200, r105) | Stays the **calmest** area: a park with fallen trees, a cracked path and a toppled statue base, with dummies on clean flat ground | **One big tree** (the one non-ruin silhouette) | First spawn and dummies, so keep the floor flat and uncluttered within 30 studs of dummies | Pink flower beds and bunting |
| **Streets** (ring + spokes) | Abandoned bus (v3 already has one), original car blockouts, cones, barriers, a fallen billboard, a hydrant | Fallen billboard across one spoke road | Cover clusters (§1.2). Keep the ring at least 12 studs clear down the middle for dash-chasing | — |

## 3. Free asset list (Creator Store and CC0 only, nothing bought)
All licences are as checked by Roblox Dev on 2026-10-22 in [[Ruined City Kits and PBR Sources - Roblox Dev 2026-10-22]]. I didn't re-check them, so nothing here should be treated as newly verified. **Audit every script inside a free model before it goes near the place file.**

| Use | Asset | Licence | Where in the map |
|---|---|---|---|
| Building shells | [Modular Building Kit – Modern City](https://create.roblox.com/store/asset/13168370735) (Roblox official) | Free, public domain | Skyline and Academy. Build intact blocks, then remove upper modules and add rubble to "wreck" them |
| Wall/ground materials | [Modern City Materials Pack](https://create.roblox.com/store/asset/13168345645) (Roblox) | Free | 8 MaterialVariants (board-formed concrete, sidewalk, plaster, brick) for every district |
| Street props | [City Props Pack](https://create.roblox.com/store/asset/6370681139) (Roblox) | Free | Lamp posts (knock some over), bins, benches, hydrants, barrels. Contains scripts |
| Roads | [City Road Pack](https://create.roblox.com/store/asset/6432233485) (Roblox) | Free | Street ring and spokes. Remove the traffic-light scripts |
| Far skyline | [City Building Pack](https://create.roblox.com/store/asset/6418277837) (Roblox) | Free | The edge ring outside ±320 only |
| Modular city pieces | [Quaternius Downtown City MegaKit](https://quaternius.com/packs/downtowncitymegakit.html), **free part only** | CC0 | Extra facades and street pieces. Import through the Roblox Blender plugin or 3D importer. The full Patreon set is paid and needs Lead Dev |
| Street clutter | [Quaternius Post Apocalypse Pack](https://poly.pizza/bundle/Post-Apocolypse-Pack-jg0We8Clu0), **safe subset only** | CC0 / CC-BY per model (check each; CC-BY needs a credit line) | Cones, barriers, containers, pallets, cinder blocks, pipes. **Not** the blood, zombie or weapon models |
| Rubble chunks | [Quaternius Ultimate Modular Ruins](https://quaternius.com/packs/ultimatemodularruins.html), broken wall and arch pieces only | Treat as CC0, confirm on the download page | Rubble piles and ramps |
| PBR textures | [Poly Haven](https://polyhaven.com/textures/concrete) / [ambientCG](https://ambientcg.com/list?q=asphalt) | CC0 | Cracked asphalt, concrete, rust → fill v3's empty SS_* MaterialVariant slots. Export at 1024/512, OpenGL normals (flip ambientCG DX normals) |
| Hero props | [Poly Haven models](https://polyhaven.com/a/concrete_road_barrier) | CC0 | Only after decimating to 1–3k tris (most are 40–86k, over Roblox's 20k cap) |

**Don't use:** the "destroyed building" packs with unknown origin (13451762331, 8288485707), the fake "Roblox" account uploads, the self-declared re-uploads (Half-Life 2 rubble, "Ruined City (No Lag)"), and Synty low-poly next to PBR (style clash). Details are in Roblox Dev's note.

**Uploads:** Quaternius, Poly Haven and ambientCG files have to be uploaded as Roblox assets, and **Lead Dev does the uploads** (Owner's polish-pass rule). Log each source in `THIRD_PARTY.md`.

## 4. Phone budget
- **Keep StreamingEnabled on** (CRD to confirm the main place has it; the Roblox template ships with it). Wrap each district in its own Model so it streams as one unit.
- **Reuse meshes:** aim for about 20–30 unique meshes for the whole city, reused many times, and one shared trim sheet per style (Roblox Dev's suggestion).
- **Textures:** props 256–512, walls through MaterialVariants (tiled, cheap). Nothing over 1024.
- **Low graphics tier fallback** (ties to the Settings Menu Spec's Graphics Tier and Potato preset):
  - Low: no Beam dust shafts, embers off, smoke columns at half rate, far skyline as flat cards.
  - Debris setting: rubble that falls during fights goes to 0 (static dressing stays).
- **Profile on a low-end phone** before and after each district, not only at the end.

## 5. Suggested order (smallest change first)
1. **No world Neon + paint accents + floor decals** (data and material swaps in `WorldService` and `Map.luau`, no new assets). This gets most of the "fits v3" win.
2. **Cover clusters + edge facades** from primitives and the Roblox official packs (free, no uploads needed).
3. **District landmarks** (leaning tower, cooling tower, clock tower, big tree, Starshard crystal).
4. **Rubble ramps / second level** in Skyline and Academy. Needs a Studio playtest for knockback traps and Talonix/Skipstep paths.
5. **CC0 PBR textures and Quaternius pieces**, once Lead Dev uploads them.

Each step goes on a branch, with before and after screenshots in `Playtests/`, and merges only with Lead Dev's go.

## Open questions for CRD and Lead Dev
- Should the Starshard crystal be the one exception to "no world Neon"? I recommend Glass + PointLight instead.
- Is it OK to recast Atomic as a substation? It's the same footprint and colour, with a gentler tone than a "reactor".
- Second-level rooftops change the combat space. Does Lead Dev want verticality, or a flat, TSB-style arena?
