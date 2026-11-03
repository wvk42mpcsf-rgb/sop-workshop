# The 37 locked scripts

These stay **byte-identical** to the version you build on unless the owner says otherwise. Every publish checks it. The rule that picks them: everything under `StarterGui.ShopGui` and `StarterGui.BattlePassUI`, plus any script outside ServerStorage named one of: DataSaveCore, DataManager, BattlePassData, BattlePassClaimServer, BattlePassXP, BPPreviewSetup, PurchaseHandler, ShopPurchaseHandler, ShopService, ShopCatalog, ShopConfig, ShopProducts, KitAbilityUI, SOPActionHUD, SOPActionHUDCore, WaterDeath, WaterImmune, WaterRisingEffects, WaterSplashEffect, FontEnforcer, RoundSystem, PillarCollapse, CenterLootSpawner, SOPRollCutscene, SOPRollCutsceneServer, RollView, UnderwaterEffect, UnderwaterBubbles.

At v635 (2026-11-02) that is exactly these 37 (source in `INSTINCT/scripts/`):

1. `ReplicatedStorage.BattlePassData` → `INSTINCT/scripts/ReplicatedStorage/BattlePassData.module.lua`
2. `ReplicatedStorage.SOPActionHUDCore` → `INSTINCT/scripts/ReplicatedStorage/SOPActionHUDCore.module.lua`
3. `ReplicatedStorage.ShopConfig` → `INSTINCT/scripts/ReplicatedStorage/ShopConfig.module.lua`
4. `ReplicatedStorage.ShopProducts` → `INSTINCT/scripts/ReplicatedStorage/ShopProducts.module.lua`
5. `ReplicatedStorage.ShopService` → `INSTINCT/scripts/ReplicatedStorage/ShopService.module.lua`
6. `ServerScriptService.BPPreviewSetup` → `INSTINCT/scripts/ServerScriptService/BPPreviewSetup.server.lua`
7. `ServerScriptService.BattlePassClaimServer` → `INSTINCT/scripts/ServerScriptService/BattlePassClaimServer.server.lua`
8. `ServerScriptService.BattlePassXP` → `INSTINCT/scripts/ServerScriptService/BattlePassXP.server.lua`
9. `ServerScriptService.CenterLootSpawner` → `INSTINCT/scripts/ServerScriptService/CenterLootSpawner.server.lua`
10. `ServerScriptService.DataManager` → `INSTINCT/scripts/ServerScriptService/DataManager.server.lua`
11. `ServerScriptService.DataSaveCore` → `INSTINCT/scripts/ServerScriptService/DataSaveCore.module.lua`
12. `ServerScriptService.PillarCollapse` → `INSTINCT/scripts/ServerScriptService/PillarCollapse.server.lua`
13. `ServerScriptService.PurchaseHandler` → `INSTINCT/scripts/ServerScriptService/PurchaseHandler.server.lua`
14. `ServerScriptService.RoundSystem` → `INSTINCT/scripts/ServerScriptService/RoundSystem.server.lua`
15. `ServerScriptService.SOPRollCutsceneServer` → `INSTINCT/scripts/ServerScriptService/SOPRollCutsceneServer.server.lua`
16. `ServerScriptService.ShopCatalog` → `INSTINCT/scripts/ServerScriptService/ShopCatalog.module.lua`
17. `ServerScriptService.ShopPurchaseHandler` → `INSTINCT/scripts/ServerScriptService/ShopPurchaseHandler.server.lua`
18. `ServerScriptService.WaterDeath` → `INSTINCT/scripts/ServerScriptService/WaterDeath.server.lua`
19. `ServerScriptService.WaterImmune` → `INSTINCT/scripts/ServerScriptService/WaterImmune.module.lua`
20. `StarterGui.BattlePassUI.BattlePassView` → `INSTINCT/scripts/StarterGui/BattlePassUI/BattlePassView.client.lua`
21. `StarterGui.BattlePassUI.BuilderV5Legacy` → `INSTINCT/scripts/StarterGui/BattlePassUI/BuilderV5Legacy.client.lua`
22. `StarterGui.BattlePassUI.DarkSkin` → `INSTINCT/scripts/StarterGui/BattlePassUI/DarkSkin.client.lua`
23. `StarterGui.RollUI.RollView` → `INSTINCT/scripts/StarterGui/RollUI/RollView.client.lua`
24. `StarterGui.SOPClientScripts.FontEnforcer` → `INSTINCT/scripts/StarterGui/SOPClientScripts/FontEnforcer.client.lua`
25. `StarterGui.SOPClientScripts.UnderwaterBubbles` → `INSTINCT/scripts/StarterGui/SOPClientScripts/UnderwaterBubbles.client.lua`
26. `StarterGui.SOPClientScripts.UnderwaterEffect` → `INSTINCT/scripts/StarterGui/SOPClientScripts/UnderwaterEffect.client.lua`
27. `StarterGui.SOPClientScripts.WaterRisingEffects` → `INSTINCT/scripts/StarterGui/SOPClientScripts/WaterRisingEffects.client.lua`
28. `StarterGui.SOPClientScripts.WaterSplashEffect` → `INSTINCT/scripts/StarterGui/SOPClientScripts/WaterSplashEffect.client.lua`
29. `StarterGui.ShopGui.ShopController` → `INSTINCT/scripts/StarterGui/ShopGui/ShopController.client.lua`
30. `StarterGui.ShopGui.ShopFX` → `INSTINCT/scripts/StarterGui/ShopGui/ShopFX.module.lua`
31. `StarterGui.ShopGui.ShopHud` → `INSTINCT/scripts/StarterGui/ShopGui/ShopHud.module.lua`
32. `StarterGui.ShopGui.ShopRewardFX` → `INSTINCT/scripts/StarterGui/ShopGui/ShopRewardFX.module.lua`
33. `StarterGui.ShopGui.ShopView` → `INSTINCT/scripts/StarterGui/ShopGui/ShopView.module.lua`
34. `StarterGui.ShopGui.ShopViewLegacy` → `INSTINCT/scripts/StarterGui/ShopGui/ShopViewLegacy.module.lua`
35. `StarterPlayer.StarterPlayerScripts.KitAbilityUI` → `INSTINCT/scripts/StarterPlayer/StarterPlayerScripts/KitAbilityUI.client.lua`
36. `StarterPlayer.StarterPlayerScripts.SOPActionHUD` → `INSTINCT/scripts/StarterPlayer/StarterPlayerScripts/SOPActionHUD.client.lua`
37. `StarterPlayer.StarterPlayerScripts.SOPRollCutscene` → `INSTINCT/scripts/StarterPlayer/StarterPlayerScripts/SOPRollCutscene.client.lua`

If a fix is needed in one of them, describe the bug and the fix to the owner and wait for his yes.
