# Paste the roster of 20 into a place

The live game for this handoff is the v1157 export. These steps add the 20-item roster on top of that place. Do this in Roblox Studio on a copy of the place. Do not publish from this repo, and do not merge this branch until you have playtested it.

Do not run anything inside `1-SOP-DROPTOP-LICENSED-REFERENCE-SOURCES.zip`.

## 1. Scripts to add or replace

In `ReplicatedStorage.ItemSystem`, these are ModuleScripts. Replace the two that Phase 1 already added, and add the rest. The name of the ModuleScript is the file name without `.lua`.

| Studio path | Source file | New or replace |
| --- | --- | --- |
| `ReplicatedStorage.ItemSystem.ItemPhase1` | `scripts/ReplicatedStorage/ItemSystem/ItemPhase1.lua` | replace |
| `ReplicatedStorage.ItemSystem.ExtraDefs_Phase1` | `scripts/ReplicatedStorage/ItemSystem/ExtraDefs_Phase1.lua` | keep, already from Phase 1 |
| `ReplicatedStorage.ItemSystem.ItemRoster20` | `scripts/ReplicatedStorage/ItemSystem/ItemRoster20.lua` | new |
| `ReplicatedStorage.ItemSystem.ItemVFXData` | `scripts/ReplicatedStorage/ItemSystem/ItemVFXData.lua` | new |
| `ReplicatedStorage.ItemSystem.ItemAssets` | `scripts/ReplicatedStorage/ItemSystem/ItemAssets.lua` | new |
| `ReplicatedStorage.ItemSystem.ItemVFX` | `scripts/ReplicatedStorage/ItemSystem/ItemVFX.lua` | new |
| `ReplicatedStorage.ItemSystem.ExtraDefs_Roster20` | `scripts/ReplicatedStorage/ItemSystem/ExtraDefs_Roster20.lua` | new |

`ExtraDefs_Roster20` has to sort after `ExtraDefs_Phase1` and `ExtraDefs_OvernightNov15`. The `ExtraDefs_` prefix plus the name `Roster20` does that. Leave the Overnight Nov 15 module in place. It owns the animation aliases (`N15Slam` and the rest) and the old handlers this roster still calls.

In `ServerScriptService`:

| Studio path | Source file | Class |
| --- | --- | --- |
| `ItemPhase1Boot` | `scripts/ServerScriptService/ItemPhase1Boot.server.lua` | Script (replace the Phase 1 one) |
| `Roster20Tools` | `scripts/ServerScriptService/Roster20Tools.lua` | ModuleScript |
| `Roster20Server` | `scripts/ServerScriptService/Roster20Server.server.lua` | Script |

In `StarterPlayer.StarterPlayerScripts`:

| Studio path | Source file | Class |
| --- | --- | --- |
| `Roster20Client` | `scripts/StarterPlayer/StarterPlayerScripts/Roster20Client.client.lua` | LocalScript |

Leave the Nov 15 server and client scripts in the place. Bonk Hammer, Rocket Dash, Snap Trap, and Meteor Strike still run through those handlers. The new client wraps their generic neon pop and draws the roster effect instead.

## 2. What you should see on play

`ItemPhase1Boot` creates three BoolValues in `ReplicatedStorage` if they are missing, all defaulting to true:

- `ItemRoster24` — on: only the 20 tools stay in `ServerStorage.Items`. Every other tool moves to `ServerStorage.ShelvedItems_Phase1` and gets the attribute `Phase1Shelved`. Off: the 20 park on that shelf and the previous tools come back. The switch name is still `ItemRoster24` from Phase 1. The roster it gates is the 20.
- `ItemEconomy` — on: the role bag (two knocks, one move, one control, one guard, one flex). Flex is an event 15% of the time. Off: the old uniform draw among whatever is in the folder.
- `ItemPhase1Tune` — on: Shockwave, Whale, and Boomerang keep their halfway numbers, and Leaf Blower stays Rare, even while those tools are shelved. Read when `ItemDefs` loads, so flip it before the server starts. Geyser Whistle cooldown parity (2.0 s) is always on.

Snap Trap and Ice Wall keep their names and are rebuilt on boot, because the old model and the new one share a name. Everything else that leaves the pool is moved, not deleted. The place file on disk does not change until you save the running place. The boot script rebuilds the 20 every server start if the saved tool is not tagged `Roster20`.

Centre loot is still the locked orb: touch to claim, 15 seconds, not hold-to-claim. `Roster20Loot` rewrites the tool the orb already spawned. While `ItemRoster24` is on, that rewrite is a weighted draw (Common 10, Rare 5, Epic 2, Legendary 1) among the roster tools in `ServerStorage.Items`. The locked spawner file is not replaced.

What each item does, the controls, the numbers, and how it meets the ten VFX rules is in `ITEMS.md` at the repo root.

## 3. Meshes start empty on purpose

`ItemAssets` has `meshId`, `textureId`, `MeshId`, and `TextureId`, all `""`, for every tool. An empty id means the server builds a chunky Part model: several flat colors and one Neon accent. There is no orbit ring welded to the tool and no black Highlight. The FBX is Z-up, 1 unit tall, centred on the ground, with -Y forward. Slugs are in `art/ai/README.md`.

The real meshes are the FBX files in `art/export/`. Previews are in `art/previews/`. `art/previews/contact-sheet.png` shows all 20, and `art/previews/comparison-heroes.png` puts Bonk Hammer beside a hammer, Punch Glove Gun beside a toy gun, and Thunder Staff beside a crystal sword, on the same dark blue ground. Each FBX is one smooth bevelled mesh with weighted normals and no inverted-hull outline. Upload it as a single-sided MeshPart.

When you are ready to use them:

1. Upload each `art/export/*.fbx` through Studio’s asset manager (or as a MeshPart).
2. Open `ItemAssets` and paste the mesh asset id into `BY_TOOL["Item Name"].MeshId` (or `meshId`). Paste a texture id into `TextureId` if the upload has one. Vertex colors are already on the mesh (`Col`). The tool builder turns Z-up, -Y forward into Roblox Y-up, -Z forward.
3. Stop and start the server. `Roster20Tools` rebuilds a tool when its `R20Mesh` attribute does not match the id in `ItemAssets`.

Until those ids are filled in, the procedural parts are the live look. SFX and animations are the existing keys (`Whoosh`, `Boom`, `N15Slam`, and the rest). This paste does not upload audio or animation clips. The client draws a thin accent ring outside the item, and a subtle accent Highlight only while the tool is in the world.

## 4. Sanity check

In the server output you should see a line from `Roster20Server` that it is ready, and a line from the boot script about the shelf. Equip any item: a thin Neon ring should orbit outside it, not cover it. Click: a mesh effect should snap in, flash, and shrink. Meteor shows a warning circle for about 1.2 seconds before the hit. A tool sitting in the world gets a soft accent Highlight; that highlight goes away once someone equips it.
