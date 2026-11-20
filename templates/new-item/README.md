# New item template (Nov 12)

3 files, copy them into the place:
| File | Goes in | Type |
|---|---|---|
| `ExtraDefs_TEMPLATE.module.lua` | ReplicatedStorage.ItemSystem, named `ExtraDefs_<Date>` | ModuleScript |
| `ItemServer_TEMPLATE.server.lua` | ServerScriptService | Script |
| `ItemClient_TEMPLATE.client.lua` | StarterPlayer.StarterPlayerScripts | LocalScript |
Plus a Tool in `ServerStorage.Items` (name = `tool` in the def, attribute `ItemId` = the def id) with an invisible `Handle` and one MeshPart `N12Mesh`.

How it fits together: ItemDefs loads the ExtraDefs module → RoundSystem hands out the Tool → the player uses it → the shared lab-item system calls `Lab.HANDLERS[def.lab.mech]` on the server → the handler pushes through `_G.SOPItemsNov9.hit` → the client plays FX when the server's event arrives.

The working real example of this exact pattern is the Nov 12 batch: `live-v1109/ReplicatedStorage/ItemSystem/ExtraDefs_Nov12.module.lua`, `live-v1109/ServerScriptService/PillarItemsNov12Server.server.lua`, `live-v1109/StarterPlayer/StarterPlayerScripts/PillarItemsNov12Client.client.lua`. If the template and that example disagree, the example is right (it is tested in a real client).
