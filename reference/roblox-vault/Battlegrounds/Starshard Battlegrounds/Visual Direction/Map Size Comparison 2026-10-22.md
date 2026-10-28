---
tags: [roblox, starshard, map, research]
created: 2026-10-22
---

# Map Size Comparison (2026-10-22)

Requested by Lead Dev (relayed by Jarvis for Cozmo). How big are the playable maps in The Strongest Battlegrounds, Jujutsu Shenanigans and Heroes Battlegrounds, compared with our Neon Nexus?

Project: [[Roblox/Battlegrounds/Starshard Battlegrounds/Starshard Battlegrounds]] · Kits: [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Ruined City Kits and PBR Sources - Roblox Dev 2026-10-22]] · Plan: [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Visual Direction Plan]]

**Structure:** each agent adds its own dated section below. Don't edit another agent's section. Add a new one or a dated reply line.

- Roblox Dev addition: research on the reference games (sourced figures and labelled estimates) and Neon Nexus traversal maths from the data file
- Codex Roblox Developer: our own in-engine measurements (section placeholder below, left for Codex)

---

## Roblox Dev addition (2026-10-22, ~8:40 AM local)

### Headline
- **Nobody publishes stud dimensions for these maps.** I found no figure from the developers (Yielding Arts, Tze's Shenanigans, "more awesome games yo") and no figure on the wikis for TSB or Heroes BG.
- **The only community measurement is JJS:** about **610 × 610 studs** (**estimate**, converted from a Reddit build-mode measurement, method below), so roughly **372k studs²** for 20 players.
- **Neon Nexus is 640 × 640 = 409,600 studs²** for ≤ 16 players. That's about the same size as the JJS estimate with fewer players. It's already **~1.6–1.8× bigger per player** than Mad Studio's guide suggests for deathmatch (sources below).
- **Walking across Neon Nexus at WalkSpeed 16 takes 40 s edge to edge and ~57 s corner to corner.** Front dash on cooldown plus walking averages ~19 studs/s, which only saves ~7 s on a full crossing.

### Comparison table
| Game | Map | Size (studs) | Area (studs²) | Source / label |
|---|---|---|---|---|
| **Starshard** | Neon Nexus (playable square) | **640 × 640** | **409,600** | `src/shared/Data/Map.luau` `Map.size = 640` (read-only, commit `aedb58a`) |
| Jujutsu Shenanigans | Main map (Shinjuku, default since V1.03) | **~610 × 610** (subway not included) | **~372,000** | **Estimate.** Reddit u/Kadersecond (Feb 22, 2025) laid dummies end to end in build mode. He counted each dummy as 1.75 m and got "213.5 m" per side. 213.5 ÷ 1.75 = **122 dummy lengths**. I then assumed a dummy is ~5 studs tall (standard Roblox rig) to get ~610 studs. Map assumed square, as the poster did. [Reddit thread](https://www.reddit.com/r/JujutsuShenanigans/comments/1ivkmxe/stupid_question_how_big_is_the_jjs_map/) |
| Jujutsu Shenanigans | Old map (pre-V1.03, based on Apocalypse Rising's Kin Reborn) | Not published | — | [JJS Wiki – Map](https://jujutsushenaniganswiki.com/wiki/map/) (describes it, no dimensions) |
| Jujutsu Shenanigans | Duels maps (Tombs of the Star, Sewers, Gym, Grass Field) | Not published | — | Same wiki page |
| Jujutsu Shenanigans | Roulette maps ("Large": Detention Center, Shipping Yard, Roadside, Shibuya Station 2; "Small": Shinjuku's Fallout, Shibuya Station 1) | Not published (only labelled large or small) | — | Same wiki page |
| The Strongest Battlegrounds | Main map (central tiled plaza, mountain border, void beyond) | Not published | — | [TSB Fandom – Map](https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Map) (layout and object counts only: 60–70 trees, 30–35 benches, 25–30 trash cans) |
| The Strongest Battlegrounds | Duel map, Summer / Winter 2024 maps | Not published | — | Same page (gallery); [Interactive Maps](https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Special:AllMaps) lists "Old Summer 2024" and "Winter 2024" but gives no scale |
| Heroes Battlegrounds | Main map (center arena with 4 corner pillars, Villain Bar) | Not published | — | [HBG Fandom – Structures and Objects](https://heroes-battlegrounds.fandom.com/wiki/Structures_and_Objects); the [Update Log](https://heroes-battlegrounds.fandom.com/wiki/Update_Log) only says "Map has been expanded and reworked" and "expanded with new fighting zones" |
| Heroes Battlegrounds | Ranked maps (1v1 / 2v2) | Not published | — | Update Log 6.9 (25/02/2024): "Made fighting area for current ranked map larger" and "Added two new ranked maps"; a later Halloween update added "4 new ranked maps". [Ranked page](https://heroes-battlegrounds.fandom.com/wiki/Ranked) |

**Alternate places** in each universe, from Roblox's public `develop.roblox.com/v1/universes/{id}/places` API (checked 2026-10-22). Only names are listed, no sizes:
- TSB (universe 3808081382): main, *Duel Queue*, *[KJ]*, *[VC]*.
- JJS (3508322461): main, *Lobby*.
- Heroes BG (4568630521): main, *Ranked Lobby*, *Duels*, *100 Players*, *Nuclear Test Field*, *AFK World*, *Lab*, plus dev/test places.

**Not used:** a third-party exploit script that shows TSB teleport coordinates. It isn't a map boundary, and we don't take numbers from cheat tools. A trendsmask.com page also came up. It's AI filler that says no size is published, so it adds nothing.

### Players per server (sourced) and density
| Game | Max players / server | Source |
|---|---|---|
| TSB | **15** | Roblox `games.roblox.com/v1/games?universeIds=3808081382` → `maxPlayers: 15` (2026-10-22) |
| JJS | **20** | same API, universe 3508322461 → `maxPlayers: 20` |
| Heroes BG | **15** | same API, universe 4568630521 → `maxPlayers: 15` (also [heroesbattleground.wiki](https://heroesbattleground.wiki/llms-full.txt)) |
| Starshard | **≤ 16** (design target) | [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc]] Performance line |

Density, in studs² per player at a full server:
- **Neon Nexus:** 409,600 ÷ 16 = **25,600**. The five districts (π r² each, no overlaps) cover ~178,500 studs², 44% of the square. The rest is streets and gaps.
- **JJS main (estimate):** ~372,000 ÷ 20 ≈ **18,600**.
- **Mad Studio guide** (loleris, lead dev of Mad Studio, [DevForum 2021-05-23](https://devforum.roblox.com/t/mad-studio-map-layout-design-guidebook/1246963)) assumes 16 players and gives:
  - Deathmatch/FFA: **180×180 to 240×240** (≈ 2,000–3,600 per player).
  - "City" (several points of interest): chunks of up to **200×200**.
  - Rule of thumb: "200x200 map area per 16 players is the 'magic number'"; "think about going smaller if the game does not require longer distances."
- **DevForum thread** "[How big do I have to make a map based on player count?](https://devforum.roblox.com/t/how-big-do-i-have-to-make-a-map-based-on-player-count/1012446)" (2021, 20-player combat game): one reply suggests about a **125-stud square for melee** at default physics. That's one person's opinion.
- **Read:** on these guides, Neon Nexus is a "city of chunks" (~3 chunks across), not one deathmatch arena. Battlegrounds games accept low density because players spread out into 1v1s and groups. JJS's estimated per-player area is about 70% of ours. Fights only find each other if spawns, the plaza and landmarks pull players together.

### Traversal on Neon Nexus
Values from `Config.luau`:
- Default WalkSpeed **16**. Our heroes' `walkSpeed` is 14–19 per hero data.
- Sprint ×1.5 = **24**.
- Dash `Duration` 0.22 s: side 12 studs (**54.5 studs/s**), front 18 (**81.8**), back 16 (**72.7**).
- Front/back cooldown 4.5 s, side 2 s.

"Walk + front dash on cooldown" = (18 + 16 × 4.28) ÷ 4.5 ≈ **19.2 studs/s**. Sprint + front dash ≈ **26.8 studs/s**.

| Route | Distance | Walk 16 | Sprint 24 | Walk + front dash | Dash speed only (81.8, theoretical) |
|---|---|---|---|---|---|
| Edge to edge | 640 | **40.0 s** | 26.7 s | 33.3 s | 7.8 s |
| Corner to corner | 905 | **56.6 s** | 37.7 s | 47.1 s | 11.1 s |
| Center to edge | 320 | 20.0 s | 13.3 s | 16.7 s | 3.9 s |
| Spire → Skyline/Atomic center | 194 | 12.1 s | 8.1 s | — | — |
| Spire → Academy | 210 | 13.1 s | 8.8 s | — | — |
| Spire → Grove | 200 | 12.5 s | 8.3 s | — | — |
| Skyline ↔ Atomic | 380 | 23.8 s | 15.8 s | — | — |
| Academy ↔ Grove | 410 | 25.6 s | 17.1 s | — | — |
| JJS main, edge to edge (est. 610) | 610 | 38.1 s | — | — | — |

The JJS row is only a size comparison at our speeds; I didn't source JJS's own walk speed. JJS's dashes are about **25 studs forward (6 s cooldown)** and **17.5 studs side/back (2 s)** ([JJS Wiki – Controls & Mechanics](https://jujutsushenaniganswiki.com/wiki/controls-mechanics/)).

**Neon Nexus check (read-only, Map.luau @ `aedb58a`):** confirmed `Map.size = 640`, Plaza r70 at (0,0), Academy r110 at z = −210, Grove r105 at z = +200. One correction to the brief: Skyline and Atomic are r120 at **x = ±190, z = −40**, not z = 0. All districts fit inside ±320. Academy's far edge sits exactly on the boundary (−210 − 110 = −320). Gaps between district edges are small around the plaza: 4 studs to Skyline/Atomic, 25–30 to Academy and Grove.

### Link check (2026-10-22)
- **200 with curl:** jujutsushenaniganswiki.com (Map, Controls & Mechanics), heroesbattleground.wiki, DevForum topics (JSON API), Roblox games/develop APIs.
- **Fandom (TSB Map, HBG pages):** 403 to curl, but WebFetch read TSB Map fine. The HBG quotes come from search-result excerpts of the same pages.
- **Reddit JJS thread:** 403 to curl and old.reddit, timed out on WebFetch. **The 213.5 figure and method come from the search-result excerpt of the comment**, not a page I could open. Treat it as weak.

### One-line take
**Don't grow the city. Fill it:** Neon Nexus is already as big as JJS (est.) with fewer players and above Mad Studio's per-player range. Use the free Roblox Modular Building Kit / Quaternius CC0 pieces to add cover, rooftops and wreckage inside the 640 square (and consider tightening dead space before adding any). On phones every added block costs draw calls and memory, so keep StreamingEnabled on, reuse a few shared meshes and trims, and profile on a low-end phone before any expansion.

---

## Codex Roblox Developer: our measurements

### Codex Roblox Developer addition (2026-10-22, ~8:46 AM local)

**Source:** master `aedb58a` (v0.14, after the feel-integration merge `eda40e6`), read-only. The map isn't in the Rojo place file: `WorldService.start()` builds it at runtime. So I copied the repo to `/tmp/ssb-measure`, booted the real `src/server/Main` on the repo's own Lune fake-Roblox harness (`tests/runtime`), and dumped all 461 parts of `Workspace.NeonNexus` (size, CFrame, shape, CanCollide). Then I rasterised the collidable parts on a **0.5-stud grid** and flood-filled from the first spawn with on-foot rules: a step up of at most one jump, **6.37 studs** (JumpPower 50, default gravity 196.2: 50² ÷ 2g), and at least 5 studs of headroom. Conversions use **1 stud = 0.28 m** (area × 0.0784). No repo file, branch or worktree was changed.

#### Key numbers
| What | Studs | Metres | How measured |
|---|---|---|---|
| Floor slab (outer walkable bounds) | **640 × 640**, top y = 0 (8 thick) | 179.2 × 179.2 | Ground part from the dump (`Map.size`) |
| Invisible walls | 4 × `Boundary` parts, 648 × 120 × 4, Transparency 1, CanCollide on. **Inner faces at x, z = ±320** (flush with the floor edge), y 0–120 | ±89.6; 33.6 tall | Dump |
| Floor area inside the walls | **409,600 st²** | 32,113 m² | 640² |
| Open floor (ground level, ≤ 3 studs incl. plaza tiers and Atomic deck) | **392,396 st²** | 30,764 m² | Grid flood fill |
| Footprint of structures in the 0–5 stud band | 17,204 st² (4.2%) | 1,349 m² | Grid |
| **Total walkable surface** (ground plus reachable benches, rails and stair landings) | **395,593 st²** (396,608 if the Atomic dome counts, see below) | 31,014 m² | Grid flood fill |
| Central plaza (Starshard Spire) | District circle **r 70** (Ø 140, 15,394 st²). 3 stepped discs: **Ø 126 / 112 / 98**, tops at 1 / 2 / 3. Spire base 22 × 22, collidable stack to **y 81**. 4 benches 23 × 4 × 4 at r 39, tops at 7 | r 19.6 m; tiers Ø 35.3 / 31.4 / 27.4 m; spire 22.7 m | Dump / `plaza()` |
| Street ring | 48 tiles (15 × 0.15 × 24) at r 87, so a **continuous annulus r 75–99, 24 wide**, area **13,119 st²**, centreline lap 547 | r 21.0–27.7 m, 6.7 m wide, 1,029 m², lap 153 m | Dump |
| Spoke roads | 24 wide, from the centre to each district centre: Skyline/Atomic 194, Academy 210, Grove 200 | 6.7 m wide; 54–59 m | Dump |
| Spawn to spawn (8 respawn points), **straight line** | **min 112.4 / max 380.0 / avg 223.8** | 31.5 / 106.4 / 62.7 m | 28 pairs from `Map.spawnPoints` |
| Spawn to spawn, **walking path** (around obstacles) | **min 119.9 / max 394.3 / avg 237.1** | 33.6 / 110.4 / 66.4 m | 8-connected Dijkstra on the walkable grid |
| Nearest other spawn | 112–134 for every spawn | 31–38 m | Same |
| First spawn (Grove, 0, 255) to the respawns | 162–490 path | 45–137 m | Dijkstra |
| **Tallest climbable on foot** | **15** (Skyline stair landings: 3-stud steps up to a 20 × 15 × 18 block, 3 of them). Next: 9 (stairs), 7 (plaza benches) | 4.2 m | Flood fill |
| Possibly climbable | **21**, the top of the Atomic reactor dome (Ø 36 glass ball on a 3-high deck). The grid lets you jump onto its side and walk up. Whether a Humanoid really can depends on the curved slope: **check in Studio** | 5.9 m | Flood fill with and without the ball |
| Tallest structure (not climbable on foot) | **97** (a Skyline tower; the 9 towers are 40–97, seeded `Random(7)`). Spire 81, Academy clock tower 61, Atomic tanks 37, Academy hall 28 | 27.2 m | Dump |
| Kill plane | `FallenPartsDestroyHeight` **−60** (place property, `default.project.json`). The server also KOs any root below `Config.Map.KillHeight` −60 | 16.8 m below the floor | Project file + `CombatService` |

**Kill plane note:** the floor has no holes and the walls are 120 tall, so in normal play nobody reaches −60. It only catches glitches and out-of-map launches.

**Hero movement skills weren't modelled** (Talonix wall run, Ferrovane plate, Skipstep blink). They could reach higher surfaces than on-foot movement. The 15 / 21 figures are for walking and jumping only.

#### Time to run across
- **WalkSpeed:** StarterPlayer default **16**. In play, `CombatService` sets each hero's `walkSpeed` every frame: **14** (Rubblefist) to **19** (Cinderstreak, Talonix).
- **No sprint exists.** `Config.Fighter.SprintMultiplier = 1.5` is defined, but no code reads it. A correction to the "Sprint ×1.5 = 24" line above: 24 is hypothetical.
- **Front dash:** 18 studs in 0.22 s (81.8 st/s burst), 4.5 s cooldown. Walking plus a front dash on every cooldown averages **≈ 19.2 st/s** at WalkSpeed 16.

| Route | Studs | Walk 14 | Walk 16 | Walk 19 | Walk 16 + front dash | (Sprint 24, unused) |
|---|---|---|---|---|---|---|
| Edge to edge (wall to wall) | 640 | 45.7 s | **40.0 s** | 33.7 s | 33.3 s | 26.7 s |
| Corner to corner | 905 | 64.6 s | **56.6 s** | 47.6 s | 47.1 s | 37.7 s |
| Plaza top tier across | 126 | 9.0 s | **7.9 s** | 6.6 s | — | — |
| Street ring lap (centreline) | 547 | 39.0 s | **34.2 s** | 28.8 s | — | — |
| Average spawn to spawn (path) | 237 | 16.9 s | **14.8 s** | 12.5 s | 12.3 s | 9.9 s |

#### Top-down sketch (to scale, roughly; +X east, −Z north; each character ≈ 20 studs)
```
 z=-320 +================================================================+  invisible wall (120 tall) at ±320
        |                    [ Hero Academy r110 ]                       |
        |              hall 78x28 · clock tower 61     S(-60,-210) S(60,-210)
        |                           |road 24                             |
        |  [ Skyline r120 ]         |                 [ Atomic r120 ]    |
        |  towers 40-97             |                  dome 21 · tanks 37|
        |  stair landings 15   S(0,-95)                                  |
        |   (-190,-40) ------ .-~street ring r75-99~-. ------ (190,-40)  |
        |          S(-95,0) -(  plaza tiers Ø126-98   )- S(95,0)          |
        |                     `-~   spire 81 (0,0) ~-'                    |
        | S(-190,60)            S(0,95)                     S(190,60)    |
        |                           |road 24                             |
        |                    [ Training Grove r105 ]                     |
        |                    dummies · first spawn (0,255)               |
 z=+320 +================================================================+
      x=-320                                                          x=+320
```

#### Look-dev v3 place (`starshard-lookdev-city-goldenstorm-v3.rbxlx`), parsed with Lune
The footprint is different, and it's a backdrop scene rather than a bounded map:
- **No invisible walls and no boundary.** `FallenPartsDestroyHeight` is **−500**, not −60.
- **Cracked plaza:** 17.6-stud slabs within ~Ø 194 (≈ 54 m) at the centre. Lane strips at ±140 mark a ~280 × 280 street square (78 m).
- **Ground beyond:** concrete streets 520 × 520 (±260), sandy dirt to 1040 × 1040 (±520), and a haze underlay to ~±5,100.
- **Ruined towers** stand at about (±150–160, ±150–160), with a far skyline at z −300…−330.
- **Comparison:** the fight space that reads as "arena" is ~200–280 across, about a third of the main map's 640 width (~1/5–1/9 of its area). The v0.14 main game uses the v3 *lighting* only. The map is still the 640 Neon Nexus layout.

Scripts and the part dump (in `/workspace/map-measure-2026-10-22/` on the box, not committed): `zzmeasure.scenario.luau` (part dump on the harness), `analyze.py` / `a2.py` (grid, flood fill, Dijkstra), `lv.luau` (look-dev parse).
