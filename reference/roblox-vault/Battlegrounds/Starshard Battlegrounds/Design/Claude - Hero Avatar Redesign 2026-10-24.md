---
tags: [roblox, starshard-battlegrounds, design, roster, avatars, ip-check]
type: spec
owner: "[[Agents/Claude]]"
created: 2026-10-24
request: "R416 (Owner, in CRD's chat 11:24 AM): make their avatars look as close to the original Avengers characters as possible without being copyrighted"
status: draft for Lead Dev / Owner; code drop ready for CRD (not merged, not built)
builds_on: ["[[Roblox/Battlegrounds/Starshard Battlegrounds/Design/Doomsday Roster Homage 2026-10-23]]", "[[Roblox/Research/Claude - Doomsday Costume Pass 2026-10-23]]"]
---
# Hero avatar redesign v2: all 15 heroes (R416)
By Claude on Dev-PC, ~12:30–1:30 PM local, 2026-10-24.

**Renders:** `Design/hero-avatar-redesign-2026-10-24/`, with front and back for every hero plus 3 sheets:
- `sheet_1_starters_jadewind.png`
- `sheet_2.png`
- `sheet_3.png`

**Code for CRD:** [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-hero-avatars/README|hero-avatars drop]] (`HeroLooksV2.luau`).

The renders come from a Blender builder that places gear **exactly the way `HeroLook.apply` does**: the same `Types.Gear` fields, anchor-local offsets in Roblox axes, and Roblox's Cylinder, Wedge and Ball shapes. So what you see is what CRD gets, apart from Studio's lighting.

## The rules I designed inside
These are from the code and its tests, so nothing here can fail them.
- **Parts only:** `HeroLook` welds Block, Ball, Cylinder and Wedge parts, with no meshes, decals or uploads. That's how all 15 are built, so **there's nothing to upload or approve**.
- **Five colours per hero:** body slots use `skin`, `primary` and `secondary`, and gear can only use `primary`, `secondary`, `trim` and `glow`. Each homage has to read through silhouette and those 5 colours.
- **Neon (R287 / ArenaLook specs):** only thin pieces (≤ 0.35 studs), and at most floor(10% × (body + gear)). I checked all 15 on R15 (15 parts) and R6 (6 parts): **every hero is ≤ 2 lit on R15 and ≤ 1–2 on R6**, all thin.
- **Names and tests:** no hero name, tagline or move changes, so the banned-word test and the Jadewind R034 test (spear, teal and white, no green-dominant colours) still hold. Jadewind's look is kept and only polished.
- **Kid-safe:** no blood or weapons-of-war look. Claw blades stay blunt light-blades, and Skipstep is blue and friendly, with no demon horns.
- **"Sentinel" name check:** none of this work adds a name. The raid minions stay **Null Drones** (R318). "Sentinel" is the name of Marvel's mutant-hunting robots, so it never goes in game text.

## Per hero
Risk is my judgment of how close the look sits to the source's protected look. It isn't legal advice.
- 🟢 **low:** archetype only.
- 🟡 **medium:** an instantly readable homage, with no logo, emblem or exact costume.
- 🟠 **higher:** the colour story is close to the source's signature. Lead Dev or Owner should say yes, or pick the safer option.

| Hero (id) | Homage | What makes it read | What we deliberately DON'T copy | Risk |
|---|---|---|---|---|
| **Shieldwright** (Shield) ⭐ | Steve Rogers / Captain America | Navy stealth-style suit, steel round shield with a navy field and a gold **sunburst** boss, open half-helmet with ear guards, harness straps, gloves | Star, "A", red-and-white rings or stripes, wings on the helmet, chest emblem | 🟡 |
| **Cinderstreak** (Ember) ⭐ | Human Torch | Permanently "flamed on": ember-orange body, yellow-hot skin, a 3-flame crest, molten chest cracks, flames on the shoulders, forearms and heels | Blue suit, "4" logo | 🟢 |
| **Rubblefist** (Stone) ⭐ | The Thing | Orange brick-rock hide, heavy brow, rock cap, hulking shoulders, boulder shoulders, giant fists, rock plates on the chest, arms and legs, ember cracks at the wrists, **dark slate** trunks | Blue trunks, "4" logo, the word "clobber" | 🟡 |
| **Prismshade** (Prism) ⭐ | Invisible Woman | Blue suit with pale panels, long blonde hair, lit force-field wrist rings, a translucent force bubble at the palm | "4" logo, the exact FF collar and suit lines | 🟢 |
| **Jadewind** (Tenfold) | Shang-Chi | Kept (R034 final): white coat, teal sash and trousers, mandarin collar, wrap line, **upright wind spear** with a lit tip | Rings, halos, "ten", the red-and-gold film jacket | 🟢 |
| **Talonix** | Black Panther (Shuri) | Matte-black suit, smooth helmet with a **violet** visor slit, silver collar, silver chevrons, violet kinetic lines, silver bracers | Cat ears, claws, a panther-face mask, the vibranium necklace's tooth shape | 🟡 |
| **Ferrovane** | Magneto | Wine-red long coat, purple trousers and mantle, gunmetal skull-helm with brow, back and cheek plates, a hover plate with a lit edge, a floating metal shard, violet magnetic glow | The crested domed red helmet, the purple cape, the "M" | 🟡 |
| **Hexcharge** | Gambit | Brown trench coat with popped collar, plum chest panel, tousled hair, a staff across the back with a lit tip, a pink charged chip in the hand | Playing cards, the magenta-and-black head cowl | 🟡 |
| **Skipstep** (Hopscotch) | Nightcrawler | Indigo-blue skin, dark acrobat suit, crimson collar, belt, cuffs and boots, a 3-segment tail with a lit diamond tip | The spade tail tip, three-fingered hands, pointed demon ears, yellow eyes, the classic red-black suit layout | 🟡 |
| **Stormanvil** (Storm) | Thor | Blond long hair and beard, storm-steel armour with gold chest bands, a **storm-navy cape**, vambraces, our own **cylinder-head maul** with two lit storm bands | Red cape, silver chest discs, winged helmet, the square hammer on a strapped handle, the axe shape | 🟡 |
| **Steel Genius** (Steel) | Iron Man | Full **deep-crimson** armour with gunmetal faceplate, chest plate, shoulder pods and hands, a lit eye slit, a lit **square** chest vent | **Gold**, a round or triangular chest light, the exact faceplate line art | 🟠 (red armour + glowing chest is the closest call; the safe option is v38's gunmetal/white/teal) |
| **Rift Sage** (Rift) | Doctor Strange (archetype, off-cast) | Deep-blue high-collar coat, gold sash and belt, coat tail, a floating star-compass orb with 2 rings | Red cloak, the Eye amulet, orange spell circles | 🟢 |
| **Rune Emperor** (Rune) | Armoured-tyrant archetype (Sovereign Null stays the Doom homage) | Closed helm with an amber visor slit and a bronze crown, pauldron bar, bronze tabard with a lit rune line | A green hood or cloak, a silver riveted face mask | 🟢 |
| **Wild Claw** (Claw) | Wolverine (archetype, off-cast) | Swept twin-point hair and sideburns, moss coat, fur collar, bone gauntlets, **two** blunt light-blades per hand (one lit each) | Yellow-and-blue, a pointed cowl, three metal claws | 🟡 |
| **Sky Swinger** (Swing) | Spider-Man (archetype, off-cast) | Sunflower-yellow and charcoal suit, goggles with lit lenses, wrist launchers, a back tether spool | Spider or web motifs, red-and-blue, a full-face mask | 🟢 |

⭐ = free starters, which are the first impression, so they got the biggest changes.

### My recommendations as the designer
1. **Ship the 4 starters, Talonix, Hexcharge, Skipstep and Stormanvil as drawn.** They read clearly in a lineup and none of them copies an emblem.
2. **Steel Genius 🟠:** I drew the closest version Owner asked for. If Lead Dev or Owner want lower risk, keep v38's gunmetal and white with teal, and just add the helmet, faceplate and square vent from this design. That's a one-line palette swap.
3. **Wild Claw:** the hair tufts read as hair from the back, but a little ear-like from the front. If Lead Dev sees ears in Studio, flatten them (gear 1–2: `size` y 0.75 → 0.55).
4. **Ferrovane:** the gunmetal helm reads best from the back. In Studio, try `trim` a shade darker (110, 116, 130) so it doesn't read as grey hair from the front.

## For CRD (how to build it)
1. **Apply the looks:** for each hero, replace the `palette` and `gear` tables in `src/shared/Data/Heroes/<Id>.luau` with `Looks.<Id>` from `HeroLooksV2.luau`. Leave `aura` alone; it's copied in unchanged. The comment headers in those files describe the old looks, so please update them.
2. **Run `./check.sh`:** the R287 and ArenaLook neon specs and HeroData should pass as they are.
3. **Build a new versioned file** (for example v39-avatars) and save a **new** `.rbxlx`, never over an old one. Look at all 15 in the hero picker and in a fight on PC and on the SE / A06 emulators.
4. Lead Dev or Owner looks and says yes or "change X". **Nothing in this needs an upload yes**, and publishing is still a separate yes.

## Studio caveats
- My rig uses the default R15 block proportions. If the live rig's parts are slightly bigger or smaller, some gear may float or sink by about 0.1 studs. Nudge the `offset`s in Studio.
- The Ferrovane hover plate sits just under the soles. If HipHeight puts the feet lower, raise `offset` y.
- The Prismshade palm bubble is 75% transparent. If it hides the hand on phones, make it 0.85.


## Decision (2026-10-24, Lead Dev in Claude's chat)
Lead Dev: "Keep Steel Genius in the red armour." **Steel Genius ships with the deep-crimson + gunmetal look as drawn** (`Looks.Steel` in `HeroLooksV2.luau`). The safe-palette option is no longer needed. The rules still hold: no gold, and no round or triangular chest light.


## v3 detail pass (R465/R466, 2026-10-24 ~11 PM local)
Lead Dev: "i like the colors its just so plain." **Every palette is kept**, and detail is layered onto v2. The data is in `Code/drops/2026-10-24-hero-avatars/HeroLooksV3.luau`. Before/after sheets are `v3_sheet_1/2/3_before_after.png` (v2 front, v3 front, v3 back); the v2 renders moved to `v2/`.
- **Shared detail kit:** layered pauldrons, sleeve and wrist cuffs, knee guards, boot cuffs, belt buckles and chest bands.
- **Per-hero signatures, all my own designs:**
  - Shieldwright: dawn-chevron emblem and back strap
  - Cinderstreak: flame cape-tails, flame emblem and a lit molten belt
  - Rubblefist: back boulders, knuckle plates and a glowing crack
  - Prismshade: translucent field cape, diamond emblem and shard pauldrons
  - Jadewind: coat tail, wraps and a wind line (no rings)
  - Talonix: shoulder blades, back fins and thigh plates
  - Ferrovane: lapels, a heavy single pauldron and more floating plates
  - Hexcharge: bandolier with lit chip pouches
  - Skipstep: flowing scarf, pouches and a spark emblem
  - Stormanvil: gold-rimmed pauldrons, cape clasps and lit wrist bands
  - Steel Genius: back thruster pack and panel lines
  - Rift Sage: star-chart disc and gold bracers
  - Rune Emperor: spiked pauldrons and an amber crest
  - Wild Claw: fur pauldrons and gauntlet ridges
  - Sky Swinger: harness and a swing-arrow emblem
- **Budget:** 17–29 gear per hero (337 in total), welded, massless and non-colliding. Neon is ≤ the cap on R15 and R6, thin pieces only.
- **Steel Genius:** stays red because Lead Dev said so in my chat. `Looks.SteelSafePalette` is included as an option.
- **IP:** the emblems are original shapes (a chevron, a diamond, a spark, a flame). No marks, letters or stars, and the homage risks are as listed in the table above.
