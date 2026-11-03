# INSTINCT/scripts — read-only code export (v567)

The source of every script in the live test place **v567** (downloaded 2026-10-30; the scripts are byte-identical to v557 and v564), one file per script. The folder path is the instance path (`ServerScriptService/KitHandler.server.lua` is `game.ServerScriptService.KitHandler`). A script that has child scripts has both a file and a folder with the same name.

- `.server.lua` = Script, `.client.lua` = LocalScript, `.module.lua` = ModuleScript.
- `MANIFEST.csv` lists every file with its class, whether it is enabled, its size and its instance path.
- Included: everything outside ServerStorage (372 scripts), plus the 17 avatar `Animate` scripts in `ServerStorage/KitRigs`, the R6 template, the redeem-code list and three old note modules (394 files). **Left out:** the ~870 disabled rollback copies in `ServerStorage.SOPv…_Removed` folders (old versions, not running code).
- Redacted: the owner's name and account name, user ids in tester/admin lists (replaced with `0`), a test account name, the universe id in one comment, the redeem code name in `ShopCodes`. Everything else is exactly as in the place, including asset ids.
- The `SOPBlessingCutscenes/*Data*` modules are large baked image data, not logic.
- Start with `../04-SCRIPT-MAP.md` to find the script you need.

**This is for reading.** Changing a file here changes nothing in the game. To change the game, follow `../playbooks/safe-publish.md` and edit the live place file. Before you change a script, take its current source from the live place (this export may be behind by then). Redacted values are restored automatically because you edit the place, not these files.
