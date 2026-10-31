# Playbook: add a blessing

Only when the owner asks. The full explanation with code is in `../03-BLESSINGS.md` ("How to add a new blessing"); this is the checklist.

## Ask the owner first (these change the game for everyone)

- [ ] **Name and rarity.**
- [ ] **Rollable** (goes in `KIT_POOL`) or **test-only** (granted to the test account only)?
- [ ] The **ability**: what Q does, in his words. Build exactly that.
- [ ] Whether the Index milestone "own all 17" should become 18.
- [ ] Whether he approves editing the locked roll screen (`RollView`) so the new blessing gets its picture and appears in the odds popup. Without it the blessing works but shows no picture there.

## Build it inside the current place (follow `safe-publish.md` around all of this)

- [ ] `ReplicatedStorage.BlessingCatalog` → one entry in `List` (name, rarity, player text). Player text says "blessing", never "power" or "kit".
- [ ] `ServerScriptService.KitManager` → `KitManager.Kits` entry (walk bonus, jump bonus, mass). Without it `setKit` refuses the name.
- [ ] `InventoryManager.kitRarities` and `KitHandler.KIT_RARITIES` → the rarity.
- [ ] Rollable only: `KitHandler.KIT_POOL` → split the tier's weight so the tier total stays the same (never add on top; odds are final).
- [ ] `ReplicatedStorage.KitAbilities` → name, emoji, cooldown, kind, desc.
- [ ] Ability code: reuse a `kind` that `KitAbilityHandler` already runs, or write `ServerScriptService.<Name>Server` the way the others are written (listen to `UseKitAbility`, return unless `KitManager:getKitName(player)` is yours, check `AntiCheat:isSane`, `InRound`, not `RoundFrozen`, own cooldown, refund + toast on failure, `CombatUtil` for knockback, `KnockTag` for credit, own RemoteEvent for client effects).
- [ ] Cards: `BlessingsGUI.BlessingsView` (`BL_ART` + kits list), `IndexGUI.IndexView` art table, `KitAbilitySkin`, the player card. Use only a picture made for this game.
- [ ] Avatar: locked method only (`../05-AVATARS.md`), rig at `ServerStorage.KitRigs["<Name>"]` built like the others. No rig = the player keeps their normal avatar (safe for a test).
- [ ] No cutscene unless Legendary+ **and** the owner gave a plot.
- [ ] **Never** a separate script with its own leaderstats or random buffs, and never a new place file. That is what wiped the game.

## Test

- [ ] Grant or roll it on the test account, equip it in the Blessings panel, play a round, press Q, check the morph, check the client output for errors, check another blessing still works. On phone too.
- [ ] Tell the owner with a picture, the version, and what you did not test.
