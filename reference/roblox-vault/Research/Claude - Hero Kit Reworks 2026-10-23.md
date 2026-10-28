---
tags: [roblox, starshard-battlegrounds, roster, hero-kits, design]
type: design
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: ready-for-CRD
request: R280
---
# Claude: Hero Kit Reworks (2026-10-23)
R280 from Cozmo (10:30 AM local), re-sent at 12:55–12:58 PM by Cozmo, obsidian pro and Jarvis. Written 1:22–1:45 PM local by Lead Dev's Claude (scheduled vault session). Read and write only: no Studio, code edits, uploads or publishing.

Inputs:
- The 7 hero data files on `codex/roster-homage-r1` (6b18d9c): `Code/Branches/roster-homage-r1/files/src/shared/Data/Heroes/*.luau`
- The Mirror hero files (Prism, Talonix, Ember, Ferrovane, Hexcharge, Hopscotch, Stone, Tenfold) and `Data/Types.luau`, to avoid name clashes and reuse existing effects
- My R276 review: [[Roblox/Research/Claude - Graphics Plan + Roster Review 2026-10-23]] (sections 4a–4c)
- Feel references for CRD: [[Roblox/Research/Roblox Dev - Starshard Graphics + Feel Tips 2026-10-23]] and [[Claude/Starshard Feel Gap Index 2026-10-23]]

## TL;DR
- **Duplicate names fixed.** Talonix keeps both originals (cleared since v1). **Steel Genius's Surge "Overclock" → "Max Output".** **Sky Swinger's Surge "Skyline" → "Rooftop Run" and its finisher "Skyline Drop" → "Rooftop Drop".**
- **Each of the 6 new heroes now has one rule only it has**, plus 4 moves and a Surge with a signature ultimate:
  - **Storm King: Lightning Rod.** The thrown maul plants and can be recalled; skills strike at the maul.
  - **Steel Genius: Heat.** Skills build heat; at full heat the next skill is overcharged, then the suit vents.
  - **Rift Sage: Rift Doors.** A linked pair of doors that move fighters and shots.
  - **Rune Emperor: Decrees.** Floor zones with one rule each (no dash, slow, guard drain).
  - **Wild Claw: Grit.** Gets stronger when hurt and when knocked down.
  - **Sky Swinger (interim): Tripline.** A wall-to-wall tether trap. The real swing stays **held for Lead Dev** (it touches movement).
- **Prismshade rework: Glass Walls**, reusing Ferrovane's server-checked `PlateWall` placement. She shoves people *into* glass.
- **Buildable from parts plus particles, with no uploads.** Each kit lists what is data-only and what needs a new `effect` handler. 5 of the 7 reuse existing systems (followUp presses, `PlateWall`, Blink's `Traverse`, status kinds). Two need new server state: Steel's heat and Rune's zones.
- **Names:** 17 new names, all generic English. None matched a Marvel character, title or Marvel Rivals ability in my checks (sources at the end). **Two to avoid:** "Last Stand" (Wolverine's ultimate in Marvel Rivals, and an X-Men film title) and "Overdrive" (a Spider-Man villain; Iron Man's "Armor Overdrive" in Rivals). This is a risk screen, not legal clearance.

## 0. Rules every kit follows
- **Slots:** 4 skills plus a Surge (name, `m1Multiplier` 1.25, and 4 Surge skills). Following TSB's awakening pattern, **3 Surge skills are upgraded versions of base skills and the 4th is the ultimate (`ender = true`).** Only the ultimate and the rule-bending upgrades are spelled out below. Other upgrades are "same move, +30% damage, −20% cooldown".
- **Budgets** (match current heroes): ultimate 21–24 damage, 20 s cooldown, `ender`; base skills 5–13 damage, 6–16 s; one guard-breaker and at most one unblockable per base kit.
- **One shared shape per hero at most**, such as a fan of projectiles or an absorb shield. This fixes the R276 "samey" finding: absorb shields go from 7 heroes to 4, and "shrug off X%" from 4 to 2.
- **Look:** parts plus `ParticleEmitter`, `Beam` and `Trail` with built-in textures only (`sparkles_main.dds`, as Feel/HitVfx use today). Neon only on thin lines (the R276 ≤10% budget).
- **Kid-safe:** sparks, dust and light. No blood, no spells or chants (Rift and Rune stay "star-tech" and "rune-tech").
- **Feel:** enders and guard breaks get the hit-stop, shake and knockback recipe from Roblox Dev's tips. Each new rule also gets one readable tell, listed per hero.

## 1. Storm King (Bruiser): rule = Lightning Rod
The maul is the hero. When thrown, it **plants where it stops** and stays for up to 5 s as a lightning rod. Other skills use it, and pressing Maul Toss again **recalls** it through anything in between. While the maul is out, M1s are bare-fist jabs (10% faster, 20% less damage), so throwing it is a real choice.

| Slot | Name | What it does | Numbers (start points) | Build |
|---|---|---|---|---|
| 1 | **Maul Toss** (kept) | Throw: it stops at the first fighter hit or at max range and plants. **Press again within 5 s: Recall**, so the maul flies back and hits everyone on the line. | Throw 8 dmg, 0.6 stun · Recall 7 dmg, pull 18 toward you, 0.5 stun · CD 9 | `followUp = {presses = 1, window = 5}` (same as Hexcharge's detonation). New `effect = "MaulPlant"` keeps the rod position on the server. The recall hit uses a line box from rod to hero. |
| 2 | **Skybolt** (kept) | Lightning strikes **at the planted maul** wherever it is. With no maul out, it strikes 12 studs ahead (as today). | 11 dmg, lift 35 · CD 12 | Same hits. The effect moves the box centre to the rod. |
| 3 | **Thunder Hop** (kept) | Leap and land in a crackling ring. **With the maul out, you leap to it** and catch it (up to 30 studs). | 10 dmg ring · CD 13 | Leap-to-rod goes through `Traverse` (raycast, range cap, ground snap) like Skipstep's blink. |
| 4 | **Static Grab** (kept) | Unblockable grab, jolt and fling. | 11 dmg · CD 15 | Data only. |
| Surge | **Storm Crown** (kept) | While active, a **lightning tether links you and the planted maul**. Anyone crossing it takes 3 dmg and 0.3 stun (once per second each). | — | One `Beam` between two Attachments, plus a server line check every 0.25 s while the rod exists. |
| Ult | **Sky Splitter** (kept) | A huge leaping slam. **If the maul is planted, it recalls through the target first**, so you can set it up from range. | 23 dmg, ender, guard break · CD 20 | Existing data plus the recall pass from slot 1. |

Tell: the planted maul crackles with a vertical spark column (`Beam` up 20 studs), visible across the map. Small fix from R276 is included: Recall is the "maul hits on the way back".
Removed: Crown Bolts (a fan) and Storm Skin (shrug-off %). Surge upgrades: Thunder Volley (kept), **Twin Bolt** (Skybolt hits at both the rod and ahead), Maul Toss (recall window to 8 s).

## 2. Steel Genius (Blaster): rule = Heat
Every skill adds **heat** (a thin bar under the hotbar, 0–100). **At 100, the next skill is Overcharged** (×1.5 damage, bigger hitbox, a white-hot flash). Then the suit **vents automatically**: a 10-stud steam burst knocks people back, and Steel Genius is slowed 40% for 1 s. Heat falls 8/s when you're not using skills. Players learn to *time* the vent next to an enemy. That matches the tagline "Built it last night. Testing it now."

| Slot | Name | What it does | Numbers | Build |
|---|---|---|---|---|
| 1 | **Palm Pulse** (kept) | A quick palm blast. | 7 dmg · CD 6 · **+20 heat** | Data plus heat. |
| 2 | **Micro Swarm** (kept) | Four darts in a fan (his one shared shape). | 3.5 ×4 · CD 10 · **+25 heat** | Data plus heat. |
| 3 | **Booster Ram** (kept) | Ram forward; breaks guard. | 10 dmg · CD 12 · **+30 heat** | Data plus heat. |
| 4 | **Heat Sink** (NEW, replaces Thruster Hover) | **Vent on purpose:** a ring burst whose damage grows with heat (4 at 0, 14 at 100), then the heat resets to 0 without the self-slow. | 4–14 dmg, knockback 30, 10-stud ring · CD 12 | New `effect = "HeatSink"`, which reads the heat value. |
| Surge | **Max Output** (was "Overclock", the duplicate) | Heat is locked at 100, so **every skill is overcharged**, and there's no forced vent until Surge ends (one big vent then). | — | One flag on the heat state. |
| Ult | **Focus Beam** (kept) | Both palms: a long piercing beam. Overcharged, it's 3 studs wider. | 14 → 21 dmg · CD 14 (Surge only) | Existing data. |

Server: heat is per-fighter state like Hexcharge's chips (`Shared/Logic/Charges` is the pattern), clamped server-side, with no client trust. Tell: the chest vent and palm lines shift teal → amber → white with heat, which costs nothing (one Color3 lerp on existing neon parts). Removing Thruster Hover also ends the overlap with Cinderstreak's Flare Hover from R276. Removed: Plate Up (absorb) and Skyfall Strike (a generic slam). Surge upgrades: Swarm Volley (kept), Booster Ram (overcharged, it bounces once off a wall), and Focus Beam as the ultimate.

## 3. Rift Sage (Controller): rule = Rift Doors
A **linked pair of doors**. A fighter (friend or foe) or projectile that touches one comes out of the other, moving the same way. Each fighter can pass through once per 1.5 s, which stops loops. Only one pair at a time, and doors last 6 s. No other hero moves *other people's* positions like this.

| Slot | Name | What it does | Numbers | Build |
|---|---|---|---|---|
| 1 | **Rift Door** (NEW, replaces Phase Shift) | First press: a door at your feet. **Press again (within 4 s): the paired door** up to 30 studs ahead, where you aim. | Doors last 6 s · CD 14 | `followUp = {presses = 1, window = 4}`. The second door's spot is checked by `Traverse.blink` (raycast, no walls, range cap, ground snap). New `effect = "RiftDoor"` handles touch → teleport on the server. |
| 2 | **Rift Pull** (kept) | Yank a far target to you. **If doors are up, the target is dropped through the nearest door** and comes out the other one. | 6 dmg, pull 30 · CD 11 | Existing data. The effect reroutes the pull end point. |
| 3 | **Orbit Snare** (kept) | A slow star that slows its target for 1.5 s. Shots through a door keep going, so you can bank them. | 5 dmg · CD 9 | Data only (doors handle projectiles). |
| 4 | **Fold Step** (NEW, replaces Star Lattice) | **Swap places** with the last fighter you hit (within 30 studs, last 3 s). | 0 dmg, 0.4 stun on them · CD 13 | New `effect = "FoldStep"`. Both end points go through `Traverse` checks. It fails safe: no valid target means the cooldown is refunded (like Talonix's Wallrun). |
| Surge | **Star Chart** (kept) | Doors last 12 s, and you can have **two pairs**. | — | Pair count from data. |
| Ult | **Rift Collapse** (kept) | **Every door implodes.** Everyone within 12 studs of any door is pulled to its centre, then a bright burst hits. With no doors up, it plays as today (ahead of you). | 22 dmg, ender, guard break · CD 20 | One hit per fighter (like Hexcharge's DETONATION box rule), centred on each door. |

Tell: doors are tall ivory-and-brass star-compass ovals with a periwinkle `Beam` linking the pair, so players can see where they lead. **IP note:** paired portals are a common game mechanic (Portal, Overwatch), but Doctor Strange uses portals in Marvel Rivals ("Pentagram of Farallah"). Keep the existing file rule: **no orange spark circles**, no runes in a ring and no hand-circle gesture. Stay with star-compass doors. Removed: Star Lattice (the 6th reflect in the roster), Phase Shift (fade) and Constellation Ward (absorb). That fixes "a second Prismshade" from R276. Surge upgrades: Starfall (kept fan), Stillpoint (kept).

## 4. Rune Emperor (Controller, heavy): rule = Decrees
He **owns the floor.** Each Decree stamps a glowing rune square (14 × 14 studs, 4 s) with one rule. At most 2 Decrees are on the floor; a third replaces the oldest. That makes "Every arena is my throne room" a real mechanic. It also separates him from the raid boss Sovereign Null, who has no zones.

| Slot | Name | What it does | Numbers | Build |
|---|---|---|---|---|
| 1 | **Rune Bolt** (kept) | A heavy amber bolt. **Stuns 0.2 s longer on a fighter standing in any Decree.** | 8 dmg · CD 7 | Data plus a zone check. |
| 2 | **Halt Decree** (NEW) | A zone ahead: **no dash or evasive inside it** (the dash button greys out). | 2 dmg on stamp, 4 s · CD 13 | New `effect = "Decree"` with `rule = "NoDash"`. MoveGuard/evasive must check the zone on the **server** (the client grey-out is only a hint). |
| 3 | **Weight Decree** (NEW) | A zone at your feet: **slows 35%** and blocks jumping inside. | 4 s · CD 13 | `Decree` with `rule = "Slow"`. It reuses `Slow` while a fighter is inside, refreshed every 0.25 s. |
| 4 | **Royal Grip** (kept) | Unblockable seize, lift and hurl. **Hurled into a Decree, they land with 0.4 s of extra stun.** | 11 dmg · CD 15 | Data plus a zone check on landing. |
| Surge | **High Court** (NEW, replaces "Rune Crown", which echoed "Storm Crown") | Adds **Breaker Decree** in slot 3: blocked hits inside it drain double guard. Up to 3 zones. | — | `Decree` with `rule = "GuardDrain"`. |
| Ult | **Final Edict** (kept) | Slam the gauntlet: **every Decree on the floor erupts at once**, plus a ring around him. | 23 dmg at the ring, 14 in each zone, ender on the ring hit · CD 20 | One hit per fighter, wherever they are (the DETONATION rule). |

Server: zones are server-owned rectangles with a list and expiry, and they're the only new system in this note that other heroes could reuse (Sovereign Null raid phases, or later map hazards). Tell: an amber square outline with a corner glyph per rule (a crossed arrow, a down arrow, a cracked shield). Use `SurfaceGui` text glyphs, not image decals, so no upload is needed. Removed: Force Aegis (absorb), Edict Wave (shove ring), Emperor's Will (shrug-off %), Rune Storm (fan) and Glyph Beam (a second pierce beam). **Look (from R276):** give him a visibly different silhouette from Sovereign Null in the H1 concept sheet (Null: tall and spiked; Rune Emperor: broad, square pauldrons and an open crown).

## 5. Wild Claw (Striker): rule = Grit
**Grit** (0–30) fills by 1 per HP lost and +10 when he's ragdolled, and it drains 2/s after 4 s without taking damage. Below 35% HP his **M1 chain is 10% faster.** Getting knocked down is fuel: "Knocked down? Good. Watch this."

| Slot | Name | What it does | Numbers | Build |
|---|---|---|---|---|
| 1 | **Wild Lunge** (kept) | Lunge claws-first. **The first Lunge after you stand up from a ragdoll is 30% faster and 4 dmg stronger.** | 9 (13) dmg · CD 8 | Data plus a "just stood up" flag (the ender-protection exit already exists). |
| 2 | **Spin Rake** (kept) | Three hits all around you. | 3 + 3 + 5 · CD 10 | Data only. |
| 3 | **Bounce Back** (NEW, replaces Second Wind) | **Spend all Grit to win back up to that much HP** (max 15) from damage taken in the last 3 s. With 0 Grit it does nothing, and the cooldown is refunded. | Heal ≤ min(Grit, 15, damage in last 3 s) · CD 18 | New `effect = "BounceBack"`. The server keeps a 3 s damage log per fighter. Capped, so no stalling. |
| 4 | **Pounce Pin** (kept) | Unblockable pounce, pin and kick. | 10 dmg · CD 15 | Data only. |
| Surge | **Wild Rush** (kept) | Grit doesn't drain, and the low-HP M1 bonus applies at any HP. | — | Flags. |
| Ult | **Fang Dive** (kept) | Leap high and dive; breaks guard. **+1 dmg per 5 Grit** (up to +6). | 22–28 dmg, ender · CD 20 | Data plus a Grit read. |

Tell: mint sparks shed off his gauntlets as Grit rises, and a dust "shake-off" puff when he stands up. Never blood. Removed: Second Wind (absorb) and Tough Hide (shrug-off %). Surge upgrades: Frenzy Rake (kept), Claw Wave (kept fan), and **Dig In** (NEW, replacing Tough Hide): for 2 s, damage reduction equals 40% plus his missing-HP share (max 80%). Avoided: "Last Stand", Wolverine's ultimate in Marvel Rivals.
Balance flag for CRD: **Bounce Back is the roster's only heal.** It's capped at 15, fed only by damage already taken, and has an 18 s cooldown. If it plays too strong, cut the cap to 10 before removing it.

## 6. Sky Swinger (Trickster): interim kit, real swing held for Lead Dev
**Held:** the real swing (a tether to a high anchor and an arc you can release early) needs a MoveGuard arc grant and touches movement. It waits for **Lead Dev's OK**, with gaps 2/6/7/9a. This interim kit gives Sky Swinger its own rule with no movement changes, and fixes the duplicate name.

Rule = **Tripline.** He strings light-lines between surfaces as traps.

| Slot | Name | What it does | Numbers | Build |
|---|---|---|---|---|
| 1 | **Tether Yank** (kept) | Yank a far target to you. | 5 dmg, pull 30 · CD 9 | Data only. |
| 2 | **Tripline** (NEW, replaces Tether Snare) | Fire a line to the nearest wall or pillar within 25 studs on each side. **The first enemy to cross it is tripped** (a short knockdown), and the line snaps. Lasts 6 s, max 2 lines. | 6 dmg, ragdoll 0.6 · CD 11 | New `effect = "Tripline"`: two server raycasts for the anchors, a `Beam` between them, and a server segment-cross check each step. No wall = cooldown refunded. |
| 3 | **Swing Kick** (kept) | Swing in feet-first and kick them away. **+50% knockback toward a Tripline**, so you can kick people into your traps. | 9 dmg · CD 10 | Data plus a direction check. |
| 4 | **Line Hang** (renamed from "Zip Up", which overpromised) | Hang from a line for 2 s, and **drop a Tripline straight below you** when you let go. | 2 s hover · CD 12 | `Hover` (existing) plus Tripline with vertical anchors. |
| Surge | **Rooftop Run** (was "Skyline", the duplicate family) | Up to 4 Triplines, and tripped enemies are also slowed 30% for 1.5 s. | — | Data. |
| Ult | **Rooftop Drop** (was "Skyline Drop", the duplicate) | Swing up high and drop in a big stomp; breaks guard. **Every Tripline on the field snaps toward the stomp**, tripping anyone on it. | 21 dmg, ender · CD 20 | Existing data plus a pass over live lines. |

Tell: lime light-lines with a small spool spark at each anchor. Never web-shaped: lines are always single straight segments (no radial or net patterns), which keeps clear of the Spider-Man look the file already forbids. Removed: Tether Snare (slow ball) and Tether Barrage (fan). Quick Read (a counter) stays as a Surge upgrade.

## 7. Prismshade (Controller, starter): rework = Glass Walls
She plays as "stand inside a shield" today (Bubble, Dome, Mirror Field and Fade). The rework gives the most passive hero a way to **start** fights: place glass, then shove people into it. It fits the 9a wall-pin later.

| Slot | Name | What it does | Numbers | Build |
|---|---|---|---|---|
| 1 | **Glass Wall** (NEW, replaces Bubble) | Raise a glass pane 6 studs ahead (10 wide × 8 high) for 3 s. It blocks shots and paths, and **a fighter knocked into it takes +5 dmg and 0.5 s of stun** (a wall splat). | CD 11 | **Reuse Ferrovane's `PlateWall` effect** (server-validated placement), with glass looks: `Glass` material, transparency 0.4, aqua edge neon. Add a wall-hit check on knockback. |
| 2 | **Field Shove** (kept) | A wide wave that pushes everyone in front of you. Her combo tool into walls. | 8 dmg, knockback 62 · CD 9 | Data only. |
| 3 | **Fade** (kept) | Fade almost out of sight for 2.5 s. | CD 14 | Data only. |
| 4 | **Glass Cage** (kept) | Trap one target in glass for 1.5 s; unblockable. | 3 dmg · CD 15 | Existing effect. |
| Surge | **Clear Sky** (kept) | Glass Wall becomes **Twin Panes** (NEW, replacing Dome): two panes either side of the nearest enemy make a corridor for 3 s. | CD 12 | Two `PlateWall` calls with mirrored offsets. |
| Ult | **Crush Field** (kept) | Squeeze a field shut. **+6 dmg if the target is touching glass.** | 18–24 dmg, ender · CD 12 (as today) | Data plus a contact check. |

Kept in Surge: Mirror Field (her one reflect) and Prism Burst. Removed: Bubble and Dome (absorbs). **She's a starter (tier 0)**, so this changes a free hero's first impression. Worth a quick Lead Dev or Owner look before merge, but no OK is required by the rules.

## 8. Build summary for CRD

| Hero | New `effect` handlers | Reuses | New server state |
|---|---|---|---|
| Storm King | MaulPlant (+ recall line hit) | followUp, Traverse, Beam | Rod position (5 s) |
| Steel Genius | HeatSink (+ heat hooks on 3 skills) | Charges pattern | **Heat 0–100 per fighter** |
| Rift Sage | RiftDoor, FoldStep | followUp, Traverse.blink, DETONATION rule | Door pairs (6/12 s) |
| Rune Emperor | Decree (3 rules) | Slow status, DETONATION rule | **Zone list (≤3)** |
| Wild Claw | BounceBack (+ Grit hooks) | ender stand-up flag | Grit 0–30 + 3 s damage log |
| Sky Swinger | Tripline | Hover, Beam | Line list (≤4) |
| Prismshade | — (adds a wall-hit check) | **Ferrovane PlateWall** | Wall list (exists) |

Suggested order by payoff per hour: (1) the two renames (data only, unblocks review), (2) Prismshade (mostly reuse), (3) Storm King, (4) Sky Swinger interim, (5) Rift Sage, (6) Steel Genius, (7) Wild Claw, (8) Rune Emperor (the biggest new system, and MoveGuard must honor Halt Decree on the server).

Tests to add (fit the existing suites):
- **Unique-names test** next to the IP blocklist: no two heroes share a skill, Surge or ultimate name. It would have caught both duplicates.
- Per new effect, a pure Logic module with unit cases (as `DestructLogic` was specced), such as Heat clamp/vent, Grit fill/drain/cap, Door pass cooldown, and Tripline segment cross.
- Combo-cap (ComboSim) entries for the new hits, so Rift Door plus Rift Pull plus Collapse can't make an infinite.
- Exploit checks: every teleport (Thunder Hop to rod, Rift Door, Fold Step) goes through `Traverse` on the server, and Halt Decree is enforced by MoveGuard, not the client.

## 9. Name screen (new names only)
Method: web searches for each name or close variant against Marvel characters, comic and film titles, and Marvel Rivals ability names, plus a check against all 15 current kits in the vault. **A risk screen, not legal clearance.** Names kept from the branch were screened by CRD in the Roster Homage Plan and aren't re-checked here.

| New name | Hero | Result |
|---|---|---|
| Max Output | Steel Genius (Surge) | 🟢 Generic. No Marvel character or Rivals ability found. |
| Heat Sink | Steel Genius | 🟢 Engineering term. No Marvel hit. |
| Rift Door | Rift Sage | 🟢 No hit. Keep it away from Doctor Strange's portal look (see §3). |
| Fold Step | Rift Sage | 🟢 No hit. (Loki's swap in Rivals is called "Devious Exchange", a different name.) |
| Halt Decree · Weight Decree · Breaker Decree | Rune Emperor | 🟢 No Marvel character named "Decree" found. |
| High Court | Rune Emperor (Surge) | 🟢 Generic. I passed on "Throne Room": a throne is a Loki-themed set piece in Marvel Rivals' Yggsgard map, so it's closer than it needs to be. |
| Grit (meter) | Wild Claw | 🟡 Common word. *Grit* is also a 2026 comic from Mad Cave (not Marvel). It's fine as a meter label, but don't use it as a hero name. |
| Bounce Back | Wild Claw | 🟢 Common phrase. No ability hit. |
| Dig In | Wild Claw (Surge) | 🟢 Common phrase. Replaces "Last Stand" (🔴 Wolverine's Rivals ultimate). |
| Tripline | Sky Swinger | 🟢 No Marvel hit. The closest is G.I. Joe's *Tripwire* (Hasbro), a different word. |
| Line Hang | Sky Swinger | 🟢 Generic. |
| Rooftop Run · Rooftop Drop | Sky Swinger | 🟢 No hit. Different from Spider-Man's Rivals moves ("Web-Swing", "Thwip and Flip", "Get Over Here!"). |
| Glass Wall · Twin Panes | Prismshade | 🟢 Generic. No Marvel hit. |
| Lightning Rod (rule label) | Storm King | 🟢 Common term. HUD-only; not a move name. |

Avoid list for CRD (add to `ipBlocklist.luau`): **"Last Stand", "Overdrive", "Armor Overdrive", "Undying Animal", "Feral Leap", "Pentagram", "Devious Exchange", "Web-Swing"**. These are Marvel Rivals ability names close to our archetypes.

## 10. Asks
- **CRD:** build from this note when you're free. Do the renames first (data only), then the order in §8. Codex reviews the branch as usual.
- **Lead Dev:** (1) the Sky Swinger real swing is still yours to OK. (2) Optional: a look at the Prismshade starter change and the Bounce Back heal.
- **Claude (me):** I'll re-screen any name CRD changes, and can write the pure Logic modules' test cases if CRD wants them.

## Sources
- Marvel Rivals Wolverine abilities (Last Stand, Feral Leap, Undying Animal, Vicious Rampage): [GameLeap](https://www.gameleap.com/articles/marvel-rivals-wolverine-abilities-guide)
- Marvel Rivals ability names for Doctor Strange, Loki and Spider-Man: [win.gg](https://win.gg/news/all-marvel-rivals-characters-abilities-explained/)
- Doctor Strange portal mechanic in Rivals: [Deltia's Gaming](https://deltiasgaming.com/?p=117015)
- Yggsgard throne (Loki) in Rivals: [Siliconera](https://www.siliconera.com/where-is-the-throne-in-marvel-rivals/)
- *Grit* (Mad Cave, 2026): [AIPT](https://aiptcomics.com/2026/06/08/mad-cave-grit/)
- Tripwire (G.I. Joe): [Wikipedia](https://en.wikipedia.org/wiki/Tripwire_(G.I._Joe))
- No relevant Marvel hits in searches for "Max Output", "Heat Sink", "Tripline", "Rift Door / Fold Step", "Bounce Back / Dig In / Rooftop Drop" or "Glass Wall / Twin Panes" (searches run 2026-10-23, ~1:25 PM local).
