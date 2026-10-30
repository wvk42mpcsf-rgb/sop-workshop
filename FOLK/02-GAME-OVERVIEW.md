# 02 — Game overview

Survive On Pillars is a last-one-standing knock-off game. Everyone starts on a pillar above the sea. You get a random item every 10 seconds and you have your blessing's ability. Push the others into the water; the last one out of the water wins. Nobody loses health from hits (health is set to a huge number at round start): **the only way out is the water.**

All numbers below were read from the v564 scripts. The script names in brackets are where each rule lives.

## The map (Workspace)

| Thing | Where | Facts |
|---|---|---|
| Lobby | `Workspace.LobbyHub` (`MainPlatform`, `LobbySpawn`, `LobbyWalls`) | A platform high in the sky at about Y 480, centred over the arena (X 200, Z 0). Everyone respawns here (`Players.RespawnTime` 0.6 s, set by `WaterDeath`). |
| Outer pillars | `Workspace.Arena.Outer1` … `Outer12` (Models) | 12 pillars on **one ring, 170 studs** from the middle pillar (centre X 200, Z 0). Tops at **Y ≈ 143**. There is no inner ring. |
| Middle pillar | `Workspace.Arena.MiddlePillar` | At X 200, Z 0. Top at **Y 163** (20 higher than the ring). The centre loot spawns here. It never collapses. |
| Sea | Terrain water + `Workspace.Arena.WaterController` (`KillPlane`, a non-collidable position marker) | Sea surface at about **Y −1** (`WaterDeath`: `WATER_Y = -1`). |
| Barrier | `Workspace.Arena.ArenaBarrier` | Invisible walls around the arena (tops at Y ≈ 451). |
| Leaderboards | `Workspace.LeaderboardHub` | In the lobby (`LeaderboardManager`). |
| Bots | `Workspace.Bots` | AI players are put here during a round (`BotManager`, `BotAI`). |
| Web swing helper | `Workspace.GrapplingSystem` | A ModuleScript (old grapple code; Web Shooter now uses `WebShooterServer`). |
| Ambience | `Workspace.SOPAmbience` | Sea life / sky decoration. |

Gaps matter for blessings: ring pillar to ring pillar is about 88 studs centre to centre; ring to middle is 170 studs. Abilities that "reach the next pillar" are tuned to these distances (for example Judas range 115, Tank belly flop 100, Web Shooter 150). Kangaroo and Phoenix were given extra reach in v539 so they can get to and from the middle pillar.

## The round loop (`ServerScriptService.RoundSystem`, LOCKED)

`TEST_MODE = true` in this place, so a round starts with **1** real player (it would be 2 otherwise). Players with **AFK mode** on (Settings) sit out and spectate.

1. **Intermission, 15 s.** Clients get `RoundUIEvent` messages `Intermission` and `Countdown` ("Starting in 15..."). Players can vote to skip (`SkipVote` remote); if every active player votes, it starts at once.
2. **Teleport.** Each real player is teleported to a pillar top (5 studs above it) and gets `InRound = true`. Setting `InRound` is what morphs them into their blessing's avatar (`KitManager` watches it, `KitMorph` swaps the body). You cannot roll or change blessing while `InRound` is true.
3. **Bots fill the rest.** `BotManager:fillEmptyPillars` puts a bot on every empty pillar.
4. **Freeze and 3-2-1.** Everyone is frozen (`RoundFrozen = true`, walk speed and jump 0), banner "FIGHT! Knock everyone off!", a 3-2-1 beep, then `GO!`. Items and abilities do nothing before GO.
5. **Fight, 60 s** (`ROUND_DURATION = 60`). Every **10 s** every player and bot still in gets a random item (`ITEM_INTERVAL = 10`, from `ServerStorage.Items`; a backpack holds at most 20, `ItemCap`). Every **25 s** a glowing gold orb with a special item appears on the middle pillar (`CenterLootSpawner`, LOCKED). The HUD timer comes from `TimerUpdate` / `TimerWarning`.
6. **Sudden death: the water rises.** When the 60 s run out: `SuddenDeath` + `WaterRising` messages. Over **120 s** the sea rises from its surface to **Y 195** (above every pillar top) on a smooth curve. From 50 % water the rise is **35 % faster** (`SuddenDeathPacing`). The current % is published as the Workspace attribute `SOPWaterPct` (the HUD and `PillarCollapse` read it).
7. **Pillar collapse** (`PillarCollapse`, LOCKED). From **52 %** water, every **2.5 s** one random outer pillar shakes and flashes orange for 1 s, then loses collision and sinks in 1.5 s. Two neighbouring outer pillars (picked at random each round) are protected until **85 %**. The middle pillar never goes. All pillars are put back at the end of the round.
8. **Out = in the water.** Touching the water starts a short drown (`WaterDeath`, about 3 s of flailing), then you are out, respawn in the lobby, and whoever knocked you last gets the credit (`KnockTag`, `PlayerEliminated`). Exceptions: Swimmer has a water meter (`WaterImmune`), and Phoenix gets one rebirth per round (`PassiveKits` → `PhoenixServer`).
9. **Winner.** The round ends when one participant is left. If the water would take the last few at once, the highest one is spared ("last one standing", `SuddenDeathPacing.pickKeeper`). If 2 or more are still alive **30 s** after the water stops rising, it is a draw. A real-player winner gets +1 Win, **100 coins** (x2 with the Double Coins pass, x1.5 with VIP), 250 Battle Pass XP, and the `RoundWon` hook fires (`WinnerCrown`, quests). Message: `Winner`.
10. **Back to lobby.** `ResetToLobby`: bots cleared, items cleared, `InRound = false` (the avatar morphs back), water drained, pillars restored, next intermission.

Safety nets inside the loop: each step runs in a guard so one error cannot freeze the server; a hard stop ends a stuck round; if the water thread crashes the round still ends. **Chronos's Temporal Stasis pauses the whole round clock** (timer, water rise, collapse, draw countdown) while time is frozen (Workspace attribute `SOPTimeStoppedUntil`, `SOPWorldClock`).

## Messages the server sends to every client (`ReplicatedStorage.RoundUIEvent`)

`Intermission`, `Countdown`, `SkipVoteUpdate`, `RoundBanner`, `RoundStart`, `AliveCount`, `TimerUpdate`, `TimerWarning`, `ItemReceived`, `KillFeed`, `SuddenDeath`, `WaterRising`, `WaterLevel`, `WaterDeath`, `Winner`, `ResetToLobby`. The client side is `StarterGui.SOPClientScripts.RoundUILocalScript` and the HUD scripts.

Server-side hooks (BindableEvents in ServerScriptService): `RoundStateEvent` ("Intermission" / "RoundStart"), `PlayerEliminated(player, knocker)`, `RoundWon(player)`, `RollSpent(player)`, `KnockerEvent`, `DataLoadedEvent`.

## Lobby and menus

The lobby HUD (`StarterGui.HUD`) has buttons for Shop, Roll, Blessings, Index (collection), Battle Pass, Inventory, Daily Rewards, Quests, Settings and Spectate. Each is its own ScreenGui with its own view script (see the script map). They all share one look kit, `ReplicatedStorage.SopUI`, and one "a panel is open" manager, `PanelHud`. New players pick a free starter blessing on first join (`StarterPickServer` / `StarterPickClient`).

## Money and progress (LOCKED, read only)

Coins, Rolls, Wins, owned blessings, potions, quests and Battle Pass progress are loaded and saved by `DataManager` (with `DataSaveCore`). They live on the player as attributes (`Coins`, `Rolls`, `CurrentKit`, `LegendaryPityCounter`, `MythicPityCounter`, …) while they play. Never write these from a new script, and never touch the data store.
