# ItemSystem split plan (authored Sat Dec 12 ~04:10 ET, R8)

Source: ServerScriptService/ItemHandler.server.lua - 16,587 lines, 775KB, one script.
Structure finding: it is NOT one big data table. It is chronological batch strata
(version comments v111 batch E ... v120 batch I1), each layer adding per-item helpers
on top of a shared Core (rotate/newCache, lines 84-103) and shared state tables.

## Module map (target: 8 modules under ItemSystem/)

| Module | Owns | Source lines (approx) |
|---|---|---|
| ItemCore.lua | rotate, caches, swing/lastUse state, service refs | 60-330 |
| ItemCombat.lua | CombatUtil pieces, push/knockback, ownHazards | 2405-3100 |
| ItemProjectiles.lua | projectile defs, SLAM_FOOT, thrown-land | 881-1093, 2980-3032 |
| ItemPlaced.lua | placed items (Bear Trap, TNT, cloud, decoy, cannon, trampoline), placed table + removePlaced | 2495-2590, 3977-4064, 4368-4424 |
| ItemStatusFX.lua | freeze, honey, rewind/trail, fear, bees, shell, ghost | 4294-4424, 4658-4772, 4773-4800, 4899+ |
| ItemRide.lua | balloons, pogo, rocket, carpet, kite, grapples | 3977-4064, 4426-4600, 4801-4898, 1093-1250 |
| ItemTargeting.lua | "target" items (Swapper), ground helpers | 2371-2404, 4601-4632 |
| ItemRegistry.lua | item defs as DATA incl. the 12 ExtraDefs_Nov* patch files folded in | new; defs extracted from batches |

## Extraction order (each step verified before the next)
1. ItemRegistry.lua - pure data, lowest risk. Fold ExtraDefs_Nov1..Nov12 patch files
   (12 files, patch bloat from inventory) into the base defs; delete nothing until
   the folded table diffs equal against the live concatenation.
2. ItemStatusFX.lua - pilot extraction, done as a ModuleScript with dependency
   injection (deps.fxEvent, deps.CombatUtil, deps.placed/removePlaced) because the
   helpers read monolith-level globals. Callers keep ItemHandler.freezeOn etc. as
   thin shims so nothing breaks mid-port.
3. ItemPlaced.lua, ItemProjectiles.lua, ItemRide.lua, ItemTargeting.lua, ItemCombat.lua.
4. ItemCore.lua last (everything imports it).

## Rules carried from the standing brief
- Verbatim code moves, no "improvements" while splitting: behavior-preserving only.
- Every moved block gets its backup verified (SHA) before the original is touched.
- Client-facing remotes and event payloads unchanged.
- ExtraDefs folding is the only place content changes, and only as data equality.

## Status
- R8: plan written; ItemStatusFX pilot drafted (rebuild/src/ItemStatusFX.lua).
- R9: finish ItemStatusFX + ItemRegistry data fold (diff-verified).
