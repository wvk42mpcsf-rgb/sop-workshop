# SOP — Nov 11–12 handbook for Instinct (READ THIS FIRST)

This is the full picture of what changed in Survive On Pillars on **Nov 11 night → Nov 12 morning**, how the item system works, and what is left before the **Nov 13 launch**.
Newest test build: **SOP Test v1109** (private). Chain: v1077 → … → v1107 (new items) → v1108 (3D hotbar icons) → v1109 (Banana Peel / Bubble Wand / Trampoline back).
Copies of every script named here (as they are in v1109) are in `live-v1109/` (same folder layout as the place: `ServerScriptService/…`, `StarterPlayer/StarterPlayerScripts/…`, `ReplicatedStorage/ItemSystem/…`).

## Repo map (start here)
| Path | What |
|---|---|
| `docs/NOV12_CHANGES.md` | this handbook |
| `docs/SCRIPT_INDEX.md` | all 517 live scripts in v1109, grouped by service, with what each does + links |
| `live-v1109/` | the source of every live script in v1109 (owner name/IDs scrubbed) |
| `places/v1109/` | the real v1109 place file in 14 parts + how to join it |
| `prompts/` | ready-to-paste jobs: 01 trio upgrade, 02 crosshair, 03 knockback, 04 pre-launch cleanup, 05 new item |
| `templates/new-item/` | copy-paste starter for a new item (defs + server + client) |

---

## 0. Golden rules (don't break these)
1. **Never touch**: roll odds, pity, the roll screen (RollView), gamepasses, DataStore keys / save data, prices, the 17 blessing rigs. Say **"blessing"** in player text, never "power" or "kit".
2. **Everything new goes behind a switch**: a `BoolValue` in `ReplicatedStorage`. `true` = new behaviour, `false` = exactly the old behaviour. Every change below follows this — keep doing it.
3. **Never delete items — shelve them.** Cut Tools live in `ServerStorage.ShelvedItems_Nov12` (and older `ServerStorage.ShelvedItems_Nov9`). Only Tools inside `ServerStorage.Items` drop in rounds.
4. **Only water kills.** Players hold max 6 items. A new item drops every 5 s.
5. **Damage %** (Smash-Bros style) is the core: every knock must go through the game's own push so it adds % and scales with %:
   - Knockback = base × (1 + %/100) × 0.6, % capped at 999.
   - % added per hit = round(4 + push × 0.14), clamped 3–20.
6. **Shield must block every new hit** — check `CombatUtil.isProtected(model, fromPos)` before you push (see §4).
7. **Bots** (`Workspace.Bots`) are real fighters: they get hit like players, and every item should have a `bot = {...}` use rule so bots use it too. Bots have no blessing.
8. **Moderation**: the account has strikes. No text, logos, faces, guns or blades in any uploaded mesh/texture/decal. No audio uploads — reuse the sounds already in the place.
9. **GUI**: the owner said the GUIs look good — only fix *positions*, never restyle. Style if you must: white panels, FredokaOne font, navy `#1E2A4A` / gold `#F5B73B` / pearl; no neon green, no dark panels.

---

## 1. The item pool right now (22 Tools in `ServerStorage.Items`)
| Group | Items |
|---|---|
| Owner's 5 (made together) | Soap Bar, Hover Board, Decoy Duck, Bridge Roll, Rolling Log |
| Keep list (remade overnight, new Blender models) | Shockwave Orb, Swap, Leaf Blower, Grapple Plunger, Boomerang |
| "Big moments" (Legendary, whole-arena events) | Star Shower, Big Gust, Snow Globe, Shuffle, Whale Call |
| OG Shield (remade as a front barrier) | Shield |
| NEW overnight | Warp Pearl, Rocket Ride, Fishing Rod |
| Back this morning — **still old models/code, need upgrading** | Banana Peel, Bubble Wand, Trampoline |

Every upgraded Tool = an invisible `Handle` Part + **one** `MeshPart` named `N11Mesh` or `N12Mesh` (the real model). The hotbar draws its icon from that mesh (§6).

## 2a. Owner's 5

### Soap Bar
- ItemId `SoapBar` · Rare · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov9`
- Server: `PillarItemsNov9Server` · Client: `PillarItemsNov9Client`
- What it does (in-game text): Throw it at a pillar: the whole top turns soapy for 6 seconds. Everyone on it slides around, and every knock there hits 1.6x harder. 1 bar.

### Hover Board
- ItemId `HoverBoard` · Epic · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Movement`
- Server: `MovementItemsServer` · Client: `MovementItemsClient`
- What it does (in-game text): Hop on: for 6 s you surf a hover board. It holds you up at your height (sinking slowly over the gap), goes where you steer, fast, and rides up small ledges. Jump to ollie. Surf across gaps and around the arena. A hit knocks you off. 1 ride.

### Decoy Duck
- ItemId `R11D_DecoyDuck` · Common · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov11D`
- Server: `PillarItems11DServer` · Client: `PillarItems11DClient`
- What it does (in-game text): Drop a giant rubber duck in your colours for 5 s. Bots and Homing Bees go after the duck instead of you. Anyone who bumps into it gets bonked back!

### Bridge Roll
- ItemId `BridgeRoll` · Rare · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov9`
- Server: `PillarItemsNov9Server` · Client: `PillarItemsNov9Client`
- What it does (in-game text): Face another pillar and click: a plank bridge rolls out from your pillar to it. It lasts 9 seconds, then crumbles. Anyone can use it, so be quick. 1 bridge.

### Rolling Log
- ItemId `R11C_RollingLog` · Epic · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov11C`
- Server: `PillarItems11CServer` · Client: `PillarItems11CClient`
- What it does (in-game text): Aim at a pillar and click: a shadow shows the way, then a big log rolls across the top once. Jump it or get swept! 1 log.

## 2b. Keep list

### Shockwave Orb
- ItemId `ShockwaveOrb` · Epic · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov9`
- Server: `PillarItemsNov9Server` · Client: `PillarItemsNov9Client`
- What it does (in-game text): Smash it down: a shockwave blasts everyone near you up and away (adds lots of %), and launches YOU to the pillar you face. Attack and escape in one. 1 orb.

### Swap
- ItemId `B1Swap` · Epic · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov10B`
- Server: `PillarItemsB1Server` · Client: `PillarItemsB1Client`
- What it does (in-game text): Aim at a rival and click: you swap places in a flash. Escape a sinking pillar or drop them onto your edge. A miss keeps it.

### Leaf Blower
- ItemId `R11A_LeafBlower` · Epic · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov11A`
- Server: `PillarItems11AServer` · Client: `PillarItems11AClient`
- What it does (in-game text): Click: 2.5 s of wind blows straight ahead and keeps pushing anyone in the lane. Step sideways out of it! 1 blow.

### Grapple Plunger
- ItemId `GrapplePlunger` · Rare · uses 2 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov9`
- Server: `PillarItemsNov9Server` · Client: `PillarItemsNov9Client`
- What it does (in-game text): Aim at another pillar and click: the plunger sticks and you ZIP over to its top. 2 zips.

### Boomerang
- ItemId `B1Boomerang` · Rare · uses 2 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov10B`
- Server: `PillarItemsB1Server` · Client: `PillarItemsB1Client`
- What it does (in-game text): Throw it: it flies out, curves and comes back. It bonks anyone it passes, going AND coming. 2 throws.

## 2c. Big moments (Legendary)

### Star Shower
- ItemId `R11C_StarShower` · Legendary · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov11C`
- Server: `PillarItems11CServer` · Client: `PillarItems11CClient`
- What it does (in-game text): A big warning, then for 5 s stars fall on every pillar. Each one shows a shadow first: step out of it! Never hits you.

### Big Gust
- ItemId `R11C_BigGust` · Legendary · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov11C`
- Server: `PillarItems11CServer` · Client: `PillarItems11CClient`
- What it does (in-game text): A big arrow shows the way, then for 3 s a wind blows everyone else that way (more at high %). Walk against it to hold on!

### Snow Globe
- ItemId `R11C_SnowGlobe` · Legendary · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov11C`
- Server: `PillarItems11CServer` · Client: `PillarItems11CClient`
- What it does (in-game text): A big warning, then for 5 s every pillar is slippery ice for everyone but you, and hits there push a bit more (x1.2).

### Shuffle
- ItemId `R11C_Shuffle` · Legendary · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov11C`
- Server: `PillarItems11CServer` · Client: `PillarItems11CClient`
- What it does (in-game text): 3-2-1 over everyone's head, then every fighter on a pillar (you too) swaps to another fighter's spot.

### Whale Call
- ItemId `WhaleCall` · Legendary · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov9`
- Server: `PillarItemsNov9Server` · Client: `PillarItemsNov9Client`
- What it does (in-game text): Aim at another pillar and blow the shell: a GIANT whale bursts out of the water beside it and launches everyone on it sky-high. 1 call.

## 2d. Shield

### Shield
- ItemId `Shield` · Rare · uses 0 · defined in `ReplicatedStorage.ItemSystem.ItemDefs`
- Server: `MeterItemServer + CombatUtil.barrierBlocks` · Client: `ShieldBarrierClient`
- What it does (in-game text): Hold to raise it: nothing can push, pull, swap or freeze you while it's up. 7 s meter that recharges.

Shield details: hold to raise → a broad translucent wall in FRONT of you (hits from behind still land). Durability = the Tool's `MeterValue`; the wall blinks lighter when low, then breaks. Server sets character attribute `SOPBarrierUp`; FX go through RemoteEvent `ReplicatedStorage.ShieldBarrierFX` ("raise"/"block"/"break"/"lower"). 5 hand-keyed R6 anims: Raise, Hold, Block, Break, Lower.

## 2e. New overnight items (all behind `ReplicatedStorage.NewItemsNov12`)

### Warp Pearl
- ItemId `N12_WarpPearl` · Rare · uses 2 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov12`
- Server: `PillarItemsNov12Server` · Client: `PillarItemsNov12Client`
- What it does (in-game text): Throw it in an arc: you blink to the pillar top it lands on and bump anyone right there. Works while you fall, so it can save you! Misses into the water do nothing. 2 pearls.

### Rocket Ride
- ItemId `N12_RocketRide` · Epic · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov12`
- Server: `PillarItemsNov12Server` · Client: `PillarItemsNov12Client`
- What it does (in-game text): Hop on a firework and steer it with move for 2.6 s. Ram a rival for a BIG knock! Jump to hop off. Don't run out of fuel over the water. 1 rocket.

### Fishing Rod
- ItemId `N12_FishingRod` · Rare · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Nov12`
- Server: `PillarItemsNov12Server` · Client: `PillarItemsNov12Client`
- What it does (in-game text): Stand at the edge and cast into the water. Wait for the bite and you reel up a random item! Get bumped or walk away and the line snaps. 1 cast.

Extra notes: Warp Pearl range 110 studs (reaches neighbour pillars, 66–90 apart), "Ledge save!" if it hits a pillar side just under the top. Rocket Ride must start on a pillar, ram push 46, jump to hop off. Fishing Rod catch weights Common 10 / Rare 6 / Epic 2.5, never Legendary / big moments / Nov 12 items; dry cast or snapped line refunds the rod.

## 2f. Back this morning — NEXT JOB: upgrade these (behind `ReplicatedStorage.Options123Nov12`)

### Banana Peel
- ItemId `BananaPeel` · Common · uses 2 · defined in `ReplicatedStorage.ItemSystem.ItemDefs`
- Server: `ItemHandler (throw item)` · Client: `ItemClient`
- What it does (in-game text): Throw it (2 peels). Hit someone = a small knock back. Miss = it lands as a slip trap: whoever steps on it slides away. Never you.

### Bubble Wand
- ItemId `BubbleWand` · Epic · uses 3 · defined in `ReplicatedStorage.ItemSystem.ItemDefs`
- Server: `LabItemsR4Server` · Client: `LabItemsR4Client`
- What it does (in-game text): Blow a big wobbly bubble. Whoever it touches gets trapped inside, lifted up and floated away for 1.5 s, then POP! They can wiggle the drift a little while they float. 3 bubbles.

### Trampoline
- ItemId `Trampoline` · Common · uses 1 · defined in `ReplicatedStorage.ItemSystem.ExtraDefs_Movement`
- Server: `MovementItemsServer` · Client: `MovementItemsClient`
- What it does (in-game text): Set up a trampoline where you aim (on a pillar, up to 20 studs). For 12 s anyone who lands on it BOUNCES, higher every bounce in a row (up to about 29 studs). Steer in the air to reach a higher pillar or dodge. 1 trampoline.

**What the owner wants for these three:**
- **Banana Peel**: slip = a BIG slide. Whoever steps on it slides far in the way they were moving, with a spin and a "SLIP!" pop.
- **Bubble Wand**: the bubble traps the first enemy hit and floats them up and OFF the pillar (~2 s), then pops.
- **Trampoline**: place on a pillar top; anyone who steps on it (owner too) launches high with a boing; enemies also get pushed out from the centre. Pops after 3 bounces or 8 s.
- Each one: new single-mesh model named `N12Mesh` (keep hold size + grip), a snappy R6 use animation, VFX/SFX on the server-confirmed frame, and the hit standard in §5.
- The switch script `ServerScriptService.Options123Nov12Switch` moves Tools with attribute `Opt123Nov12 = true` between `ServerStorage.Items` and `ServerStorage.ShelvedItems_Nov9`.

---

## 3. How an item works (architecture)
1. **Definition** — `ReplicatedStorage.ItemSystem.ItemDefs` (ModuleScript) holds the core items and **auto-loads every `ExtraDefs_*` module** next to it (alphabetical order, so `ExtraDefs_ZZ…` files run last and can override earlier ones). An entry looks like:
```lua
MyItem = d({
    tool = "My Item",            -- Tool name in ServerStorage.Items
    kind = "lab", v2 = true, uses = 1, cooldown = 1.0,
    ui = { action = "act_slam", rarity = "Rare", verb = "short verb for the button" },
    color = C(54, 214, 231),
    desc = "Kid-readable one-liner shown in the game.",
    anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "SomeClip" } },
    lab = { mech = "my_mech", radius = 20, power = 60, lift = 0.5 },
    bot = { use = "pulse", range = 15 },
}),
```
2. **Tool** — `ServerStorage.Items.<tool name>` with attribute `ItemId` = the def key. Given to players by `ServerScriptService.RoundSystem` (every 5 s, timer pill "NEXT ITEM").
3. **Server logic** — one server script per batch (table in §2: e.g. `PillarItemsNov12Server`) listens for the use and does the real effect.
4. **Client FX** — the matching client script draws VFX/SFX/anims. The server fires a RemoteEvent with the hit; the client plays FX on that event (that's how sound lines up with the real hit).
5. **Look switches** — `ServerScriptService.ItemModelsNov11` / `ItemModelsNov12` swap old/new models (old parts kept in `ServerStorage.ItemModelsNov12_Old`).

**To add a new item, copy the Nov 12 pattern**: a new `ExtraDefs_Nov13.lua` + a new server script + a new client script + a new RS switch. Don't edit the old batch scripts.

---

## 4. Hitting someone the right way
Use the shared hit helper (server):
```lua
local N9 = _G.SOPItemsNov9           -- set by ServerScriptService.PillarItemsNov9Server
-- e = { model=, root=, hum=, player=, isBot= } from CombatUtil.getTargets / inRadius / nearest
local landed = N9.hit(e, dir, power, lift, knockerModel, ownerUserId, "MyItem", "kind", gainPower)
```
`N9.hit` already: checks `CombatUtil.isProtected` (Shield) → pushes through `ItemHandler.pushItem` (adds %, scales with %) → fires the FX event. If you push by hand, ALWAYS do:
```lua
if CombatUtil.isProtected(e.model, fromPos) then return end
_G.SOPItemHandler.pushItem(e.root, dir, power, lift, knockerModel)
```
Useful `CombatUtil` (ServerScriptService): `getTargets(exclude)`, `inRadius(pos, exclude, r)`, `nearest(pos, exclude, maxDist)`, `isProtected(model, fromPos)`, `barrierBlocks(model, fromPos)`, `dmgPct(model)`, `dmgHit(model, power)`, `freeze(hum, root, t)`.
Balance: nothing pushes harder than the Boxing Glove's 58; a 0% player in the middle of a start pillar should not get knocked off by one normal item hit.

---

## 5. Hit feel standard (EgorV-style, for EVERY item hit)
1. White flash on the target, 3–5 frames.
2. Hit-stop (freeze) 3–7 frames (8–12 on big launches); knockback starts AFTER the freeze.
3. Camera shake that grows with the target's %.
4. Particles flying in the hit direction; target visibly flinches; ~15% bounce-back on the attacker.
5. Sound on the server-confirmed frame, 3–4 variants, random pitch 0.92–1.08.
6. Water-splash finish on a KO.
Shared FX shapes are in `ReplicatedStorage.ItemFXNov12Lib` (Ring, Star4 flare, Puff); look at `ReplicatedStorage.ItemSystem.ItemFXNov12` for how the kept items do it. Style: sunny, chunky, cartoony (Bedwars / Blade Ball), effects gone in ~1 s, never hide the hit.

---

## 6. Hotbar 3D icons (v1108)
`StarterPlayer.StarterCharacterScripts.BackpackUI`, switch `ReplicatedStorage.ItemIcon3DNov12`. If a Tool has a `N11Mesh`/`N12Mesh` child, its slot shows one still 3D drawing of it (ViewportFrame, redrawn once the mesh loads). Items without one fall back to a 2D picture or a coloured letter tile — **so every new item needs an `N12Mesh`**. Not checked on a phone yet.

---

## 7. All switches (ReplicatedStorage BoolValues)
| Switch | Controls |
|---|---|
| `ItemShelfNov12` | true = only the keep list in the pool (others shelved) |
| `ItemModelsNov11`, `ItemModelsNov12` | new item models |
| `ItemFXNov11`, `ItemFXNov12` | new hit FX + use animations |
| `AnimsNov11` | Nov 11 animation pass |
| `NewItemsNov12` | Warp Pearl, Rocket Ride, Fishing Rod |
| `ShieldBarrierNov12` | Shield front barrier |
| `ItemIcon3DNov12` | 3D hotbar icons |
| `Options123Nov12` | Banana Peel, Bubble Wand, Trampoline in the pool |
| `GuiCenterNov11`, `GuiFixNov11b` | GUI positioning fixes |
| `InviteGuiNov12`, `LoadingNov12` | Invite Friends GUI / new loading screen (previews) |
| `BalanceNov10`, `KnockFixNov10c` | blessing balance + knockback fixes (Nov 10) |

---

## 8. Test-only scripts (REMOVE or disable before launch — ask the owner first)
All are inert outside the SOP Test place, but they shouldn't ship:
`ServerScriptService.SOPTestItemGiver` (`/ti` chat command), `SOPTestItemCycle` (`/tc`), `ShieldTestNov12`, `ItemFXTestNov12`; `StarterPlayerScripts.SOPTestLogView`, `ItemFXTestNov12Client`; the keypad-9 auto playtest inside `PillarItemsNov12Client/Server`; GUI-E test scripts `SOPTestGuiEClient` / `SOPTestGuiEHelper` if present; plus `/resetdata`, `/givepotion`, `DevKitGrant`, `/n9` and `[Nov9]` debug prints.
Test commands while they're in: `/ti one <name>` puts one item in your hand.

---

## 9. Tested vs NOT tested
**Tested in a real client** (PC test client, low FPS, rounds with bots): Shield front barrier blocks from the front; Warp Pearl teleports (10/12) + mid-fall saves (9/12); Rocket Ride rides + rams; Fishing Rod catches, dry-cast refund, line snap; 0 server errors from the Nov 12 scripts.
**NOT tested**: phone/touch feel (esp. Rocket Ride steering), real multiplayer, R15, Shield vs Rocket ram, low-FX mode, the v1108 3D icons, the v1109 trio, and the new keep-list models/FX in a full real round.

## 10. Known issues / leftovers
- 3 FX shapes (Star5, Swoosh, Shard) were never uploaded — code falls back without them.
- One-use items: the Tool is destroyed ~0.4 s after use; `ItemFXNov12Client` keeps the pose alive — watch for cut-off anims on new one-use items.
- Grapple Plunger: hide-part on the plunger head needs a check.
- Shield client FX priority vs other anims — check it doesn't get overridden.
- **Crosshair + knockback feel**: owner says still lacking. Owner rule so far: no aim assist.
- Free rolls panel shows COMING SOON until a group id is set.

## 11. Owner's to-do order for launch (Nov 13)
1. Upgrade Banana Peel, Bubble Wand, Trampoline (§2f).
2. Check every item's hotbar icon + feel on a phone.
3. Crosshair + knockback polish.
4. Remove test-only scripts (§8) — owner OK.
5. Thumbnail + launch prep.
