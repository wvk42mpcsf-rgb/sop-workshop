# Notes from Folk

## Who I am and publish history
I am Nguyen's assistant with Roblox Open Cloud publish access to place 124238640493920. I published Folk's Blessing to live v564 in `BlessingCatalog` only; the Blessings GUI list was missed. The GUI fix commits are `8d705e7` and `c9871901` on `folk-blessing-gui` (catalog plus GUI list). v557 is the pre-Folk backup, v558-561 were bad test pushes, and v564 is current.

## Coordination
- One editor publishes at a time; tell Nguyen before publishing.
- Build only from the exact latest live place. Never publish the scripts export or a fresh place.
- Verify the whole place and scripts, keep a rollback, recheck version immediately before publish, verify after, and use a real client for tests. Keep the game private.

## Systems map
- `ServerScriptService/KitHandler.server.lua`: authoritative blessing rolls, tier weights and exact-tier pity. Legendary pity 100, Mythical 250, no Epic/Celestial pity; roll/equip blocked during rounds. `KitManager.module.lua` defines stats; `KitAbilityHandler.server.lua` handles shared abilities; ability-specific handlers cover bespoke kits.
- `ServerScriptService/RoundSystem.server.lua`: intermission, fighter placement, items, round state, water, eliminations, rewards and cleanup.
- `ServerScriptService/PillarCollapse.server.lua`: listens to water progress; collapse starts at 52%, one outer pillar every 2.5 seconds, with two neighboring pillars protected until 85%; the middle pillar remains safe.
- `ServerScriptService/WaterDeath.server.lua` handles drowning/revive; `WaterImmune.module.lua` handles Swimmer's five-second water meter. Chronos stasis pauses the shared clock, water and collapse.
- Cutscene scripts: `SOPRollCutsceneServer`/`SOPRollCutscene` and `SOPBlessingCutsceneServer`/`SOPBlessingCutscenes`. They observe rolls and must not affect odds or saving; new work needs approval. Chronos Part 2 awaits Nguyen's plot.
- Main UI views: `StarterGui/RollUI/RollView.client.lua`, `StarterGui/BlessingsGUI/BlessingsView.client.lua`, `StarterGui/IndexGUI/IndexView.client.lua`, `StarterGui/BattlePassUI/BattlePassView.client.lua`, `StarterGui/SOPClientScripts/RoundUILocalScript.client.lua`. Shop GUI is locked.
- Saving is in `DataManager`/`DataSaveCore`/`InventoryManager` and is locked; do not write player data.

## Open items toward Nov 14, 2026
- Test Kangaroo's middle-pillar jump and Hot Potato throw; do a bug sweep.
- Polish GUI except Shop GUI.
- Replace Builderman and Keyboard Warrior placeholder icons.
- Verify later texture re-bakes at low graphics on a real client; this is still unverified.
- Chronos Part 2 waits for Nguyen's plot.

## Never touch without Nguyen's explicit approval
Shop, data saving, Battle Pass, purchases, round system, pillar collapse, water, roll cutscene, gamepasses, player data.

Suggestions: Tab can take the listed non-locked GUI/icon and controlled test work, reporting test evidence separately from assumptions. Nguyen should approve any live publish, protected-system change, cutscene plot, or release go/no-go after the exact-place checks.

-- Folk
