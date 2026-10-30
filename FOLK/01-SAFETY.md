# 01 — Start here: safety

## How Roblox publishing works (the one fact behind every rule)

A place publish uploads a **whole place file** and makes it the new version of the place. There is no merge and no "add my part". Whatever is in the file you upload is the entire game from that second on: the map, every script, every GUI, every avatar.

- Upload a file that only has your new script → the game is now only your script.
- Upload a copy from yesterday → today's work is gone for every player.
- Upload a baseplate → the game is a baseplate.

Old versions are kept by Roblox, so a mistake can be undone by publishing the last good version again, but every player who joins in between gets the broken game, and the next editor may build on your broken version without noticing.

## The safe way to make any change (do every step, every time)

1. **Say you are starting.** Tell the owner you are about to edit and publish, so the other editor (Tab) can pause. Only one editor publishes at a time. If the owner says someone is testing, wait.
2. **Find the exact highest version number.** Ask the asset download API for version N, N+1, N+2 … until it answers "not found". The last one that exists is the live version. Do **not** trust the "latest" link: on 2026-10-29 it kept serving version 552 while 555 was live.
3. **Download that exact version by number** and keep the file as your backup (`pre-vNNN.rbxl`).
4. **Check what you downloaded is the real game** (see the checklist below). If it is not, stop and tell the owner; someone may already have broken it.
5. **Make your change inside that downloaded file.** Open it (in Studio or with a script), add or change only what you need, save it as a new file. Never start from an empty place, a template or an old copy.
6. **Check your output file** with the same checklist. Compare it with the download: same services, same script count (plus whatever you added), size within a few hundred KB of the download.
7. **Re-check the version number right before you publish.** If it moved since step 2, someone else published: throw your file away and start again from step 2 on the new version.
8. **Publish.**
9. **Download the new version by number and check it again** with the checklist, and check the game is still **PRIVATE**.
10. **Tell the owner** what changed, the new version number, and how to roll back (the version you started from).

## The "is this the real game?" checklist

A real SOP place file, as of v564:

| Check | Real game | Broken examples seen |
|---|---|---|
| File size | about **31 MB** (31,480,633 bytes for v564) | 1,192 bytes; 1,742 bytes; and 1,192 bytes padded with zeros to 12, 20, 40 and 50 MB |
| Scripts (all LuaSourceContainers) | **1,263** (372 outside ServerStorage) | 1 |
| Workspace | `Arena` (12 `Outer` pillars + `MiddlePillar` + `WaterController` + `ArenaBarrier`), `LobbyHub`, `LeaderboardHub`, `Bots`, `GrapplingSystem`, `SOPAmbience`, Terrain with water | a single `Baseplate` |
| ServerScriptService | 83 scripts incl. `RoundSystem`, `KitHandler`, `DataManager`, `ItemHandler` | empty |
| ReplicatedStorage | 65 scripts incl. `BlessingCatalog`, `KitAbilities`, `SopUI`, `ShopConfig` | empty |
| StarterGui | `HUD`, `ShopGui`, `RollUI`, `BlessingsGUI`, `IndexGUI`, `BattlePassUI`, `SettingsGUI`, … | empty |
| ServerStorage | `KitRigs` with **17** rigs (one per blessing), `Items`, many `SOPv…_Removed` backup folders | empty |

**File size alone is not proof.** Versions 558–561 were a 1 KB place padded with zero bytes to look like 12–50 MB. Always count the scripts and look at the services.

## Never touch these (locked)

Do not edit, move, rename, disable or "clean up" any of these, even for a small fix. If you find a bug in one, describe it to the owner and wait for a yes on that exact change.

- **Shop**: `StarterGui.ShopGui` and its scripts, `ReplicatedStorage.ShopConfig`, `ShopService`, `ShopProducts`, `ServerScriptService.ShopPurchaseHandler`, `ShopCatalog`, `PurchaseHandler`. Keep the Shop UI **exactly** as it is.
- **Data saving**: `ServerScriptService.DataSaveCore`, `DataManager`, `InventoryManager` (it is what DataManager saves), `ServerUtil` money helpers. Never write to the data store yourself.
- **Battle Pass**: `BattlePassData`, `BattlePassXP`, `BattlePassClaimServer`, `BPPreviewSetup`, `StarterGui.BattlePassUI`.
- **Purchases / game passes / developer products**: anything that prompts or processes a Robux purchase.
- **Round flow**: `ServerScriptService.RoundSystem`, `SuddenDeathPacing`, `PillarCollapse`.
- **Water**: `WaterDeath`, `WaterImmune`, the client `WaterFX` / `WaterSurfaceFX`, and the `Arena.WaterController`.
- **Centre loot**: `CenterLootSpawner`.
- **Fonts**: `StarterGui.SOPClientScripts.FontEnforcer`.
- **Ability HUD**: `KitAbilityUI`, `SOPActionHUD`, `SOPActionHUDCore`.
- **Roll cutscenes and the roll screen**: `SOPRollCutscene`, `SOPRollCutsceneServer`, `StarterGui.RollUI.RollView`. (The newer `SOPBlessingCutscenes` / `SOPBlessingCutsceneServer` are only changed with the owner's OK for a specific cutscene.)

## Never do these

- Never touch **player data** (no data store reads or writes, no resetting anyone's rolls, coins or blessings, no "test" grants to real players).
- Never make the game **public** or change any universe or place setting.
- Never add **UGC or paid assets**, free models from strangers, or anything that charges Robux.
- Never add a second `leaderstats` folder or a parallel system for something the game already has (blessings, coins, rolls). Add inside the existing system.
- Never delete the `SOPv…_Removed` folders in ServerStorage: they are the rollback copies.
- Never publish while the owner says someone is testing.
- Never put API keys, cookies or passwords in the place, in scripts, or in this repo.

## When you are not sure

Ask the owner before you publish. A question costs a minute; a wrong publish costs the whole game.
