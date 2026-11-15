# Phase 1 sources to paste into a fresh place

The live game for this handoff is the v1157 export in `6-SOP-v1157-CURSOR-SOURCES.zip` (service paths under `scripts/`). The loose files `8-` through `14-` are the same bytes for the Nov 15 modules. `main`'s `live-v1109/` and `scripts/work/` are older exports and were not edited. The text bundles `15-` through `26-` are the same ZIP with a two-line header; they were left as the pre-change snapshot so this diff stays reviewable.

Apply, on a fresh untouched place, never by publishing this repo:

1. Replace these service scripts with the copies in this directory (same path under `scripts/`).
2. Add `ReplicatedStorage/ItemSystem/ItemPhase1` and `ExtraDefs_Phase1` (new).
3. Add `ServerScriptService/ItemPhase1Boot` (new). It creates `ItemRoster24`, `ItemEconomy`, and `ItemPhase1Tune` (BoolValues, default true) if the place does not already have them.
4. Replace the Nov 15 modules from the loose files, which match these service paths:
   - `8-SOP-v1157-ReplicatedStorage__ItemSystem__ExtraDefs_OvernightNov15.lua`
   - `9-SOP-v1157-ReplicatedStorage__ItemSystem__N15Shared.lua`
   - `11-SOP-v1157-ServerScriptService__LabItemsNov15Server.server.lua`
   - `14-SOP-v1157-StarterPlayer__StarterPlayerScripts__LabItemsNov15Client.client.lua`

Flip a switch off to restore the previous behaviour. `ItemPhase1Tune` is read when `ItemDefs` loads, so flip it before the server starts. Nothing shelved is deleted (`ServerStorage.ShelvedItems_Phase1`, attribute `Phase1Shelved`).

Shockwave and Whale power are halfway from the number the hit already uses. With `KnockFixNov10c` on, that is `OrbPower` / `WhalePower` (default 56), not the old def of 98 / 85. Radius, warn, and the boomerang legs are not behind that switch.

Centre loot is unchanged: touch to claim, uniform among the Tools currently in `ServerStorage.Items`. With the roster switch on, that folder is the 24. It is not hold-to-claim and not Event-only.

Do not run anything inside `1-SOP-DROPTOP-LICENSED-REFERENCE-SOURCES.zip`. See `README-LICENSED-ZIP.txt` inside that archive.
