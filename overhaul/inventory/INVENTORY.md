# SOP inventory pass (from v1405 snapshot; live-place census blocked by key scope)

Counts: 587 scripts = SSS 141, ReplicatedStorage 127, StarterPlayer 216, StarterGui 75, ServerStorage 22, Workspace 3, ReplicatedFirst 3.

## Flagged: versioned-patch bloat (the big one)
- PillarItems servers x8: PillarItemsNov9Server, PillarItemsNov12Server, PillarItems11AServer, 11B, 11C, 11D, PillarItemsB1Server, PillarExtrasServer (~270KB combined) + PillarItems servers were each an additive "extra items" patch layer.
- ExtraDefs_Nov* in ReplicatedStorage/ItemSystem x12: Nov7, Nov9, Nov10B, Nov11A, Nov11B, Nov11C, Nov11D, Nov12, ExtraDefs_Phase1, ExtraDefs_Roster20, ExtraDefs_OvernightNov15, ExtraDefs_ZZAnimsNov11, ExtraDefs_ZZZFXNov12, ExtraDefs_ZZZOpt123Nov12.
- SOPRoundStartV2 + RoundSystem (two round starters), ClosingPillars + PillarCollapse + PillarMotionNov15 (three pillar systems), SOPWaterDecorRise + WaterTerrain + WaterDeath + WaterImmune (water split 4 ways).
- Monolith: ItemHandler.server.lua is 775KB (largest script in the game by far). CombatItemsServer 96KB, MovementItemsServer 81KB, BotAI 82KB, PhoenixServer 57KB, Roster20Server 56KB.

## Flagged: legacy agent leftovers in ServerStorage
- ZeroScript/Memory.lua (63KB), RobloxScript/Memory.lua (51KB), StarCode/Memory.lua (4.6KB): markdown "project memory" text blobs from previous agents (instidnt/Manus era). Not malicious (verified content: design notes), just clutter; 119KB of dead weight shipped to every server. Safe-delete candidates AFTER backup (already on file).

## Duplicates (checked, mostly legit)
- 7 duplicated basenames. Animate x18 = per-Blessing rig animations (legit). DarkSkin x8 + ButtonAnimator x5 = per-GUI copies (consolidation candidates for UIManager rebuild). Necromancer server vs cutscene variant (watch during BlessingManager rebuild). Memory x3 = legacy blobs above. Shake x2 / bezier x2 in Flight module (minor).

## Remotes
- 63 scripts create RemoteEvents, 5 RemoteFunctions; 40+ distinct handler var names (event/ev/remote/cmd/actEv...) = naming chaos, consolidation target.
- Orphan check (creation vs OnServerEvent/OnServerInvoke cross-ref) started in scan1.json; finish next round.

## Loops
- 66 files with while-true loops; RoundSystem.server.lua and LeaderboardManager each have 2. Leak-check each in bug-hunt overlap (task 8e9b33dd already covers loop leaks; do not duplicate work).

## Blocked (needs live-place Luau execution, key lacks scope)
- Unanchored test parts, invisible collision meshes, leaked listeners in live instance tree, live script list vs snapshot drift (universe updateTime 2026-12-12T02:42Z = changes AFTER the Nov 29 snapshot).
