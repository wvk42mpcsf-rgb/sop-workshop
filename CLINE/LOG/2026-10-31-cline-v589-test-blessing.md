# v589 — "Cline Test" blessing (test-only) — 2026-10-31

Owner asked in the SOP chat: *"in the blessings, make a new blessing called 'Cline Test' I js wanna
see what you can do"*. Treated as an explicit yes for that one change.

- **Base**: v588 (probed by number; the highest that existed at the time), downloaded and verified
  before editing — 1,362 scripts / 17 rigs / 374 textured in rigs / 544 total textured.
- **Published**: **v589**, 2026-10-31 18:57 UTC. Re-downloaded by number: **byte-identical** to the
  candidate. Universe read back as **PRIVATE**.

## What changed (5 scripts, 5 backups)

| Script | Change |
|---|---|
| `ServerScriptService.KitManager` | `["Cline Test"] = {name, walkSpeedBonus 2, jumpPowerBonus 4, mass 1.0}` in `KitManager.Kits` — without this `setKit` refuses the name |
| `ReplicatedStorage.KitAbilities` | `["Cline Test"] = { name = "Cline Pulse", emoji = "🧪", cooldown = 8, kind = "knock", radius = 16, power = 70, desc = … }` — `kind = "knock"` is an **existing** dispatched ability (`KitAbilityHandler.doKnock`), so **no new ability script** was written |
| `ServerScriptService.KitHandler` | `KIT_RARITIES["Cline Test"] = "Common"` (auto-equip rarity rank + display fallback) |
| `ServerScriptService.InventoryManager` | `kitRarities["Cline Test"] = "COMMON"` |
| `StarterGui.BlessingsGUI.BlessingsView` | one card in the panel's kits list, in the same shape as the other 17 |

Pre-edit copies of all five are in `ServerStorage.SOPv589_Removed` (disabled).

**Deliberately NOT touched** — same shape as the proven `Gritz Test` test blessing in v568:

- **not in `KIT_POOL`** → it cannot be rolled, and the final odds/pity are untouched;
- **not in `BlessingCatalog`** → it does not appear in the Index, the odds popup or the roll screen,
  and the "own all 17" milestone still counts 17;
- **no avatar rig** → `KitMorph.equip` is a no-op for it, so the player keeps their normal avatar
  (the playbook says this is the safe way to ship a test blessing);
- **no cutscene**, no locked script touched, no player data touched.

## How the owner sees it

`DevKitGrant` grants every kit in `KitManager.Kits` to the dev account every 3 s, so the moment the
owner joins: **Blessings panel → "Cline Test" card → Equip → play a round → Q**. Q fires a
Cline Pulse: everyone within 16 studs is shoved away (`doKnock`, power 70, 8 s cooldown), with
`KnockTag` credit so it can actually eliminate someone.

## Checks run before publishing

`verify-place` on candidate vs base: bytes +31,661, scripts 1,362 → **1,367** (+5 backups only),
rigs 17 → 17, textured mesh 544 → **544**, rigs-textured 110 → **110**, decals 9, beams 20 —
nothing stripped. Full source diff: exactly the 5 scripts above, nothing else. All 1,367 scripts
compile clean with `@lune/luau` (0 failures, base included). Secret scan clean. Player-facing text
says "blessing".

## Not checked

No real-client join (this sandbox cannot run the Roblox client), so the ability has not been played
yet. Rollback = publish v588 again (`pre-v588` file kept).
