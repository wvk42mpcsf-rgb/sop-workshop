---
tags: [roblox, starshard-battlegrounds, roster, costumes, design, ip-safety]
type: design
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: ready-for-CRD
request: R317, R318
confidence: medium
confidence_reason: "Hero looks read from the branch and Mirror hero data; trailer and promo facts from press coverage (SDCC 2026, Doombot promo art). The IP lines are a risk screen, not legal advice."
review_by: 2026-12-20
sources:
  - https://www.comicsbeat.com/sdcc-26-avengers-doomsday-costumes-are-on-display/
  - https://comicbookmovie.com/avengers/avengers-doomsday/avengers-doomsday-promo-art-reveals-hd-look-at-the-doombots-and-the-multiverses-mightiest-heroes-a230253?rc=nm
  - https://www.toy-people.com/en/?p=115155
  - https://tbreak.com/avengers-doomsday-sentinels-special-look/
  - https://www.comingsoon.net/?p=2166735
  - https://en.wikipedia.org/wiki/Star_Soldier
---
# Claude: Doomsday Costume Pass + Null Drones (2026-10-23)
R317 (costume pass) and R318 (Null Drone training dummies) from Cozmo, 1:27–1:28 PM local. Source prompt: [[Prompts/Roblox/Starshard Doomsday Costumes and Null Sentinels Prompt 2026-10-23]] (Owner, via Ai Prompt Ideas). Written ~1:30–1:40 PM local by Lead Dev's Claude. Design only: no Studio, no code edits, no uploads.

Inputs:
- The look data (`palette`, `gear`, header comments) of all 15 v25 heroes: the 7 files on `codex/roster-homage-r1` (`Code/Branches/roster-homage-r1/files/src/shared/Data/Heroes/`) and the 8 others in `Code/Mirror/src/shared/Data/Heroes/`
- My R280 kits: [[Roblox/Research/Claude - Hero Kit Reworks 2026-10-23]]. Every costume below is lined up with its hero's unique rule.
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Design/Doomsday Roster Homage 2026-10-23]] (cast and "avoid" columns), the Design Doc §5 and §7 (Sovereign Null and Shardwardens), and `DummyService.luau`
- My R276 materials pass: [[Roblox/Research/Claude - Graphics Plan + Roster Review 2026-10-23]] §1

## TL;DR
- **All 15 playable heroes have a costume spec** (§2): the source vibe, silhouette, one colour family plus our own accents, an original shard emblem, one signature VFX cue tied to the R280 rule, an avoid list, a part and triangle budget, and size next to a dummy. Then there are short specs for the 8 top Design Doc homages not yet built (§3).
- **Most current looks already pass the IP line.** The useful changes are additions that make the source read faster: **a cloud cloak for Storm King, a heat-colour suit for Steel Genius, a crest-free crown for Rune Emperor, and a shoulder cape and sharper shard crown for Star Soldier.**
- 🟡 **Two name flags:**
  - **"Star Soldier"** is the title of a long-running shoot-'em-up series (Hudson Soft, now Konami). It's a game title in our own medium, so CRD should re-screen it or go back to Shieldwright.
  - **"Null Drone"** is a generic enemy-unit label used in at least one indie game. That's low risk.
- 🟡 **Prompt conflict:** the prompt's "hooded, cloaked" Null robots clash with Design Doc §7 (Null has *no* hood or cloak) and sit closer to Doom's own look. **The Null Drones below have no hood and no cloak.**
- **Null Drones** (§4): three tiers on the existing Training Grove pads.
  - Null Drone: stands still.
  - Null Drone Striker: blocks, parries and swings back slowly.
  - Elite Null Drone: dodges, and has one shard blast with a ≥0.8 s telegraph.

  Faceted white crystal and violet like Sovereign Null, a smooth mirror visor and a shard core. **No green, no red eyes, no riveted mask, no purple giant-head.** They give no rewards and reassemble 3 s after a KO.

## 0. Rules every costume follows
These are from the prompt, the Team Build Prompt and the HeroLook all-parts rule.
- **Borrow only:** the power and role, the silhouette class (cape, wings, big arm, visor, long coat), and **one** colour family mixed with original accents.
- **Never copy:**
  - names
  - logos or emblems ("A", "X", "4", stars, the panther, the hourglass, the "S")
  - the exact costume colour-blocking
  - signature props in their exact shape (square hammer, round star shield, red slit visor, playing cards, horned helmet)
  - catchphrases
  - real actors' faces or likeness
- **Emblem:** every hero gets an **original shard emblem** built from 2–4 thin Neon wedges in Starshard's crystal motif. No letters, numbers or animals. The four motif families in data (`Sunburst`, `Prism`, `Ember`, `Stone`, plus Jadewind's `Cyclone`) set the emblem shape:

  | Motif | Emblem shape |
  |---|---|
  | Sunburst | 3 wedges fanned upward |
  | Prism | a diamond with one split |
  | Ember | 2 flame-cut wedges |
  | Stone | a cracked hexagon |
  | Cyclone | a spiral of 3 wedges |
- **Parts plus particles only**, with no uploads. Use the R276 built-in materials (`Fabric` for cloth, `Leather` for straps, `Metal` or `DiamondPlate` for plates, `Glass` for Prismshade's panes, `Slate` or `Rock` for Rubblefist). Use `Neon` only on thin light lines, at **≤10% of a hero's gear parts, with a floor of 2** (so a 12-part hero may still have 2).
- **Budget:** **≤16 gear parts per hero** (≤20 for Heavy heroes), **≤1,500 triangles** of gear. Blocks and wedges are cheap; spheres and cylinders cost the most, so use at most 4 per hero. Use one `Beam` or `Trail` for the signature cue, and **≤2 always-on emitters**, cut to 0 on Low.
- **Size:** the default R15 dummy is about **5.2 studs tall**. Gear may add at most +1.0 stud of height (crowns, collars) and +1.5 studs of width (pauldrons, wings). Heavy heroes may use `BodyScale` up to 1.08; Light heroes stay at 1.0.
- **Mobile read:** each hero needs **one shape you can name from 30 studs away on a phone**. That shape is listed first under each hero's silhouette.
- **Side-by-side check (from the prompt):** if a still of the costume could be mistaken for the official film costume, change it until it can't. The "closest call" line in each spec says where that risk sits.

## 1. Changes to current data, at a glance

| Hero | Keep | Add or change | Why |
|---|---|---|---|
| Star Soldier (Steve Rogers) | Olive jacket, buckler, grey beard | A short slate shoulder cape on one side and a 3-wedge gold chest emblem. Buckler material Metal. | It reads as "soldier" today, not "the leader". The cape and emblem give a heroic silhouette without star or stripes. |
| Storm King (Thor) | Slate plate, anvil maul, light crown | A **knee-length storm-cloud cloak** in charcoal Fabric with a ragged hem (3 wedges). The crown goes violet-white. | The cape is Thor's #1 silhouette cue. Ours is charcoal and ragged with no discs. |
| Steel Genius (Iron Man) | Gunmetal and white, teal lines, square vent | **Glow lerps teal → amber → white with Heat** (R280). Add knee and forearm plates. | Its rule shows on the suit, and the full-plate look reads as "armor genius". |
| Rift Sage (Doctor Strange) | Ivory robe, brass trim, star-compass orb | A **high split collar** (2 wedges). The orb gets a periwinkle ring Beam. | The collar is the silhouette cue. Ours is ivory and brass, not a red cloak. |
| Rune Emperor (Doctor Doom) | Violet plate, bronze, open crown, amber slit | **Broad square pauldrons** (+1.2 width), a floating rune tablet, and an amber floor glyph under his feet in idle. | Sets him apart from Sovereign Null (tall and spiked) and shows his Decree rule. No green, no hood, no mask. |
| Wild Claw (Wolverine) | Moss coat, fur collar, mint blades | Two **swept-back hair wedges** in umber. Gauntlet blades get Grit sparks. | Gives a "feral" read without the cowl ears. |
| Sky Swinger (Spider-Man) | Yellow and charcoal, goggles, spool | Spool sparks on the wrist launchers. **Remove** any diagonal panel lines that read as webbing. | Keeps it clear of Spidey. |
| Prismshade (Sue Storm) | Deep blue suit, aqua trim, cape, hex gem | Gauntlets become `Glass` (Glass Wall rule). **No white side panels.** | The FF uniform is blue with white or black panels; ours stays plain blue with aqua glass. |
| Cinderstreak (Human Torch) | Orange jumpsuit, charcoal, flame hair | None needed. | Already reads well; orange isn't the FF blue. |
| Rubblefist (The Thing) | Granite, denim overalls, moss | Swap Granite gear to the `Slate` or `Rock` material. | The overalls are the original twist; keep them. |
| Jadewind (Shang-Chi) | All of it (R034 final) | None. | Rings are banned, so it already passes. |
| Talonix (Shuri / Black Panther) | Graphite, silver, cyan | Cyan "claw-mark" light lines become **straight chevrons**. | Avoids the panther slash look and the purple kinetic glow. |
| Ferrovane (Magneto) | Steel blue, magnetic blue glow | A **short steel half-cape** (shoulder plates hang like a cape). | Cape plus hover reads "metal master". Not red, not purple, no domed helmet. |
| Hexcharge (Gambit) | Plum jacket, orange chips, bandolier | A **long coat** (knee-length plum Fabric wedges). Orange stays the charge colour. | The long coat is the silhouette. Not a brown trench coat, not pink energy, no cards. |
| Skipstep (Nightcrawler) | Star-blue hoodie, star confetti | None needed. | Not blue skin, no tail, no smoke puff. |

## 2. Per-costume specs (playable roster, 15)
Order: the prompt's build order where it overlaps (Storm King first), then the in-code heroes.

### 2.1 Storm King (Bruiser, Heavy). Rule: Lightning Rod
- **Source vibe:** a storm god with a weapon that always comes home (Thor).
- **Silhouette:** (1) a **ragged knee-length cloud cloak**, (2) a wide anvil maul, (3) broad pewter pauldrons and a short 3-point light crown.
- **Colours:** storm slate `64,74,98` and charcoal, with pewter trim. Accent: **violet-white lightning** `176,150,255`, our own rather than Thor's blue-white.
- **Emblem:** Sunburst, 3 violet wedges fanned on the chest plate.
- **Signature VFX:** when the maul is planted, a **vertical spark column** (a `Beam` 20 studs up) crackles above it; the R280 Lightning Rod tell. In Surge, a violet tether Beam runs hero ↔ maul.
- **Avoid:** a red cape, silver chest discs, a winged helmet, a square hammer head on a strap-wrapped handle, an axe-hammer (Stormbreaker) shape, blue-white lightning as the main colour, blond braid styling.
- **Closest call:** the cloak. Keep it charcoal with a ragged hem, never red, and keep it ≤ knee length.
- **Budget:** 18 parts (maul 3, pauldrons 1, crown 3, cloak 3, chest emblem 3, bracers 2, belt 1, boots 2), ~900 tris.
- **Neon:** today's data has 4 Neon parts (3 crown wedges and the maul edge), and the emblem would add 3. Bring it to **2 of 18 (≈10%)**: merge the crown into one Neon wedge, keep the maul edge, and make the emblem `Metal` in the glow colour.
- **Size:** 5.2 studs, BodyScale 1.06; +0.5 crown, +1.4 pauldron width.

### 2.2 Star Soldier (Bruiser, Medium, starter). Shield throw
- **Source vibe:** the steady veteran leader with a thrown shield (Steve Rogers, back with longer hair in the trailer).
- **Silhouette:** (1) a **hexagonal bronze buckler** on the forearm, (2) a short one-side slate shoulder cape, (3) the olive field jacket with a raised collar.
- **Colours:** olive `92,98,62` and slate. Accent: **warm gold** `255,212,92`. Bronze buckler with a gold rim.
- **Emblem:** Sunburst, 3 gold wedges on the buckler centre. Not a star, not concentric rings.
- **Signature VFX:** the thrown buckler leaves a **gold hexagon afterimage** (a `Trail`), and its wall ricochet pings a gold spark.
- **Avoid:** red/white/blue, any star, concentric rings on the shield, chest stripes, a scale-mail torso, the helmet with "A" wings, "Assemble"-style callouts.
- **Closest call:** the round thrown shield as a concept. The hexagon shape, bronze colour and wedge emblem keep it ours.
- 🟡 **Name:** "Star Soldier" is a Hudson Soft/Konami shoot-'em-up series (since 1986). It's a game title in our own medium, and "Star" plus "Soldier" also echoes the source's "super soldier". **Please re-screen it or go back to Shieldwright** (cleared since 2026-10-22).
- **Budget:** 14 parts, ~700 tris. Neon 1 (buckler rim) of 14.
- **Size:** 5.2 studs; +1.0 width from the buckler.

### 2.3 Steel Genius (Blaster, Medium). Rule: Heat
- **Source vibe:** the armored inventor with palm blasters (Iron Man; RDJ now plays Doom, so this is a nod, not cast).
- **Silhouette:** (1) **boxy shoulder pods**, (2) a full-plate look (add forearm and knee plates), (3) a twin-thruster back pack.
- **Colours:** gunmetal `70,78,92` with brushed white. **The glow follows Heat:** teal `64,232,214` → amber `255,176,64` → white-hot `255,248,236` (one `Color3` lerp across the existing Neon lines).
- **Emblem:** Prism, a split diamond on the **square** chest vent.
- **Signature VFX:** at 100 Heat the vent **steams** (a white `ParticleEmitter`, 0.5 s), and Heat Sink fires a ring of steam.
- **Avoid:** red and gold, a round chest light, a faceplate with a slit mouth and eye lines, an "arc reactor" circle, repulsor circles on the palms (use squares).
- **Closest call:** the full plate. Gunmetal and white with square shapes stays clear.
- **Budget:** 16 parts, ~800 tris. Neon 2 (visor band, vent).
- **Size:** 5.3 studs with pods; +1.2 width.

### 2.4 Rift Sage (Controller, Light). Rule: Rift Doors
- **Source vibe:** the scholar who folds space (Doctor Strange).
- **Silhouette:** (1) a **high split collar**, (2) a floating star-compass orb over one shoulder, (3) long ivory robe panels.
- **Colours:** ivory `226,222,208` and teal-slate. Accents: brass, and periwinkle starlight `160,170,255`.
- **Emblem:** Prism, a split diamond in brass on the robe sash.
- **Signature VFX:** the doors are tall ivory-and-brass compass ovals with a **periwinkle Beam linking the pair** (R280).
- **Avoid:** a red cloak or high red collar, an amulet or eye pendant, orange spark circles, hand-circle gestures, runes in a ring, blue tunic plus red cloak colour-blocking, goatee styling.
- **Closest call:** the high collar. Ivory and split, never red.
- **Budget:** 13 parts, ~750 tris (the orb is a sphere). Neon 1.
- **Size:** 5.2 studs; +0.6 collar height.

### 2.5 Rune Emperor (Controller, Heavy). Rule: Decrees
- **Source vibe:** the armored monarch-genius who rules every room he's in (the playable Doom nod; the raid boss Sovereign Null is the other one).
- **Silhouette:** (1) **broad square pauldrons** (+1.2 width), (2) an **open crown helm** with an amber visor slit, (3) a floating rune tablet at the hip.
- **Colours:** obsidian violet `52,40,72` and gunmetal. Accents: bronze, and amber rune light `255,176,64`.
- **Emblem:** Ember, 2 bronze wedges crossed on the chest plate.
- **Signature VFX:** in idle, an **amber square glyph** pulses on the floor under him (a `SurfaceGui` glyph, no upload), a preview of his Decree zones.
- **Difference from Sovereign Null** (required by R276 and R280): Null is **tall and spiked** in white crystal and violet. Rune Emperor is **broad and square** in dark violet and bronze, with an open crown. Never put them on screen in the same colours.
- **Avoid:** **any green**, a hood or cloak, a grey or silver face mask with eye and mouth slits, rivets, a Latverian-style crest, a tunic belt with a round buckle, the name "Doom".
- **Closest call:** "armored king with a visor". The open crown, amber slit and bronze keep it ours.
- **Budget:** 19 parts, ~1,000 tris. Neon 2 (visor slit, tablet edge).
- **Size:** 5.4 studs (BodyScale 1.04); +0.7 crown, +1.2 pauldrons.

### 2.6 Wild Claw (Striker, Medium). Rule: Grit
- **Source vibe:** the gruff fighter who gets back up angrier (Wolverine; not in the cast, Lead Dev's pick).
- **Silhouette:** (1) **gauntlets with two mint light blades each**, (2) a fur collar on a moss coat, (3) two swept-back umber hair wedges.
- **Colours:** moss-charcoal `58,62,52` and dark umber. Accents: bone-white gauntlets, mint `120,255,170`.
- **Emblem:** Ember, 2 flame-cut wedges on the gauntlet backs.
- **Signature VFX:** **mint sparks shed from the gauntlets as Grit rises** (emitter rate = Grit), plus a dust "shake-off" puff on stand-up. Never blood.
- **Avoid:** yellow and blue, a pointed cowl or "ear" fins, **three** metal claws, mutton-chop sideburns as hair shapes, a brown-and-tan suit, a cigar.
- **Closest call:** claws. Two blunt light blades on a tech gauntlet, never three steel ones from the knuckles.
- **Budget:** 14 parts, ~650 tris. Neon 4 blades = 4/14 … over the line. **Make each pair one Neon part** (2/14).
- **Size:** 5.0 studs (stocky); +0.4 collar width.

### 2.7 Sky Swinger (Trickster, Light). Interim rule: Tripline
- **Source vibe:** the agile rooftop kid on a line (Spider-Man; not in the cast, Lead Dev's pick).
- **Silhouette:** (1) **goggles**, (2) wrist tether launchers, (3) a back spool.
- **Colours:** sunflower yellow `246,196,46` and charcoal. Accents: white, lime light-lines `170,255,90`.
- **Emblem:** Prism, a split diamond in lime on the spool.
- **Signature VFX:** **single straight lime lines** with a spool spark at each anchor (R280).
- **Avoid:** red and blue, a full-face mask with big eye lenses, any spider shape, web patterns (radial or net lines), black-and-red, panel lines that cross like webbing.
- **Closest call:** the line-swinging fantasy itself. Lines are always single straight segments, never nets.
- **Budget:** 12 parts, ~550 tris. Neon 1.
- **Size:** 5.0 studs, slim.

### 2.8 Prismshade (Controller, Medium, starter). Rework: Glass Walls
- **Source vibe:** the calm force-field guardian (Sue Storm; her uniform was on the SDCC 2026 floor).
- **Silhouette:** (1) a **shimmering cape**, (2) **glass gauntlets**, (3) a circlet.
- **Colours:** deep blue `40,58,92`. Accents: pale aqua `117,232,255` and lilac aura.
- **Emblem:** Prism, a hexagon chest gem (already in data).
- **Signature VFX:** the panes are `Glass` at 0.4 transparency with an **aqua edge**. Her gauntlets match the panes, so players link her to the walls.
- **Avoid:** white or black side panels, a circled "4", a belt with a "4" buckle, a high-collared retro 1960s uniform, turning invisible from the feet up.
- **Closest call:** the blue suit (FF blue). Plain blue, aqua glass and a cape (Sue has none) keep it clear.
- **Budget:** 13 parts, ~600 tris. Neon 1 (gem).
- **Size:** 5.2 studs; +0.8 cape length.

### 2.9 Cinderstreak (Speedster, Light, starter)
- **Source vibe:** the cocky fire-flyer (Human Torch).
- **Silhouette:** (1) **flame-swept neon hair**, (2) racing stripes, (3) ember cuffs.
- **Colours:** sporty orange `236,104,34` and charcoal. Accents: pale gold, ember orange.
- **Emblem:** Ember, 2 flame wedges at the hip.
- **Signature VFX:** an ember `Trail` from the cuffs on dash.
- **Avoid:** the FF blue suit, a "4" anywhere, a full-body fire form at idle (Surge only), "Flame on"-style callouts.
- **Budget:** 12 parts. Neon 2 (hair, cuffs).

### 2.10 Rubblefist (Bruiser, Heavy, starter)
- **Source vibe:** the gentle rock strongman (The Thing).
- **Silhouette:** (1) **boulder shoulders and fists**, (2) denim overalls, (3) a big friendly underbite.
- **Colours:** granite `108,112,98` and moss. Accents: denim, jade-mint fissure glow.
- **Emblem:** Stone, a cracked hexagon on the overall bib.
- **Signature VFX:** mint fissure cracks pulse on each heavy hit.
- **Avoid:** orange rock, blue briefs or a "4" belt, a brow ridge copied from the film, "Clobberin'"-style callouts.
- **Material:** Granite gear to `Slate` or `Rock` (R276).
- **Budget:** 18 parts. Neon 2 (cracks).

### 2.11 Jadewind (Striker, Medium)
Unchanged (R034 final). It's a teal and white flowing coat with a wind spear and cyclone spirals. Never rings, halos or anything "ten", and never the Mortal Kombat Jade look.

### 2.12 Talonix (Striker, Light)
- **Source vibe:** the tech-genius striker (Shuri as the Panther).
- **Silhouette:** (1) a **visor band**, (2) a back drone dock, (3) sleek graphite plating.
- **Colours:** graphite `39,48,65` and silver. Accent: cyan `81,224,235`.
- **Emblem:** Prism, a split diamond on the dock.
- **Change:** light lines become **straight chevrons**, not slash or claw marks.
- **Avoid:** cat ears, claws, a full mask, purple kinetic glow, a tooth necklace, panther shapes.
- **Budget:** 13 parts. Neon 2.

### 2.13 Ferrovane (Controller, Heavy)
- **Source vibe:** the metal master who rides plates (Magneto).
- **Silhouette:** (1) a **floating plate**, (2) a short steel half-cape (shoulder plates hanging like a cape), (3) a hover idle.
- **Colours:** brushed steel `74,91,112`. Accent: magnetic blue `82,183,232`.
- **Emblem:** Stone, a cracked hexagon on the plate.
- **Avoid:** a red or purple domed helmet, a crested helm, a purple cape, red and purple anywhere together.
- **Budget:** 16 parts. Neon 2.

### 2.14 Hexcharge (Trickster, Medium)
- **Source vibe:** the cool charged-throw rogue (Gambit; his costume was on the SDCC 2026 floor).
- **Silhouette:** (1) a **knee-length plum coat**, (2) a chip bandolier, (3) a short staff.
- **Colours:** plum `78,55,92`. Accents: lilac trim, hot chip orange `255,121,75`.
- **Emblem:** Ember, 2 wedges on the coat back.
- **Signature VFX:** orange hex chips with a 3-chip fan flourish.
- **Avoid:** playing cards, pink or magenta energy, a brown trench coat, a black head cowl with a magenta mask, a bo staff of the same length.
- **Closest call:** the long coat. Plum, not brown, and the energy stays orange.
- **Budget:** 15 parts. Neon 1.

### 2.15 Skipstep (Trickster, Light)
- **Source vibe:** the cheerful teleporter (Nightcrawler).
- **Silhouette:** (1) a **star-blue hoodie**, (2) blue star confetti on each blink.
- **Avoid:** blue skin, a tail, three-finger hands, a brimstone smoke puff, a "BAMF"-style sound text, a red-and-black circus suit.
- **Budget:** 10 parts. Neon 1.

## 3. Not yet built: short specs for the top Design Doc homages
These are in the homage note's build order. Use the same rules as §0. They get full specs when CRD builds them, and names are already cleared in the Design Doc.

| Homage (source) | Silhouette | Colours (family + ours) | Emblem | Avoid |
|---|---|---|---|---|
| Aegiswing (Sam Wilson, Captain America) | **Folding wings** (4 wedges each side) and a kite-shaped shield | Navy plus **silver and copper**, no red | Sunburst on the shield | Red/white/blue, a star, a round shield, wing stripes |
| Hoaxlight (Loki) | A **tall collar and long coat**, decoy clones in gold-green sparkle | Deep teal plus antique gold | Prism | Curled horns, a gold horned helm, his dagger shapes |
| Stretchwise (Mr. Fantastic) | **Long elastic arms** (the stretch is the costume) | Slate plus white-silver, cyan lines | Prism | A blue suit, a "4", greying side-hair |
| Lensflare (Cyclops) | **Wraparound visor band** with *two* small lenses | Charcoal plus **teal beam** | Sunburst | A red single-slit visor, blue/yellow, an "X" |
| Nightwire (Yelena) | A **wire spool belt** and a short cropped jacket | Charcoal plus electric lime | Ember | A red hourglass, the film's black vest-over-catsuit |
| Frostgrip (Bucky) | **One big frost-crystal arm** | Gunmetal plus ice white | Stone on the shoulder | A silver arm with a red star, a tactical mask |
| Tinyquake (Ant-Man) | **Chunky gauntlet cuffs** and a round-top helmet *with no antennas* | Copper plus graphite | Prism | Red/black, a two-antenna helmet, insect motifs |
| Sunward (Sentry) | A **sunburst cape collar**, two palettes (gold, then Sunhush violet in Surge) | Gold plus cream | Sunburst | A yellow "S", a blue/gold suit |

## 4. Null Drones (R318): Training Grove dummies
**Name:** *Null Drone*, with tiers *Null Drone*, *Null Drone Striker* and *Elite Null Drone*. CRD's name check (R318) replaced "Null Sentinel", because the trailer's Sentinels are the X-Men's well-known robots.

**Story:** they're Sovereign Null's training robots, built from crystal he stole, that "escaped" into the Training Grove.

### 4a. Look (homage to Doom's robot army, legally its own thing)
- **The film's robot look we stay away from:** promo art shows the Doombots as **green-armoured robots with glowing red eyes** (promo only, may differ from the film). The trailer's Sentinels are tall purple/magenta robots with big heads.
- **Ours:**
  - **Faceted white crystal** plates over a dark violet frame (matching Sovereign Null, so players know whose army it is).
  - A **smooth, rounded mirror visor** with no eye slits. It reflects the sky (`Glass`, reflectance 0.4).
  - A **glowing shard core** in the chest (one Neon diamond).
- **Tier read**, so players tell tiers apart from 30 studs on a phone:

  | Tier | Body | Core colour | Shape cue |
  |---|---|---|---|
  | Null Drone | Plain white crystal | Pale lilac | Rounded shoulders |
  | Null Drone Striker | Adds violet forearm guards | Amber | One raised shoulder fin |
  | Elite Null Drone | Adds a violet crest fin and a short crystal tail-plate at the back | Bright magenta-white | Two shoulder fins, floats 0.3 studs (a hover idle) |

- **Avoid:** any green, red eyes, a grey riveted faceplate, a hood or cloak (they belong to Doom's own look, and Design Doc §7 rules them out for Null too), a Latverian-style crest, giant purple heads, "Doombot" or "Sentinel" in any name or text.
- **Budget:** ≤12 gear parts each, ≤800 tris, Neon 1 (the core). They use a plain R15 rig with BodyColors, the same pipeline as heroes.
- **Size:** Drone 5.2 studs, Striker 5.4, Elite 5.6.

### 4b. Behaviour (maps onto the existing `DummyService`)
`DummyService` already has 4 pads: Standing, Blocking, Parry and Moving. The dummies are real fighters, give no rewards and reappear after a KO. Re-skin, don't replace:

| Pad (today) | Becomes | Behaviour |
|---|---|---|
| Standing | **Null Drone** | Stands still and shows damage numbers. |
| Blocking | **Null Drone Striker (Guard)** | Always guards. Every ~3 s it swings back slowly (≥0.8 s telegraph, 4 damage) if you're in front of it. |
| Parry | **Null Drone Striker (Parry)** | The existing parry rhythm, plus the same slow counter-swing. |
| Moving | **Elite Null Drone** | Strafes and dodges. **One Shard Blast**: a lilac ground marker shows for **≥0.8 s**, then a 6-stud burst does 8 damage. Cooldown 8 s. |

- **Elite brain:** Playbook v2.4's alpha-beta AI is *allowed* for the Elite (server only, decides every 0.3–0.5 s with jitter, 2–4 rounds deep, a 2–4 ms cap, randomness on). Simple rules are enough for a training dummy, so **start with a fixed pattern**. Add the alpha-beta brain only if the Elite feels too easy. Drone and Striker always stay on simple rules, per the Playbook.
- **KO and respawn:** the body **shatters into harmless sparkles** (no debris left), and **3 s later the shards fly back together** on its pad (a 0.4 s reassemble: 8 small Neon wedges tween in toward the core). That's kid-safe: they're robots, with no pain or death animation.
- **Training area extras** (the prompt and Design Doc §8):
  - a **reset button** on each pad
  - a **DPS and combo readout** (the existing combo recorder)
  - toggles for block, counter and dummy HP
- **No farming:** damage on Null Drones **never** gives Shards, XP, mastery or quest progress. `DummyService` already gives no rewards, so keep a test that proves it, e.g. "Null Drone KO → Shards unchanged".
- **Tests:**
  - a unit test per tier pattern: telegraph ≥ 0.8 s and blast damage ≤ 8
  - the no-reward test
  - a respawn timer of 3 s ± 0.1
  - a smoke check: fight each tier once with 3 different heroes and confirm nothing in existing combat broke (prompt §4)
- **Not the same as Shardwardens:** the Design Doc's raid adds are **towering** sentries with spotlight eyes. Null Drones are hero-sized and live only in the Training Grove, so the two never get confused.

### 4c. Name screen
- 🟢 **Null Drone:** a generic word pair. The only use found was an enemy unit in one indie stealth game's forum thread, and no franchise or character uses it. No Marvel hit.
- 🟡 "Null" sounds like Marvel's **Knull** (a Venom villain). That was already accepted for Sovereign Null, and the spelling and look are unrelated. Don't add symbiote or black-goo looks.
- 🟢 Striker and Elite are generic tier words.

## 5. QA card for CRD (per costume, from the prompt §4 and Playbook v2.2)
- Review from 4+ angles plus one in motion, and do 2+ fix passes.
- Test on Low graphics (emitters 0, Neon still readable) and with Reduced Motion.
- Play Idle, Move, every skill and Surge on each costume, and check that gear doesn't clip during the stance and poses (the stance spec's K1–K3).
- Do the side-by-side check against the official film still. Change anything that could be mistaken for it.
- Count parts, triangles and Neon parts; the limits are in §0.
- **Test:** add a Lune test over `HeroLook` gear that fails if a hero has more than 16 (20 Heavy) gear parts, or more Neon parts than max(2, 10% of its gear). That's the same idea as Roblox Dev's palette rules.
- **Report:** before and after captures, the spec, part and tri counts, and any "closest call" that came near the line.

## 6. Asks
- **CRD:** build in this order:
  1. the Null Drone re-skin (it reuses `DummyService`)
  2. Storm King's cloak and Steel Genius's Heat glow (both tie to the R280 rules)
  3. Rune Emperor's pauldrons
  4. the rest of §1

  Please re-screen **"Star Soldier"** (🟡 §2.2).
- **Lead Dev or Owner:**
  1. Do you want the hero name "Star Soldier" kept, or should it go back to Shieldwright?
  2. Prismshade and Star Soldier are starters, so the first look a new player sees changes. Worth a quick look.
  3. Nothing here needs uploads, Robux or publishing.
- **Claude (me):** I'll re-screen any names CRD changes, and write full §2-style specs for the §3 heroes when they're built.

## Sources
- The Beat, SDCC 2026 Doomsday costumes on display (Sam's Cap, Gambit, Thor, Cyclops, Yelena, Sue Storm): https://www.comicsbeat.com/sdcc-26-avengers-doomsday-costumes-are-on-display/
- ComicBookMovie, promo art with an HD look at the Doombots (green armour, red eyes; promo only): https://comicbookmovie.com/avengers/avengers-doomsday/avengers-doomsday-promo-art-reveals-hd-look-at-the-doombots-and-the-multiverses-mightiest-heroes-a230253?rc=nm
- Toy People News, Doombot promo art: https://www.toy-people.com/en/?p=115155
- tbreak, the Sentinels special look (Doom raises Sentinels): https://tbreak.com/avengers-doomsday-sentinels-special-look/
- ComingSoon, the Sentinel redesign: https://www.comingsoon.net/?p=2166735
- Wikipedia, *Star Soldier* (Hudson Soft series, Konami since 2012): https://en.wikipedia.org/wiki/Star_Soldier
- "Null Drone" search (an indie-game forum use only): https://forums.kleientertainment.com/forums/topic/39927-hidden-daemon/
