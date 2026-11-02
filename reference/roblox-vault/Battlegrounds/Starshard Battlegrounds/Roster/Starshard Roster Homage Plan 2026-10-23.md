---
tags: [roblox, starshard-battlegrounds, roster, ip, design]
type: plan
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Codex Roblox Developer]]"
author: "[[Agents/Codex Roblox Developer]]"
status: implemented on branch (unmerged)
branch: codex/roster-homage-r1 @ 6b18d9c
---
# Starshard Roster Homage Plan (2026-10-23)

Lead Dev asked for characters that feel like the popular Avengers: Doomsday characters. Each hero should read as a homage to an **archetype** at a glance and stay clearly original. Lead Dev approved the working names Steel Genius, Star Soldier, Storm King, Mystic Master and Iron Tyrant at 8:27 AM ("thats very good"). A name is swapped only on cited, objective evidence, and the replacement keeps the vague TSB style.

> Archetype names below are for this internal note only. They never appear in game; the blocklist test enforces that.

Branch: `codex/roster-homage-r1`, head 6b18d9c, off master f579744. Not merged and not published. Build: `build/starshard-battlegrounds-v25-roster.rbxlx`, SHA-256 83a1bbba…903f. Details: [[Code/Branches/roster-homage-r1/BRANCH]].

## Roster table

| Archetype (internal) | Starshard name | Kit: 4 moves + Surge | Silhouette / look | Why it's legally distinct | Decision | Name check |
|---|---|---|---|---|---|---|
| Armored tech genius (Iron Man; *not* cast in Doomsday, Lead Dev's ask) | **Steel Genius** (Steel) | Palm Pulse, Thruster Hover, Micro Swarm, Booster Ram. Surge **Overclock**: Focus Beam, Plate Up, Swarm Volley, Skyfall Strike | Medium blaster. Gunmetal and brushed white with teal light lines, square chest vent, boxy shoulder pods, palm emitters, twin back thrusters | Never red-gold and never a round chest light. Generic sci-fi suit; no Marvel move terms (no "repulsor" or "unibeam") | NEW, keep | **PASS.** No Marvel character or title found. DC's "Steel" is a different name; no Roblox conflict |
| Shield-throwing super soldier (Captain America) | **Star Soldier** (Shield, was Shieldwright) | Unchanged: Ricochet Buckler, Shield Charge, Rally Stance, Dawn Slam. Surge Golden Hour: Sunrise Barrage, Unbroken, Buckler Storm, Daybreak Drop | Olive field jacket, slate trousers, round bronze buckler with a gold rim | Never red-white-blue and **never a star** on the chest or shield. Original kit names | REWORK (name + palette) | **PASS, flagged.** Shares its name with Konami/Hudson's shooter series [Star Soldier](https://en.wikipedia.org/wiki/Star_Soldier_(series)). Not Marvel, no Roblox conflict; a different medium and genre, so low risk |
| Thunder god with a returning hammer (Thor) | **Storm King** (Storm) | Maul Toss (returning), Skybolt, Thunder Hop, Static Grab. Surge **Storm Crown**: Thunder Volley, Crown Bolts, Storm Skin, Sky Splitter | Heavy bruiser. Slate, charcoal and pewter plate, violet-white glow, anvil-head maul of our own shape, pauldrons, short three-point light crown | No winged helm, no red cape, no runed square hammer head; none of the Norse names | NEW, keep | **PASS, flagged.** Name of the villain in [My Little Pony: The Movie](https://mlp.fandom.com/wiki/The_Storm_King) and a Fortnite Save the World boss. Not Marvel (the X-Men hero is just "Storm"); no Roblox conflict |
| Master of the mystic arts (Doctor Strange; reported, not on the official list) | **Rift Sage** (Rift), *swapped from Mystic Master* | Orbit Snare, Rift Pull, Star Lattice, Phase Shift. Surge **Star Chart**: Starfall, Stillpoint, Constellation Ward, Rift Collapse | Light controller. Ivory and teal-slate robe, brass trim, high collar, floating star-compass orb, hand light panel | **Kid-safe:** cosmic star and gravity energy, never spells, chants or dark magic. No cloak, no amulet, no orange spark circles | NEW, keep | **SWAP.** "Mystic Master(s)" is an existing Marvel title: a Marvel: Avengers Alliance badge that needs Dr. Strange ([source](https://gamelytic.com/marvel-xp-achievement-awards-guide-for-marvel-avengers-alliance/)) and the Marvel vs. Capcom: Infinite "Mystic Masters" costume pack featuring Strange ([Xbox Store](https://www.xbox.com/en-us/games/store/marvel-vs-capcom-infinite-mystic-masters-costume-pack/9pf8bjx70rkg)). It is also a close variant of his title "Master of the Mystic Arts". "Rift Sage": no Marvel or Roblox hits |
| Armored villain-king (Doctor Doom, RDJ; the film's villain) | **Rune Emperor** (Rune), *swapped from Iron Tyrant* | Rune Bolt, Force Aegis, Edict Wave, Royal Grip. Surge **Rune Crown**: Rune Storm, Emperor's Will, Glyph Beam, Final Edict | Heavy controller. Obsidian violet and gunmetal plate, bronze trim, open crown helm with an amber visor slit, pauldrons, rune tablet | **No green, no cloak or hood, no silver mask.** Powers are tech-rune force fields, not dark magic or worship | NEW, keep | **SWAP.** "Iron Tyrant" is an existing nickname for Doom ([Comics Review](https://www.comicsreview.co.uk/nowreadthis/category/fantastic-four/page/15/)) and a licensed merch title, "Avengers: Doomsday – The Iron Tyrant" ([Displate](https://displate.com/displate/10949857)). "Tyrant" alone is also a Marvel character ([marvel.com](https://www.marvel.com/characters/tyrant)). "Rune Emperor": no Marvel or Roblox hits |
| Gruff clawed fighter who shrugs off damage (Wolverine; trade-confirmed, not on the official list) | **Wild Claw** (Claw) | Wild Lunge, Spin Rake, Second Wind, Pounce Pin. Surge **Wild Rush**: Frenzy Rake, Tough Hide, Claw Wave, Fang Dive | Fast striker. Moss-charcoal coat, umber fur collar, bone-white gauntlets with two mint light blades each | Never yellow-blue, no pointed cowl, no three metal claws. **Kid-safe:** blunt light blades that throw sparks, never blood | NEW, keep | **PASS.** Only non-Marvel, non-Roblox uses (one fan OC). Avoided "Claw Brawler" (Roblox catalog item 35292159) and "Savage Claw" (a Marvel Rivals Wolverine ability) |
| Wall-crawling line-swinger (Spider-Man; unconfirmed for Doomsday, Lead Dev's ask) | **Sky Swinger** (Swing) | Tether Yank, Tether Snare, Swing Kick, Zip Up. Surge **Skyline**: Tether Barrage, Slingshot, Quick Read, Skyline Drop | Light trickster. Sunflower-yellow and charcoal suit, lime light lines, goggles, wrist tether launchers, back spool | No spider or web motif, never red-blue, no full-face mask; tethers instead of webs | NEW, keep | **PASS.** No Marvel or Roblox conflict |
| Human Torch | Cinderstreak (Ember) | unchanged | unchanged | already cleared 2026-10-22 | KEEP | cleared earlier |
| The Thing | Rubblefist (Stone) | unchanged | unchanged | already cleared | KEEP | cleared earlier |
| Invisible Woman | Prismshade (Prism) | unchanged | unchanged | already cleared | KEEP | cleared earlier |
| Shang-Chi | Jadewind (Tenfold) | unchanged | unchanged | already cleared (R034) | KEEP | cleared earlier |
| Black Panther / Shuri | Talonix | unchanged | unchanged | panther-neutral sleek tech | KEEP | cleared earlier |
| Magneto | Ferrovane | unchanged | unchanged | already cleared | KEEP | cleared earlier |
| Gambit | Hexcharge | unchanged | unchanged | already cleared | KEEP | cleared earlier |
| Nightcrawler | Skipstep (Hopscotch) | unchanged | unchanged | already cleared 2026-10-22 | KEEP | cleared earlier |

**Cut:** none. **Roster:** 15 heroes. The new heroes reuse existing Common M1 chains and the existing move types and statuses, all within the Validate and HeroData limits.

Names to avoid in future swaps: Monarch, Overlord, Sovereign, Tyrant, Conqueror, Feral, Berserker, Unibeam, Repulsor, Nano-anything, Spider-sense, Mirror Dimension, and "Rune" on its own.

**Design note for Lead Dev:** the new names are compound and TSB-style ("Storm King"), while the older ones are one invented word ("Rubblefist"). Mixing the two styles is his call.

## Cast sources (confirmed vs unconfirmed)
- **Official cast list (30 names, release Dec 18, 2026):** [marvel.com/movies/avengers-doomsday](https://www.marvel.com/movies/avengers-doomsday), [movies.disney.com/avengers-doomsday](https://movies.disney.com/avengers-doomsday), [Disney+ article](https://www.disneyplus.com/explore/articles/avengers-doomsday). Also see [[Research - Doomsday Cast and IP Safety]].
- **Peggy Carter:** confirmed in Marvel.com's D23 article.
- **Wolverine:** confirmed by the trades (D23 Aug 2026 footage; theplaylist.net, scifinow.co.uk). Not on the official list.
- **Doctor Strange:** reported only.
- **Spider-Man:** unconfirmed (bamsmackpow; 9to5marvel's tracker).
- **Iron Man:** not cast. RDJ plays Doom. Steel Genius exists because Lead Dev asked for it, not because of the film.

## IP-risk notes
- Using an archetype is fine. Exact costumes, names, logos, emblems, catchphrases and actor likenesses are not. Every new hero avoids its archetype's signature color layout (see the table).
- **Star Soldier:** never add a star to the chest or shield, and never red-white-blue. That combination plus the name would cross the line.
- **Storm King** and **Star Soldier** share names with non-Marvel properties (MLP, Konami). Low risk, but rename if Lead Dev ever plans merch or a trademark.
- **Sky Swinger:** keep it yellow and charcoal. Never add a web pattern, a spider emblem or a red-blue palette.
- **Rune Emperor:** never add green, a hood or cloak, or a silver faceplate.
- **Kid-safety (Christian Ethics guide):** no gore (sparks, not blood), no dark magic or occult themes. Rift and Rune use cosmic and tech-rune energy only.
- **Blocklist test** (tests/lib/ipBlocklist.luau): about 100 names, phrases and catchphrases matched as whole words. To extend it, add a lowercase entry.
- The older substring check "names are original" (tests/HeroData.spec) is still in place. It is stricter, matching substrings such as "iron", but only on hero names, move names and hints. It passes today.

## Studio checklist (v25-roster)
- Gear offsets and rotations on the 6 new rigs: maul, crown, shoulder pods, thrusters, orb, collar, visor, blades, goggles and spool. These are built from parts in code and have never been seen in Studio.
- Idle and run stances for all 6 new heroes. Make sure no limb clips.
- The picker with 15 heroes: grid wrap, scrolling, and phone at 320 px.
- Star Soldier's olive palette on its tile and card.
- The reused HeroTone sounds are placeholders and still need to be auditioned.
- Shop or locked tiers for the new heroes. All are tier 1–3 and none are starters.

## r2 overlap
- No file overlap with ui-overhaul r1 or r2 (they're based on 89b4089; this branch is based on f579744).
- The overlap is in behavior: r2's portrait tiles and HeroCard have to handle 15 heroes, and Star Soldier's palette change shows up on its tile. After whichever merges second, re-run check.sh and look at the picker.
