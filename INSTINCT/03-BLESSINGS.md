# 03 — Blessings

A **blessing** is the character a player rolls. It gives them a look (an R6 avatar they morph into during a round), base stats, and one ability on **Q** (or the on-screen button). In the code a blessing is called a **kit**. Players must only ever see the word **"blessing"** — never "power", never "kit".

## The 17 blessings

| Rarity | Blessings | Tier chance per roll |
|---|---|---|
| COMMON | Kangaroo, Flash, Tank | 60 % |
| RARE | Swimmer, Hot Potato, Sloth | 24 % |
| EPIC | Phantom, Web Shooter, Builderman | 12 % |
| LEGENDARY | Keyboard Warrior, Phoenix, Judas | 3 % |
| MYTHICAL | Berserker, Infinity, Necromancer | 0.9 % |
| CELESTIAL | Seraph, Chronos | 0.1 % |

**Pity:** a roll that reaches **100** rolls without a Legendary-or-better gives **exactly a Legendary**; **250** without a Mythical-or-better gives **exactly a Mythical** (even pick inside that tier). Celestial has no pity. There is no Epic pity any more. A Legendary hit resets the Legendary counter; a Mythical or Celestial hit resets both.

**Luck** (only Legendary, Mythical, Celestial weights change): the 2x Luck pass doubles them, the server-wide Global 2x Luck doubles them (they stack to 4x), and the Super Luck pass adds +50 % on Mythical/Celestial. A luck potion makes the next roll **exactly** its tier.

### Per blessing (numbers from `KitAbilities`, `KitManager.Kits`, `KitHandler` in v567)

Base character: walk speed 16, jump power 50, mass 1.0. "Walk / jump bonus" are added to that. **Mass is knockback resistance: higher = harder to push off.**

| Blessing | Rarity | Chance per roll | Ability (Q) | Cooldown | Walk / jump bonus, mass | Where the ability lives |
|---|---|---|---|---|---|---|
| **Kangaroo** | COMMON | 20 % | Kangaroo Bound | 10 s | +2 / +25, 0.7 | KangarooServer, KangarooClient, KangarooLookPreload |
| **Flash** | COMMON | 20 % | Lightning Cloak | 16 s | +9 / +0, 0.55 | FlashServer, FlashClient |
| **Tank** | COMMON | 20 % | Belly Flop | 16 s | -3 / -4, 2.2 | KitAbilityHandler (doBellyFlop), TankAim, BellyFlopFeel; remotes BellyFlopCast / BellyFlopImpact |
| **Swimmer** | RARE | 8 % | Water Dash | 24 s | +3 / +6, 0.9 | SwimmerDashServer, SwimmerDashClient, SwimmerDashGui, SwimmerSwimFX; water meter in WaterImmune + WaterDeath |
| **Hot Potato** | RARE | 8 % | Bomb Pass | 16 s | +1 / +4, 1.3 | HotPotatoServer, HotPotatoClient, HotPotatoFX, HotPotatoHUD |
| **Sloth** | RARE | 8 % | Hibernate | 18 s | -4 / +5, 0.9 | KitAbilityHandler (doSloth + yawn wave), SlothYawnFX |
| **Phantom** | EPIC | 4 % | Phase Walk | 16 s | +5 / +8, 0.6 | PhantomServer, PhantomClient |
| **Web Shooter** | EPIC | 4 % | Web Swing | 6 s | +4 / +16, 0.7 | WebShooterServer, WebShooterClient |
| **Builderman** | EPIC | 4 % | Bridge Builder | 16 s | +1 / +7, 0.95 | BuildermanServer, BuildermanClient |
| **Keyboard Warrior** | LEGENDARY | 1 % | CAPS LOCK | 14 s | +3 / +8, 0.85 | KeyboardWarriorServer, KeyboardWarriorClient; passive keycap air-walk in AirWalk (module) |
| **Phoenix** | LEGENDARY | 1 % | Phoenix Dive | 16 s | +4 / +10, 0.8 | PhoenixServer, PhoenixClient; once-a-round rebirth via PassiveKits → PhoenixServer |
| **Judas** | LEGENDARY | 1 % | Thirty Pieces | 14 s | +4 / +8, 0.7 | JudasServer, JudasClient |
| **Berserker** | MYTHICAL | 0.3 % | Rage | 30 s | +3 / +6, 1.15 | BerserkerRageServer |
| **Infinity** | MYTHICAL | 0.3 % | Hollow Singularity | 18 s | +2 / +12, 0.7 | InfinitySingularityServer, InfinitySingularityConfig, InfinitySingularity (client) |
| **Necromancer** | MYTHICAL | 0.3 % | Raise Dead | 16 s | +2 / +8, 0.85 | Necromancer (server script), KitAbilityHandler (raise) |
| **Seraph** | CELESTIAL | 0.05 % | Glide | 15 s | +7 / +26, 0.5 | KitAbilityHandler (doGlide), Flight + R6FlightPose (character scripts), SeraphSkirtSway, SeraphWingFlap |
| **Chronos** | CELESTIAL | 0.05 % | Temporal Stasis | 25 s | +6 / +18, 0.55 | TemporalStasisServer, TemporalStasisConfig, TemporalStasis (client), SOPWorldClock |

What each one does (the player-facing text from `BlessingCatalog`):

- **Kangaroo** (COMMON): Bounds across the gap to the pillar you look at and lands with a stomp that knocks everyone nearby away.
- **Flash** (COMMON): A lightning bolt strikes and she vanishes, leaving only a black outline afterglow.
- **Tank** (COMMON): Hold to aim a huge Belly Flop across the gap! Takes 50% less knockback.
- **Swimmer** (RARE): Born in the deep. Survives 5 s in water, swims fast.
- **Hot Potato** (RARE): Tick tock... pass the heat or get burned. Explosive chaos.
- **Sloth** (RARE): Sleep 5 s, untouchable, then a giant YAWN shoves and slows everyone in front of you.
- **Phantom** (EPIC): Phase Walk: go invisible and float across the gap, then BOO! everyone near you away.
- **Web Shooter** (EPIC): Swings across the gaps on white webs and saves you when you fall. Swing too much and the web snaps!
- **Builderman** (EPIC): Hammers a bridge across the gap to the pillar you look at. Catches you with a platform when you fall.
- **Keyboard Warrior** (LEGENDARY): Fires a giant CAPS LOCK key at the enemy you aim at. Walks on keys across thin air.
- **Phoenix** (LEGENDARY): Dive-bombs pillars in a fireball. Fall in the water once a round: hatch from a phoenix egg and glide back as a true phoenix.
- **Judas** (LEGENDARY): Flicks a gold 30 coin that never misses, then steps out right behind them.
- **Berserker** (MYTHICAL): A furious brawler. Rages for 10 s: twice as fast, twice the jump, half the knockback.
- **Infinity** (MYTHICAL): Boundless energy. Power that never runs out.
- **Necromancer** (MYTHICAL): Raises skeletons that leap across the gaps to hunt your enemies.
- **Seraph** (CELESTIAL): Angelic radiance. The rarest blessing — blessed with divine power.
- **Chronos** (CELESTIAL): Master of time itself. Bends moments to his will.

Each blessing has its own card in [`blessings/`](blessings/) (rarity, ability, cooldown, scripts, avatar status, known issues, what the owner approved and rejected, open work). The older Oct 27 notes in `shared-memory/blessings/` are superseded.

## How the system works, end to end

```
 player taps Roll ──► RollUI.RollView (client, LOCKED)
                        │ PerformRoll:InvokeServer()
                        ▼
                     KitHandler (server)  ── KIT_POOL weights + pity + luck ──► picks a blessing
                        │  takes 1 Roll, updates pity attributes
                        │  InventoryManager:addKit()  ── saved later by DataManager
                        │  KitManager:setKit() if the new one is rarer than the equipped one
                        │  fires ServerScriptService.RollSpent
                        ▼
                     SOPRollCutsceneServer / SOPBlessingCutsceneServer
                        └─► Legendary+ only: cutscene on that player's screen
 player picks a blessing in the Blessings panel ──► BlessingsGUI.BlessingsView (client)
                        │ SelectKit:FireServer(name)   (refused while InRound)
                        ▼
                     KitHandler ──► KitManager:setKit()  ── sets attribute CurrentKit
 round starts, InRound = true ──► KitManager ──► KitMorph.equip(player, kit)
                        └─ clones ServerStorage.KitRigs.<name>, makes it player.Character,
                           copies StarterCharacterScripts in, keeps tools + health, applies stats
 player presses Q ──► client fires UseKitAbility ──► KitAbilityHandler (generic kinds)
                                                 └─► or the blessing's own <Name>Server script
 round ends, InRound = false ──► KitMorph.unequip ──► normal avatar again
```

### The pieces

| Piece | Where | What it holds |
|---|---|---|
| Catalog | `ReplicatedStorage.BlessingCatalog` | The list of all blessings (name, rarity, description), rarity colours, and the Index milestones (own 6 / 10 / 14 / 17). `Total` = number of entries. The Index, the roll result card text and milestones read it. |
| Roll pool | `ServerScriptService.KitHandler` → `KIT_POOL` and `KIT_RARITIES` | The real odds (weights sum to 100), pity thresholds, luck rules, the `PerformRoll` RemoteFunction, the `SelectKit` RemoteEvent. **Only blessings in `KIT_POOL` can be rolled.** |
| Owned list | `ServerScriptService.InventoryManager` (`kitRarities`) | Who owns what. Saved by `DataManager`. Never write to it outside the roll/grant paths that already exist. |
| Stats | `ServerScriptService.KitManager` → `KitManager.Kits` | Walk speed bonus, jump bonus, mass per blessing. **`setKit` refuses a name that is not in this table.** |
| Ability data | `ReplicatedStorage.KitAbilities` | Name, emoji, cooldown, `kind`, description per blessing. The ability button and HUD read it. |
| Generic abilities | `ServerScriptService.KitAbilityHandler` | Listens to `UseKitAbility`. Runs kinds in its `DISPATCH` table: jump, speed, buff, invis, glide, shield, knock, pull, slow, blink, sloth, judas, raise, grapple, bellyflop. Handles cooldown, refunds on failure, the cast effect (`AbilityFX`). |
| Own ability scripts | `ServerScriptService.<Name>Server` (+ `StarterPlayerScripts.<Name>Client`) | Kinds that are not in `DISPATCH` (bound, lightningcloak, phasewalk, bridge, webswing, capslock, phoenixdive, betrayal, rage, singularity, stasis, waterdash, hotpotato). Each listens to `UseKitAbility` itself and returns unless `KitManager:getKitName(player)` is its blessing. |
| Avatar rig | `ServerStorage.KitRigs.<Name>` | The R6 model the player becomes (see 05-AVATARS.md). |
| Blessings panel | `StarterGui.BlessingsGUI.BlessingsView` | The grid of cards, filter chips, showcase. Has its own `BL_ART` table (card picture per blessing) and a kits list. |
| Index panel | `StarterGui.IndexGUI.IndexView` | The collection book; reads the catalog; own art table. |
| Roll screen | `StarterGui.RollUI.RollView` (**LOCKED**) | Reel, odds popup, result card. Has its own copy of the list for the reel and the odds popup. A blessing missing from it still works (the result shows its name with no picture). |
| Ability button skin | `StarterPlayerScripts.KitAbilitySkin` | Art per blessing on the Q button. |
| Sound + feel | `ReplicatedStorage.SOPKitSoundDefs` (+ `SOPKitSoundFeel`, `AbilityFeel`) | Per-blessing sounds, colour, camera kick. |
| Signature move effects | `StarterPlayerScripts.BlessingSignatureFX` | Client-only look effects for each avatar's signature animation. |
| Other places that list blessings | `ServerScriptService.AbilityFX` (cast colour), `StarterGui.PlayerCard.PlayerCardUi_DarkTech.client.lua` (art), `ReplicatedStorage.BattlePassData` (rewards), `ReplicatedStorage.KitAvatarDefs` (old armour overlay palettes, not used for the new avatars) | |
| Owner test helpers | `ServerScriptService.DevKitGrant` | Gives every blessing and test rolls to the owner's own account only. |

## How to add a new blessing (worked example: "Instinct Test")

"Instinct Test" is an example name. **Only add a blessing when the owner asks for one.** This is the correct way (the step-by-step checklist version is `playbooks/add-a-blessing.md`). Do **not** make a separate script with its own leaderstats or its own random buffs: the game already has a blessing system and a leaderstats folder, and a second one clashes (and a place file with only that script wipes the game).

Before you start: tell the owner, follow every step in 01-SAFETY.md, and ask him two questions, because they change the game for every player: **which rarity**, and **whether it should be rollable** (in `KIT_POOL`) or only granted for testing. Adding a blessing also changes the "own all 17" Index milestone into "own 17 of 18" unless he says otherwise.

Inside the downloaded place file:

1. **Catalog** — `ReplicatedStorage.BlessingCatalog`, add one line to `List` in its rarity group:
   ```lua
   { name = "Instinct Test", rarity = "COMMON", desc = "Test blessing: dash forward and shove anyone in front of you." },
   ```
2. **Stats** — `ServerScriptService.KitManager`, add to `KitManager.Kits` (without this `setKit` refuses it):
   ```lua
   ["Instinct Test"] = {name = "Instinct Test", walkSpeedBonus = 2, jumpPowerBonus = 4, mass = 1.0},
   ```
3. **Owned list** — `ServerScriptService.InventoryManager` `kitRarities`: add `["Instinct Test"] = "COMMON"`. Also `KIT_RARITIES` in `KitHandler`.
4. **Roll pool (only if the owner wants it rollable)** — `KitHandler` `KIT_POOL`. The weights are percentages and each tier's total must stay the same, so **split the tier**, do not add on top. Four Commons share 60: weight 15 each (and change the other three from 20 to 15). If it is test-only, leave `KIT_POOL` alone and grant it to the test account only (for example from `DevKitGrant`, which already only touches the owner's own account).
5. **Ability data** — `ReplicatedStorage.KitAbilities`:
   ```lua
   ["Instinct Test"] = { name = "Instinct Dash", emoji = "🧪", cooldown = 12, kind = "speed", power = 40, duration = 2,
       desc = "Dash forward fast for 2 s." },
   ```
   Using an existing `kind` (here `speed`, run by `KitAbilityHandler`) means no new server code. For a new kind, write a new `ServerScriptService.InstinctTestServer` the same way the others do: wait for `ReplicatedStorage.UseKitAbility`, `if KitManager:getKitName(player) ~= "Instinct Test" then return end`, check `AntiCheat:isSane`, check `InRound` and not `RoundFrozen`, keep your own cooldown, and tell the client with your own RemoteEvent (`InstinctTestEvent`). Use `CombatUtil` for knockback and speed changes so it works on bots and stacks with the speed system, and `KnockTag` so knock-offs are credited.
6. **Cards and art** — add the name to the `BL_ART` table and the kits list in `StarterGui.BlessingsGUI.BlessingsView`, the art table in `IndexGUI.IndexView`, `KitAbilitySkin` and the player card. Use a picture you made and uploaded yourself (never a paid/UGC asset). Until there is one, leave it out; the cards fall back to no picture.
7. **Avatar** — make it with the locked method (05-AVATARS.md) and put the rig at `ServerStorage.KitRigs["Instinct Test"]`, built like the others: R6 parts, `Skin_*` MeshParts, a Humanoid, the `Animate` LocalScript copied from an existing rig. **If there is no rig, `KitMorph.equip` does nothing and the player plays as their normal avatar** — that is safe for a test, so a test blessing can ship without an avatar.
8. **Roll screen** — `RollView` is LOCKED. The new blessing still rolls without touching it (the result card shows the name, no picture, and the odds popup will not list it). Adding it there needs the owner's yes.
9. **Cutscene** — none. Cutscenes are only for Legendary and up, and only after the owner gives a plot.
10. **Words** — every player-facing string says "blessing". Search your new text for "power" and "kit".
11. **Check** — run the safety checklist, then test in a real client: roll or grant it to the test account, equip it in the Blessings panel, start a round, press Q, check the morph (or the normal avatar if no rig), check nothing errors in the client output, check another blessing still works.

## Rules that came from the owner

- Players see "blessing", never "power" or "kit".
- Abilities keep their gameplay numbers unless the owner asks; looks can improve.
- An ability that fails (no target, out of range) refunds its cooldown and says why.
- No equips or rolls in a round (a mid-round morph broke elimination tracking).
- A roll only auto-equips if it is rarer than what you have on.
