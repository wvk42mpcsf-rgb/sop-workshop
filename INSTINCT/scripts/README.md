# INSTINCT/scripts — read-only code export (v635)

The source of every script in the live test place **v635** (synced 2026-11-02, 9:40 PM ET), one file per script. The folder path is the instance path (`ServerScriptService/KitHandler.server.lua` is `game.ServerScriptService.KitHandler`). A script that has child scripts has both a file and a folder with the same name.

- `.server.lua` = Script, `.client.lua` = LocalScript, `.module.lua` = ModuleScript.
- `MANIFEST.csv` lists every file with its class, whether it is enabled, its size and its instance path.
- Included: everything outside ServerStorage (388 scripts), plus the 17 avatar `Animate` scripts in `ServerStorage/KitRigs`, the R6 template, the redeem-code list and three old note modules (410 files). **Left out:** the disabled rollback/archive copies in `ServerStorage` (`SOPv…_Removed`, `SOPRemoved_…` and similar folders: old versions, not running code).
- **Every file matches v635.** Files that had not changed since the v564/v567 export keep their old header line ("live v564"): their source is still identical in v635. Files changed or added since then say "live v635" in their header.
- **New since the v567 export (16):** `ReplicatedStorage.IndexQuests`, `ReplicatedStorage.ItemSystem.AimCrosshair`, `ReplicatedStorage.ItemSystem.ExtraDefs_Combat`, `ReplicatedStorage.ItemSystem.ExtraDefs_Movement`, `ReplicatedStorage.ItemSystem.ItemVFX`, `ReplicatedStorage.ItemSystem.ItemVFXNew`, `ReplicatedStorage.ItemSystem.MovementCore`, `ReplicatedStorage.ShopStyle`, `ServerScriptService.CombatItemsServer`, `ServerScriptService.IndexQuestHandler`, `ServerScriptService.MovementItemsServer`, `ServerScriptService.SOPTestItemGiver`, `StarterPlayer.StarterPlayerScripts.CombatItemsClient`, `StarterPlayer.StarterPlayerScripts.ItemVFXBoost`, `StarterPlayer.StarterPlayerScripts.MovementItemsClient`, `StarterPlayer.StarterPlayerScripts.OvnSmokeSeeThrough`.
- Redacted: the owner's name and account name, user ids in tester/admin lists (replaced with `0`), the test account name, the universe id and the test place id, one old game pass id, the redeem code name in `ShopCodes`, and helper names in a few comments. Earlier AI editors' names in code comments are written as "Instinct". Everything else is exactly as in the place, including asset ids.
- The `SOPBlessingCutscenes/*Data*` modules are large baked image data, not logic.
- The 37 locked scripts are listed in `../../docs/LOCKED-SCRIPTS.md`.
- Start with `../04-SCRIPT-MAP.md` to find the script you need (written at v567; the files above are new since).

**This is for reading.** Changing a file here changes nothing in the game. To change the game, follow `../playbooks/safe-publish.md` and edit the live place file. Before you change a script, take its current source from the latest published version (this export may be behind by then). Redacted values are restored automatically because you edit the place, not these files.
