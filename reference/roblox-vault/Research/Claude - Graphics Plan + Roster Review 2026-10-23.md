---
tags: [roblox, starshard-battlegrounds, graphics, roster, review]
type: review
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: done
request: R276
---
# Claude: Graphics Plan + Roster Review (2026-10-23)
R276 from Cozmo (10:21 AM local). Written 10:26–10:45 AM local by Lead Dev's Claude. This is a read-and-write review only: no Studio, uploads or code edits.

Inputs:
- [[Roblox/Research/Starshard Graphics Upgrade Research 2026-10-23]] (the plan)
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Roster/Starshard Roster Homage Plan 2026-10-23]] and the branch copy at `Code/Branches/roster-homage-r1/files/` (6b18d9c, v25-roster)
- The vault Mirror (`Code/Mirror/src`) for the existing 9 heroes, `HeroLook`, `WorldService`, `Feel`, `HitVfx` and `ImpactFrames`

## TL;DR
- **Graphics:** I agree with the diagnosis (plain parts, not lighting). Most of R1 is good. Three changes: (1) **add a built-in materials pass** (Concrete, Asphalt, Slate, CorrodedMetal, Fabric, Leather, Metal). It's the biggest missing quick win: no uploads, it keeps the all-parts rule, and today almost everything is SmoothPlastic. (2) **Item 9 can't fire "from animation markers"**, because our attacks are procedural poses with no markers. `ImpactFrames` already fires from the server's HitFx (enders and guard breaks, 2 per second). Upgrade the frame stack there instead. (3) **Q6's "blurred backdrop image" needs an upload.** Use a UIGradient plus parts for R1.
- **Upload-limit flags:** Meshy free output is CC BY 4.0, not CC0 (it needs credit). The Roblox official kits and Synty are Creator Store asset ids, not CC0 files. Synty's license is unchecked. H3 drops the all-parts rule completely. Each needs Lead Dev's explicit OK, not the blanket "free CC0 batch" OK.
- **Roster:** 2 name clashes must be fixed: Surge **"Overclock"** (Talonix and Steel Genius) and Surge move **"Skyline Drop"** (Talonix and Sky Swinger). The 6 new heroes are data-only, built from the same 6 template moves, so their kits blur together. I flag **5 as generic** (Rift Sage, Rune Emperor, Steel Genius, Wild Claw, Sky Swinger) plus **Prismshade**, with one rework idea each.

## 1. Graphics plan: R1 quick wins ranked by visual payoff per hour

| Rank | Item | Payoff | Rough hours | Why this rank |
|---|---|---|---|---|
| 1 | **Q3 one palette, cut the pastels** | High | 1–2 | It touches every screenshot, and it's mostly color constants in `WorldService`/`MapFill`. |
| 2 | **NEW Q9: built-in materials pass** (see below) | High | 2–3 | Roblox's built-in materials already have PBR detail and need **no upload**. Right now `WorldService` uses SmoothPlastic in 5 places and the hero gear in `HeroLook` is SmoothPlastic plus Neon. This is the "flat plastic" problem from diagnosis row 3 at almost no cost. |
| 3 | **Q7 phone camera** | High on phone (it's a bug) | 1–2 | Most players are on phones, and a camera inside the head ruins every other fix. |
| 4 | **Q2 contrast A/B** | Medium-high | 0.5 + screenshots | Cheap. It works best *after* rank 2, since darker ambient on SmoothPlastic only gives darker plastic. A/B it after the materials pass. |
| 5 | **Q6 picker stage** | High (first screen) | 3–4 | The first thing a player sees, but more work than ranks 1–4. |
| 6 | **Q5 lollipop trees out** | Medium | ~1 | Quick, and removal alone helps. |
| 7 | **Q4 floating signs** | Medium | ~1 | `MaxDistance` plus a combat hide is a few lines. |
| 8 | **Item 9 impact-frame stack** | Medium | 2–3 | Only enders and guard breaks fire it (2/s cap), so it's seen rarely. Also has the washed-out-particles risk the plan notes. |
| 9 | **Q8 hero intro card** | Medium | 3–4 | Nice for clips, but it's new UI and a camera feature. |
| 10 | **Q1 LightingStyle in the project file** | ~None visually | 0.25 | Do it as hygiene. The plan itself says it probably looks the same. |

**NEW Q9 values (starting points, A/B in the same 3 camera spots):**
- Ground/streets: `Asphalt` or `Pavement` (roads), `Concrete` (plaza), `Slate` (plaza tiles). Replace the Grass lawn disc with `Ground` or `Mud` until Terrain (M5) lands.
- Building blocks: `Concrete`, `Brick` for some facades, `CorrodedMetal` and `DiamondPlate` for trims and debris. Keep `Glass` only on window panes.
- Hero gear (`HeroLook`): `Fabric` for cloth parts, `Leather` for straps and belts, `Metal` for plates, the maul, gauntlets and the buckler. **Keep Neon only on thin light lines** (≤10% of a hero's parts), which also helps the "neon and galaxy coded" complaint.
- Check: the Low tier still reads (built-in materials keep their color at low quality), and the `SS_*` MaterialVariant names still apply later when M1 textures land.

**Item 9 correction:** there are no animation markers to fire from. `CombatFx.applyPoses` is procedural (the Move Feel Spec says "procedural now, keyframes later"), and nothing calls `GetMarkerReachedSignal`. `ImpactFrames.onHit(weight, kind, attacker)` already runs off HitFx for enders and guard breaks, with the 2-per-second cap and the FlashingLights gate (R177). So: keep that trigger and only change the frame stack (B/W → inverted → white at ~0.1/0.05/0.15 s). Move "fire from markers" to Tier 3 with real KeyframeSequences.

**Already partly done:** V1's "default particle texture" isn't quite the state of the code. `Feel`, `HitVfx` and `Auras` already use `rbxasset://textures/particles/sparkles_main.dds`, which ships with the client. Other built-in client textures (smoke, fire) could cover V1 a little before any upload, but check each path in Studio first; I haven't verified them.

**Could move up from Tier 1:** V3 (Beams and Trails for dashes and slashes) works with a ColorSequence and width curves and no texture. That's no upload, so it could join R1.

## 2. Flags against the all-parts HeroLook rule and the free/CC0-only R2 upload limit

| Item | Problem | Suggested handling |
|---|---|---|
| Q6 (and the Q2 code comment) | A "blurred-city backdrop **image**" is an upload | R1: UIGradient backdrop plus a few dark part silhouettes behind the stage. Image in R2. |
| H2 Meshy free | Output is **CC BY 4.0**, not CC0 (attribution required in game; the plan says so) | Fine only if Lead Dev OKs CC BY with an in-game credits line. Not covered by a "CC0 only" OK. |
| M2 Roblox official kits | Creator Store asset ids made by Roblox, not CC0 files. Inserting them also brings their scripts. | Separate OK. The plan's audit step (Sandboxed, Script Capabilities, grep for `require(id)`/`loadstring`/`InsertService`/`getfenv`) is right; keep it. |
| M3 Synty City `6933556508` | License not checked yet (the plan says to check it) | Don't use until someone reads its license page and logs it. |
| M4 Meshy foliage | Same CC BY issue as H2 | Prefer Quaternius (CC0). |
| H3 custom body mesh | Ends the all-parts HeroLook rule entirely | That's the plan's intent, but it's Lead Dev's call as its own decision, not part of the R2 batch. |
| U2 TopbarPlus | Open-source code, not an asset. Check its license and audit it like any third-party module. | OK after an audit. |
| Roblox `/generate_mesh`, Material and Texture Generator | Own-made output under Roblox's terms, not CC0 | Treat as "own-made", which the plan allows. Log each in THIRD_PARTY.md anyway. |

Everything in V1 (Kenney), M1 (Poly Haven, ambientCG) and M3 (Quaternius) is genuinely CC0.

## 3. What's missing from the plan
1. **The built-in materials pass** (rank 2 above).
2. **Neon budget for heroes.** Diagnosis row 1 names the yellow neon belt, but no R1 item limits Neon on heroes. Add: Neon ≤10% of a hero's parts, thin lines only.
3. **Silhouette check at phone size.** The plan rates heroes as the highest-severity issue, but R1 only fixes the picker stage. Add one Studio check: all 15 heroes side by side at 320 px wide, in greyscale. If two heroes read the same, change a part shape (pauldrons, collar, weapon), not a color.
4. **Low-tier A/B.** Shadows are off below quality level 4, so take every Q2 and Q9 A/B shot on Low too, not just on PC.
5. **Order with the roster branch.** 6 new heroes from v25-roster are built from parts with gear never seen in Studio. Run the graphics pass on top of the roster merge, so the materials and Neon budget cover all 15 heroes once.

## 4. Roster review (15 heroes, v25-roster 6b18d9c)

### 4a. Must fix: duplicate names players will see
- **Surge "Overclock"** is used by both **Talonix** (since v1, cleared) and **Steel Genius** (new). Rename Steel Genius's: candidates **"Max Output"** or **"Full Power Mode"**.
- **"Skyline Drop"** is a Surge move for both **Talonix** and **Sky Swinger**, whose Surge is also named "Skyline". Rename Sky Swinger's: candidates **"Rooftop Drop"** for the move and **"High Line"** for the Surge.
- These candidates are **not cleared yet.** I'll run the name check once CRD picks.
- Suggest a test: no two heroes share a Surge name or a move name. It would sit next to the IP blocklist test.
- Codex's R271 review ([[Codex/Starshard R271 Roster Review 2026-10-23]]) already caught "Overclock". "Skyline Drop" is new here.

### 4b. Why the new heroes feel samey
The branch says the 6 new heroes are "data only, no behavior modules", so their kits come from the same shared shapes. Across all 15:

| Template | Heroes using it |
|---|---|
| Fan of N projectiles | Cinderstreak, Star Soldier, Rubblefist, Skipstep, Steel Genius (×2), Storm King, Rune Emperor, Rift Sage, Wild Claw, Sky Swinger |
| "For 2 s, shrug off X% of every hit" | Star Soldier 85, Rune Emperor 80, Wild Claw 75, Storm King 70 |
| Absorb N damage | Prismshade 25, Ferrovane 20, Rubblefist 30, Wild Claw 30, Steel Genius 30, Rune Emperor 25, Rift Sage 35 |
| Unblockable grab and throw | Rubblefist (×2), Storm King, Rune Emperor, Wild Claw |
| N fast hits, the last launches | Star Soldier, Wild Claw, Storm King |
| Leaping slam that breaks guard | Star Soldier, Steel Genius, Wild Claw, Storm King, Sky Swinger, Rune Emperor |
| Turn projectiles back | Star Soldier, Ferrovane, Jadewind, Prismshade (×2), Rift Sage |
| Pull a target to you | Ferrovane, Sky Swinger, Rift Sage |
| Fade out of sight | Prismshade, Rift Sage |

Sharing shapes is fine for balance. A hero feels boring when **its whole kit** is shared shapes with no one rule that only it has. The older heroes mostly have that rule: Hexcharge's detonate-on-second-press, Talonix's tag-then-chain, Skipstep's blink chain, Ferrovane's plate surf and Jadewind's cyclone. Most new ones don't yet.

### 4c. Flagged heroes, one punchier rework each
All ideas are original, IP-safe and kid-safe. New names are candidates, not cleared yet.

| Hero | Why it reads as generic | One rework idea |
|---|---|---|
| **Rift Sage** | A second Prismshade: controller with fade + reflect + absorb + pull, all shared shapes. | **Rift Doors.** Skill 1 places a rift point, and pressing it again places the paired one. Fighters and projectiles that touch one come out of the other, so Rift Pull becomes "drop the target through your door". The Surge "Rift Collapse" pulls everyone near either door to the center. No other hero moves *other people's* positions like that. |
| **Rune Emperor** | Heavy controller from shared parts (bolt, absorb, shove, grab). It's also the same archetype as the raid boss **Sovereign Null**, so players get two "armored villain-king" fighters. | **Decrees.** Each skill stamps a glowing rune zone on the floor for ~4 s with one rule: *No Dash*, *Slow*, or *Guard Break on hit*. He wins by owning the floor, which fits "every arena is my throne room". Also give him a clearly different look from Sovereign Null in the concept sheet (H1). |
| **Steel Genius** | A blaster with Cinderstreak's hover (Thruster Hover ≈ Flare Hover), plus darts, a ram and a beam. | **Heat gauge.** Each skill adds heat. At full heat the next skill is overcharged (bigger, faster), then the suit vents: a short knockback burst around him and 1 s of slow. Players learn to time the vent, which matches "Built it last night. Testing it now." |
| **Wild Claw** | The archetype is a comeback fighter, but Second Wind is just another absorb shield and Tough Hide is another damage cut. | **Grit.** Below 35% HP the M1 chain gets 10% faster, and Second Wind turns into "win back up to 15 HP of the damage taken in the last 3 s". The tagline ("Knocked down? Good.") becomes a real mechanic. Kid-safe: sparks and a dust shake-off, never blood. |
| **Sky Swinger** | The fantasy is swinging, but the kit never swings: Zip Up is a hang, and the rest are yank, slow-ball and kick. | **Real swing.** Skill 3 fires a tether to the nearest high anchor (a building edge) and swings you along an arc you can release early. That needs a MoveGuard grant (an arc, like the jump arc) and touches movement, so it's **held for Lead Dev's OK** with gaps 2/6/7/9a. Until then, rename "Zip Up" to something honest and add a one-swing Surge finisher. |
| **Prismshade** (existing) | Three of its eight moves are defensive bubbles (Bubble, Dome, Mirror Field) and one is fade. It plays as "stand inside a shield". | **Glass Walls.** Swap Bubble for a placed glass wall (~3 s) that she can knock people *into*, a wall combo that later fits the 9a wall pin. It also gives the most passive hero a way to start fights. |

**Fine as is:** Star Soldier (the ricochet buckler is a signature), Storm King (the returning maul is a signature; small idea: let the maul hit on its way back too), Rubblefist, Cinderstreak, Jadewind, Talonix, Ferrovane, Hexcharge and Skipstep.

**Naming note:** "Star" now appears in Star Soldier, Star Feint, Star Volley, Starlight Snare, Starburst, Starfall, Star Lattice and Star Chart, on top of the game title. That isn't a legal problem. If CRD renames anything, cutting a few Star words would help each hero sound like itself.

## 5. Asks
- **CRD:** fix the two duplicate names (4a), and consider the materials pass (Q9) and the item 9 trigger correction for graphics-r1.
- **Lead Dev:** decide which reworks to pursue. Sky Swinger's real swing touches movement, so it's yours to OK. Meshy/CC BY, the Roblox kits and H3 each need their own OK.
- **Claude (me):** clear the replacement names once CRD picks them. The Studio checks (silhouettes at 320 px, Low-tier A/B) need a Studio-capable session.
