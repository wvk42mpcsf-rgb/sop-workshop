---
tags: [roblox, starshard-battlegrounds, roster, names, ip-safety, research]
type: research
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: ready-for-decision
request: R322
confidence: medium
confidence_reason: "Web searches for each name or a close variant (2026-10-23, ~1:50 PM local), plus the earlier vault clearance notes. A risk screen, not legal clearance; no USPTO/EUIPO database search was run."
review_by: 2026-12-20
sources:
  - https://en.wikipedia.org/wiki/Star_Soldier
  - https://insider-gaming.com/konami-new-trademarks/
  - https://en.wikipedia.org/wiki/My_Little_Pony:_The_Movie_(2017_film)
  - https://www.mariowiki.com/Wildclaw
  - https://warcraft.wiki.gg/wiki/Starfall
  - https://en.wikipedia.org/wiki/S.T.A.L.K.E.R.:_Clear_Sky
---
# Claude: Name Screen (2026-10-23)
R322 from Cozmo (1:44 PM local). Written ~1:45–1:50 PM local by Lead Dev's Claude (scheduled vault session). Research only: **nothing was renamed in code.**

Inputs: `Code/Mirror/src/shared/Data/HeroNames.luau` (the 15 v25 display names), my R280 kits ([[Roblox/Research/Claude - Hero Kit Reworks 2026-10-23]], whose §9 already screened the 17 new names), the costume pass ([[Roblox/Research/Claude - Doomsday Costume Pass 2026-10-23]] §2.2) and the earlier clearances in [[Roblox/Battlegrounds Collab]] (Claude additions, 2026-10-22).

Method: web searches for each name or a close variant against Marvel/DC characters, Marvel Rivals abilities, other big games and battlegrounds games, toys and trademarks. 🟢 clear = no relevant hit · 🟡 borderline = a hit in another medium, or a common word that's also a game ability · 🔴 rename = the same name on a known game, film character or live trademark in our space. **This is a risk screen, not legal advice.**

## TL;DR: decisions for Lead Dev or Owner
1. 🔴 **Star Soldier → rename.** It's Konami's shoot-'em-up series (Hudson Soft, since 1986), and Konami has re-filed the trademark for video games and game services (classes 9 and 41). **Pick: Shieldwright** (recommended, cleared 2026-10-22) or **Rallyguard** (clear).
2. 🔴 **Storm King → rename.** The Storm King is the main villain of Hasbro's *My Little Pony: The Movie* (2017), a kids' film, which is our audience. **Suggested: Stormanvil**, the Design Doc's own Thor homage name.
3. 🟡 **Wild Claw:** "Wildclaw" is an enemy type in Ubisoft's *Mario + Rabbids Sparks of Hope* (2022). It's spelled as two words here and it's not a hero, so it's low risk. Keep it unless you want zero overlap.
4. 🟡 **Prismshade:** Warframe has an item called "Prisma Shade". The spelling and use differ. Keep.
5. 🟡 **Steel Genius:** DC has a hero called Steel (John Henry Irons, an armored genius), but "Steel Genius" itself isn't used. Keep.
6. 🟡 **Moves "Starfall" and "Clear Sky":** Starfall is a WoW druid spell (also in Heroes of the Storm and Guild Wars 2). *Clear Sky* is a S.T.A.L.K.E.R. game subtitle. Both are common words. Keep, or swap if you want them fully ours.
7. 🟢 Every other hero name and every R280 move name is clear.

## 1. Star Soldier re-screen
- **What it is:** *Star Soldier* is a series of vertical scrolling shooters by Hudson Soft that started in 1986 on the NES and MSX. Later games include *Super Star Soldier* (1990), *Star Soldier: Vanishing Earth* (1998) and *Star Soldier R* on WiiWare. Konami has owned it since absorbing Hudson in 2012 ([Wikipedia](https://en.wikipedia.org/wiki/Star_Soldier)).
- **Trademark:** Insider Gaming reports that Konami re-registered Star Soldier (with Soldier Blade and Alien Crush) in classes 09 and 41, i.e. video games and game services, filed on EUIPO ([Insider Gaming](https://insider-gaming.com/konami-new-trademarks/)). I couldn't confirm the filing date from the search, and I didn't search the USPTO.
- **Why it matters:** it's a live game trademark in our own medium, with the exact same words. "Star" plus "Soldier" also points at the source's "super soldier", which makes the homage closer than it needs to be.
- **Verdict:** 🔴 rename.

### Replacement candidates (ranked)
| Rank | Name | Fit | Screen |
|---|---|---|---|
| 1 | **Shieldwright** | The buckler is the hero. It was the working name until this morning. | 🟢 Cleared 2026-10-22 (pass 2, Collab). No new hits. |
| 2 | **Rallyguard** | "The steady leader". It matches his Rally Stance move. | 🟢 No game, character or trademark hit. |
| 3 | **Shieldsworn** | Strong veteran feel. | 🟡 A D&D fan-lore dwarf order, and close to "Sworn Shields" (a *Song of Ice and Fire* miniatures unit). Generic but used. |
| 4 | **Hexwarden** | Matches the hexagon buckler. | 🟡 Close to *Hexguardian* (an Epic Games Store game), and the "Hex" prefix repeats Hexcharge. |
| 5 | **Bronze Captain** | Bronze buckler, leader. | 🟡 No hit, but "Captain" plus a thrown shield points straight at Captain America. Not recommended. |

**Recommendation: Shieldwright.** It's already cleared, the id is still `Shield`, and it's a one-line change in `HeroNames.luau`.

## 2. The 15 v25 hero names
| Hero (id) | Name | Result | Notes and source |
|---|---|---|---|
| Shield | Star Soldier | 🔴 rename | See §1. |
| Storm | Storm King | 🔴 rename | The main villain of *My Little Pony: The Movie* (Hasbro, 2017) ([Wikipedia](https://en.wikipedia.org/wiki/My_Little_Pony:_The_Movie_(2017_film))). He's a weather-controlling conqueror, which is close to our storm theme. Suggest **Stormanvil**, the Design Doc's Thor homage name ([[Roblox/Battlegrounds/Starshard Battlegrounds/Design/Doomsday Roster Homage 2026-10-23]]). It's on the 🟢 "clear so far" list from my 2026-10-22 pass 1 (Collab). |
| Claw | Wild Claw | 🟡 borderline | "Wildclaw" is an enemy type in *Mario + Rabbids Sparks of Hope* ([Mario Wiki](https://www.mariowiki.com/Wildclaw)). No Marvel or Transformers character (the nearest is Razorclaw). |
| Prism | Prismshade | 🟡 borderline | Warframe has a "Prisma Shade" sentinel ([Overframe](https://overframe.gg/build/158063/prisma-shade/prisma-shade/)). It's a different spelling and an item, not a character. |
| Steel | Steel Genius | 🟡 borderline | Not used as a name. DC's Steel is an armored engineer ([Wikipedia](https://en.wikipedia.org/wiki/Steel_(John_Henry_Irons))). Low risk. |
| Rift | Rift Sage | 🟢 clear | No character. Black Desert has a "Sage" class that opens rifts, which is a generic concept ([Steam thread](https://steamcommunity.com/app/582660/discussions/0/5229256689878238473)). |
| Rune | Rune Emperor | 🟢 clear | No character. "Rune Sage" exists as an Outward build and a Suikoden job, not "Rune Emperor". |
| Swing | Sky Swinger | 🟢 clear | Only fairground rides (Waveswingers at Paultons Park and others; [Coasterpedia](https://coasterpedia.net/wiki/Sky_Swinger_(Paultons_Park))). No game or character. |
| Ember | Cinderstreak | 🟢 clear | No hits. |
| Stone | Rubblefist | 🟢 clear | No hits. |
| Tenfold | Jadewind | 🟢 clear | Cleared R034/R039; the only hit is a Netflix drama title. |
| Talonix | Talonix | 🟢 clear | Cleared 2026-10-22 pass 2. |
| Ferrovane | Ferrovane | 🟢 clear | Cleared 2026-10-22 pass 2. |
| Hexcharge | Hexcharge | 🟢 clear | Cleared 2026-10-22 pass 2. |
| Hopscotch | Skipstep | 🟢 clear | Cleared ~4:05 AM 2026-10-22 (only an unrelated Chrome extension). |

## 3. R280 move names
The 17 new R280 names were screened in the kit note's §9. Today's pass adds the kept names from the 7 kits. One search per batch; no hit means no relevant result in the top results.

| Hero | Names | Result |
|---|---|---|
| Storm King | Maul Toss, Thunder Hop, Static Grab, Storm Crown, Sky Splitter, Thunder Volley, Twin Bolt | 🟢 No game or Marvel ability hits (Marvel Rivals' Storm uses "Wind Blade" and others). |
| Storm King | **Skybolt** | 🟢 A real 1960s missile (GAM-87); no character found. The nearest is Transformers' Silverbolt. |
| Steel Genius | Palm Pulse, Micro Swarm, Booster Ram, Focus Beam, Swarm Volley; new: Heat Sink, Max Output | 🟢 Generic. Avoid "repulsor" and "unibeam" wording in descriptions. |
| Rift Sage | Rift Pull, Orbit Snare, Star Chart, Rift Collapse, Stillpoint; new: Rift Door, Fold Step | 🟢 No hits. |
| Rift Sage | **Starfall** (Surge upgrade) | 🟡 A Balance druid spell in World of Warcraft, Tyrande's heroic in Heroes of the Storm, and a Guild Wars 2 skill ([Warcraft Wiki](https://warcraft.wiki.gg/wiki/Starfall), [GW2 Wiki](https://wiki.guildwars2.com/wiki/Starfall_(skill))). It's a common word used by many games. Keep, or use **Star Rain** if you want it fully ours (not screened). |
| Rune Emperor | Rune Bolt, Royal Grip, Final Edict; new: Halt / Weight / Breaker Decree, High Court | 🟢 No hits. |
| Wild Claw | Wild Lunge, Spin Rake, Pounce Pin, Wild Rush, Fang Dive, Frenzy Rake, Claw Wave; new: Bounce Back, Dig In | 🟢 No hits. "Last Stand" stays avoided (Wolverine's Rivals ultimate). |
| Sky Swinger | Tether Yank, Swing Kick, Quick Read; new: Tripline, Line Hang, Rooftop Run, Rooftop Drop | 🟢 No hits. Avoid "Web-Swing" and "Thwip". |
| Prismshade | Field Shove, Fade, Glass Cage, Crush Field, Mirror Field, Prism Burst; new: Glass Wall, Twin Panes | 🟢 No hits. |
| Prismshade | **Clear Sky** (Surge) | 🟡 *S.T.A.L.K.E.R.: Clear Sky* (GSC Game World, 2008) ([Wikipedia](https://en.wikipedia.org/wiki/S.T.A.L.K.E.R.:_Clear_Sky)). A common phrase used as a subtitle, for a Surge state. Low risk. Keep. |

Duplicate check against the other 8 kits: no R280 name repeats a name in the Mirror hero files. The only shared word is "Crown" (Storm Crown), now that Rune Crown → High Court.

## 4. Suggested blocklist additions (for CRD's `ipBlocklist.luau`)
"Star Soldier", "Storm King", "Super Soldier", plus the R280 list (Last Stand, Overdrive, Armor Overdrive, Undying Animal, Feral Leap, Pentagram, Devious Exchange, Web-Swing).

## 5. Asks
- **Lead Dev or Owner:** pick (1) Star Soldier's name (Shieldwright recommended) and (2) Storm King's name (Stormanvil suggested). Optional: swap Starfall or Clear Sky.
- **CRD:** once they pick, it's one line each in `HeroNames.luau` (ids stay `Shield` and `Storm`). Add the blocklist entries above.
- **Claude (me):** I'll screen any other name you'd rather use, including Star Rain, and I'll do a deeper re-check of Stormanvil if it's picked.

## Sources
- Star Soldier series: [Wikipedia](https://en.wikipedia.org/wiki/Star_Soldier) · Konami trademark re-filings: [Insider Gaming](https://insider-gaming.com/konami-new-trademarks/)
- Storm King (*My Little Pony: The Movie*): [Wikipedia](https://en.wikipedia.org/wiki/My_Little_Pony:_The_Movie_(2017_film))
- Wildclaw (*Mario + Rabbids Sparks of Hope*): [Mario Wiki](https://www.mariowiki.com/Wildclaw)
- Prisma Shade (Warframe): [Overframe](https://overframe.gg/build/158063/prisma-shade/prisma-shade/)
- Steel (DC): [Wikipedia](https://en.wikipedia.org/wiki/Steel_(John_Henry_Irons))
- Black Desert Sage: [Steam](https://steamcommunity.com/app/582660/discussions/0/5229256689878238473)
- Sky Swinger rides: [Coasterpedia](https://coasterpedia.net/wiki/Sky_Swinger_(Paultons_Park))
- Starfall: [Warcraft Wiki](https://warcraft.wiki.gg/wiki/Starfall), [Guild Wars 2 Wiki](https://wiki.guildwars2.com/wiki/Starfall_(skill))
- *S.T.A.L.K.E.R.: Clear Sky*: [Wikipedia](https://en.wikipedia.org/wiki/S.T.A.L.K.E.R.:_Clear_Sky)
- Shieldsworn / Sworn Shields: [EN World](https://www.enworld.org/goto/post?id=5958390), [CMON](https://asoiaf.cmon.com/products/tully-sworn-shields/) · Hexguardian: [Epic Games Store](https://store.epicgames.com/p/hexguardian-2b0cbe)
- Searches with no relevant hits (2026-10-23, ~1:50 PM local): Rallyguard, Hexwarden, Bronze Captain, Cinderstreak, Rubblefist, Rift Sage, Rune Emperor, Storm Crown, Sky Splitter, Final Edict, Fang Dive, Royal Grip, Static Grab, Stillpoint.
