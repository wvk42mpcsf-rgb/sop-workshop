# Standalone: pop/tint cumulative v3 (UNPUBLISHED, UNTESTED in Roblox)
Separate from the 9-Source cumulative candidate. Not combined with it, and it touches ItemHandler too, so the two ItemHandler files conflict. Read MANIFEST.md first (original manifest from the earlier worker; it names the five candidate files s3/a1/c_all/v2/lab, which are here under their instance names).
- ServerScriptService.ItemHandler.lua = s3.lua, ReplicatedStorage.ItemSystem.AimCore.lua = a1.lua, StarterPlayer.StarterPlayerScripts.ItemClient.lua = c_all.lua, ServerScriptService.ItemsV2Server.lua = v2.lua, ServerScriptService.LabItemsServer.lua = lab.lua.
- `*.patch` are the diffs against v721. Checks: t2, t10, t11, inst2, comp2, pc, push_audit (.luau) and the *_evidence.txt files, place_hashes.txt, touched_scripts.txt.
- Scope is melee reach tint plus a small item-confirmed +knockback pop, not the full item revamp.
- Left out: the 384-file `base/` dump, baseline copies, and the portrait prototype. Rebuild baselines from the live place.
