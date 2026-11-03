# 04 — Script map (v567)

> **2026-11-02:** this map was written at v567. The code in `scripts/` is now synced to **v635**; the 16 scripts added since v567 (new items, movement/combat items, aiming, Index quests, the test-only item giver) are listed in `scripts/README.md`. The 37 locked scripts: `../docs/LOCKED-SCRIPTS.md`.

Every script in the live test place **v567**, outside the ServerStorage archive. 372 scripts here; 1,263 in the whole place (the other 891 sit in ServerStorage: 17 rig `Animate` scripts in `KitRigs`, a few templates, and the rest are disabled rollback copies in `SOPv…_Removed` folders — never edit or delete those).

- **🔒 = LOCKED.** Never edit (see 01-SAFETY.md).
- **off** = the script is Disabled in the place.
- "Remotes" = RemoteEvents / RemoteFunctions / BindableEvents the script creates or mentions by name (found by reading the source; a script may also talk through module calls).
- Source of each script: `INSTINCT/scripts/<instance path>.lua` (`.server.lua` = Script, `.client.lua` = LocalScript, `.module.lua` = ModuleScript).

## Remotes at a glance

| Remote | Type | Created by | Used by |
|---|---|---|---|
| `AddPotion` | BindableFunction | PotionManager | BattlePassClaimServer, DailyRewardManager, DataManager |
| `BattlePassClaim` | RemoteEvent | (in the place file) | BattlePassClaimServer, BattlePassView, BuilderV5Legacy |
| `BellyFlopCast` | RemoteEvent | KitAbilityHandler | Animate, BellyFlopFeel, TankAim |
| `BellyFlopImpact` | RemoteEvent | KitAbilityHandler | BellyFlopFeel |
| `BotChatEvent` | BindableEvent | BotChat | RoundSystem |
| `BotChatMessage` | RemoteEvent | BotChat | BotChatClient |
| `BotEliminated` | BindableEvent | Necromancer | RoundSystem |
| `BotUseItem` | BindableFunction | ItemHandler | BotAI |
| `BuildermanEvent` | RemoteEvent | BuildermanServer | BlessingSignatureFX, BuildermanClient |
| `CameraReset` | RemoteEvent | (in the place file) |  |
| `ClaimDailyQuest` | RemoteEvent | (in the place file) | DailyQuestManager, QuestsView |
| `ClaimDailyReward` | RemoteEvent | DailyRewardManager | DailyRewardHandler, DailyView |
| `ClaimDailyRoll` | RemoteEvent | KitHandler |  |
| `ClaimIndexMilestone` | RemoteEvent | IndexMilestoneHandler | IndexView |
| `ClientErrorReport` | RemoteEvent | ClientErrorLog | ClientErrorReporter |
| `DailyQuestUpdate` | RemoteEvent | (in the place file) | DailyQuestManager, QuestsView |
| `DataLoadedEvent` | BindableEvent | (in the place file) | DailyQuestManager, DataManager, IndexMilestoneHandler, PotionManager |
| `DataSaveNow` | BindableEvent | DataManager | BattlePassClaimServer, CodesServer, LeaderboardManager, LikeForRewardServer, StarterPickServer |
| `DataSaveSync` | BindableFunction | DataManager | LeaderboardManager |
| `FlashEvent` | RemoteEvent | FlashServer | BlessingSignatureFX, FlashClient |
| `GrappleStart` | RemoteEvent | KitAbilityHandler | KitAbilityUI, SOPKitSoundFeel |
| `HotPotatoFX` | RemoteEvent | HotPotatoServer | HotPotatoFX |
| `HudSeen` | RemoteEvent | HudSeenServer | HudSkin |
| `InfinitySingularity` | RemoteEvent | InfinitySingularityServer | InfinitySingularity |
| `InfinitySingularityFX` | RemoteEvent | InfinitySingularityServer | InfinitySingularity |
| `InventoryUpdate` | RemoteEvent | (in the place file) | BlessingsView, HudSkin, IndexView, InventoryManager, InventoryRequestHandler |
| `InviteRewards` | RemoteEvent | InviteRewards | RewardsView |
| `ItemAction` | RemoteEvent | (in the place file) | ItemClient, ItemHandler, LabItemsClient |
| `ItemCooldown` | RemoteEvent | (in the place file) | BackpackUI, ItemHandler, ItemsV2Client, LabItemsClient, LabItemsServer |
| `ItemFX` | RemoteEvent | (in the place file) | ItemClient, ItemHandler, ItemsV2Client, ItemsV2Server, LabItemsServer, RevampFX |
| `ItemUsed` | RemoteEvent | (in the place file) | ItemHandler, ItemUsedEffects |
| `ItemsV2Event` | RemoteEvent | ItemsV2Server | ItemsV2Client, RoundUILocalScript |
| `JudasEvent` | RemoteEvent | JudasServer | BlessingSignatureFX, JudasClient |
| `KangarooEvent` | RemoteEvent | KangarooServer | KangarooClient |
| `KeyboardWarriorEvent` | RemoteEvent | KeyboardWarriorServer | BlessingSignatureFX, KeyboardWarriorClient |
| `KitMorphCamera` | RemoteEvent | KitMorph | KitMorphCamera |
| `KnockerEvent` | BindableEvent | (in the place file) |  |
| `LabItemsFX` | RemoteEvent | LabItemsServer | LabItemsClient |
| `OpenPlayerCard` | BindableEvent | lua | IndexView |
| `PerformRoll` | RemoteFunction | KitHandler | RollView |
| `PhantomEvent` | RemoteEvent | PhantomServer | PhantomClient |
| `PhoenixEvent` | RemoteEvent | PhoenixServer | BlessingSignatureFX, PhoenixClient |
| `PhoenixRevive` | BindableFunction | PassiveKits | RoundSystem, WaterDeath |
| `PlayerEliminated` | BindableEvent | (in the place file) | BattlePassXP, CoinHandler, DailyQuestManager, RoundSystem, SpectatorHandler, StatsTracker |
| `PotionUpdate` | RemoteEvent | (in the place file) | ItemsView, PotionManager, PotionsClient |
| `PurchaseTrail` | RemoteEvent | (in the place file) | PurchaseHandler |
| `RaiseSkeleton` | BindableFunction | Necromancer | KitAbilityHandler |
| `RedeemCode` | RemoteFunction | CodesServer | ShopService |
| `RequestInventory` | RemoteEvent | (in the place file) | BlessingsView, HudSkin, IndexView, InventoryRequestHandler |
| `RollSpent` | BindableEvent | (in the place file) | DailyQuestManager, KitHandler, LeaderboardManager, SOPBlessingCutsceneServer, SOPRollCutsceneServer |
| `RoundStateEvent` | BindableEvent | RoundSystem | BuildermanServer, CenterLootSpawner, ItemHandler, KnockTag, Necromancer, PassiveKits, PillarCollapse, SpectatorHandler, SprintServer |
| `RoundUIEvent` | RemoteEvent | (in the place file) | CameraShake, CelebrationParticles, CenterPopupV2, DeathMarker, ItemCap, ItemPickupEffects, KillCam, KnockoffFX, LobbyHUDVisibility, OwnPillarMarker, PanelHud, PillarCrumbling, PurchaseHandler, RoundPodium, RoundPopupSkin, RoundSystem, RoundUILocalScript, SOPAfterFlood, SOPBlessingCutscenes, SOPRollC |
| `RoundWon` | BindableEvent | (in the place file) | BattlePassXP, DailyQuestManager, RoundSystem, WinnerCrown |
| `SOPBlessingCutscene` | RemoteEvent | SOPBlessingCutsceneServer | CS2D, Chronos, SOPBlessingCutscenes |
| `SOPBlessingRolled` | BindableEvent | SOPBlessingCutsceneServer | SOPRollCutsceneServer |
| `SOPMeterItemAction` | RemoteEvent | MeterItemServer | MeterItemClient |
| `SOPRollCutscene` | RemoteEvent | SOPRollCutsceneServer | SOPBlessingCutsceneServer, SOPBlessingCutscenes, SOPRollCutscene |
| `SelectKit` | RemoteEvent | KitHandler | BattlePassView, BlessingsView |
| `SettingsUpdate` | RemoteEvent | RoundSystem | DataManager, SettingsController |
| `ShopPurchase` | RemoteEvent | (in the place file) | ShopPurchaseHandler, ShopService |
| `ShopRewardGranted` | RemoteEvent | (in the place file) | LeaderboardManager, ShopService |
| `SkipVote` | RemoteEvent | (in the place file) | RoundSystem, RoundUILocalScript |
| `SlothFX` | RemoteEvent | KitAbilityHandler | SlothYawnFX |
| `SpectateEvent` | RemoteEvent | (in the place file) | SpectatorHandler |
| `SpectateFocusEvent` | RemoteEvent | SpectateFocus | RoundPodium, SpectateController |
| `SpendRoll` | RemoteEvent | KitHandler |  |
| `StarterPick` | RemoteFunction | StarterPickServer | StarterPickClient |
| `SwimmerDashEvent` | RemoteEvent | SwimmerDashServer | SwimmerDashClient |
| `TemporalStasis` | RemoteEvent | TemporalStasisServer | TemporalStasis |
| `TemporalStasisFX` | RemoteEvent | TemporalStasisServer | TemporalStasis |
| `UseKitAbility` | RemoteEvent | KitAbilityHandler | BerserkerRageServer, BuildermanServer, FlashServer, HotPotatoServer, InfinitySingularity, InfinitySingularityServer, JudasServer, KangarooServer, KeyboardWarriorServer, KitAbilityUI, PhantomServer, PhoenixServer, SOPActionHUD, SOPKitSoundFeel, SwimmerDashServer, TankAim, TemporalStasisServer, WebSho |
| `UsePotion` | RemoteEvent | (in the place file) | ItemsView, PotionManager, PotionsClient |
| `WebShooterEvent` | RemoteEvent | WebShooterServer | BlessingSignatureFX, WebShooterClient |

## ReplicatedFirst

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `SOPLoadingScreen` | LocalScript | The game's own loading screen, redesigned after the owner's phone test of v293 |  |

## ReplicatedStorage

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `TemporalStasisConfig` | Module | Chronos stasis numbers and timings. |  |
| `InfinitySingularityConfig` | Module | The numbers + pure logic of INFINITY's Q blessing, |  |
| `StarterPickLayout` | Module | The cards' words and the picker's layout math for StarterPickClient |  |
| `SOPKitSoundDefs` | Module | Per-kit SOUND + FEEL data for all 17 blessings |  |
| `SOPAudio` | Module |  |  |
| `SOPAmmoCore` | Module |  |  |
| `SOPMeterItem` | Module |  |  |
| `SOPActionHUDCore` 🔒 | Module |  |  |
| `SOPSprint` | Module | Shared sprint numbers. |  |
| `SOPIcons` | Module |  |  |
| `SopUI` | Module | The shared UI kit (the Shop look) used by every panel: colours, fonts, frames, buttons, art. |  |
| `PanelHud` | Module | The ONE shared "a big panel is open" HUD manager for every panel in the | uses `RoundUIEvent` |
| `ShopService` 🔒 | Module | The shop's CLIENT wiring, with no visuals in it | uses `RedeemCode`, `ShopPurchase`, `ShopRewardGranted` |
| `ShopConfig` 🔒 | Module | THE one config file for the shop (Robux ids, prices, catalog, art) |  |
| `DeviceProfile` | Module | Detects phone / tablet / PC and gives layout sizes. |  |
| `Net` | Module | Small shared networking helper. |  |
| `BlessingCatalog` | Module | Single list of all blessings (name, rarity, description), rarity colours, Index milestones. |  |
| `KitAvatarBuilder` | Module | Welds themed armor onto a normal R6 character (overlay, never replaces) |  |
| `KitAvatarDefs` | Module | Old armour-overlay palettes per blessing (not used by the new avatars). |  |
| `KitAbilities` | Module | Ability data per blessing: name, emoji, cooldown, kind, numbers, description. |  |
| `BattlePassData` 🔒 | Module | Battle Pass tiers and rewards. Never touch. |  |
| `GameUI` | Module | Shared UI helpers (older). |  |
| `ShopProducts` 🔒 | Module | Alias kept for older scripts (LeaderboardManager, DataManager, RollUI, ...). Edit ReplicatedStorage.ShopConfig instead |  |
| `SoundManager` | Module | Handles all music and SFX playback |  |
| `Vide` | Module | A vendored UI library (older panels). |  |
| `CandyTheme` | Module | Single source of truth for the game's UI design system |  |
| `ItemSystem.AimIndicators` | Module | Draws an item's aim indicator from its data (AimCore.indicatorFor) - the look |  |
| `ItemSystem.AimCamera` | Module | The look filter that runs right after Roblox's own camera every frame while you aim |  |
| `ItemSystem.AimCore` | Module | The shared brain of the aiming system (pure maths + the tuning table) |  |
| `ItemSystem.ItemFeel` | Module |  |  |
| `ItemSystem.HookshotFX` | Module | The Hookshot's client-side look + feel. Look only: the server (ItemHandler) decides every hit, |  |
| `ItemSystem.LabFX` | Module | Client-side juice for the lab |  |
| `ItemSystem.AimInput` | Module | How TOUCH and GAMEPAD players draw and fire the charge / throw items |  |
| `ItemSystem.ItemAnims` | Module | Plays the item animations (uploaded R6 + R15 versions, ids in ItemDefs.Anims) on a Humanoid |  |
| `ItemSystem.ProjectileFX` | Module | Draws projectiles on every client along the shared Ballistics path. The server decides hits |  |
| `ItemSystem.AimController` | Module | The ONE BedWars-style aiming system every ranged / throwable item shares |  |
| `ItemSystem.Ballistics` | Module | The ONE projectile path every ranged item uses, shared by the server |  |
| `ItemSystem.ItemDefs` | Module | The 14-item roster of night/ITEMS-REBUILD.md. the owner: "DELETE EVERY ITEM |  |
| `SopUI.FX` | Module | SopUI.FX  ShopGui.ShopFX copied for every panel; pillPulse ring optional |  |
| `Vide.values` | Module |  |  |
| `Vide.untrack` | Module |  |  |
| `Vide.timeout` | Module |  |  |
| `Vide.switch` | Module |  |  |
| `Vide.spring` | Module |  |  |
| `Vide.source` | Module |  |  |
| `Vide.show` | Module |  |  |
| `Vide.root` | Module |  |  |
| `Vide.read` | Module |  |  |
| `Vide.mount` | Module |  |  |
| `Vide.lib` | Module |  |  |
| `Vide.indexes` | Module |  |  |
| `Vide.implicit_effect` | Module |  |  |
| `Vide.graph` | Module |  |  |
| `Vide.flags` | Module |  |  |
| `Vide.effect` | Module |  |  |
| `Vide.derive` | Module |  |  |
| `Vide.defaults` | Module |  |  |
| `Vide.create` | Module |  |  |
| `Vide.context` | Module |  |  |
| `Vide.cleanup` | Module |  |  |
| `Vide.changed` | Module |  |  |
| `Vide.branch` | Module |  |  |
| `Vide.batch` | Module |  |  |
| `Vide.apply` | Module |  |  |
| `Vide.action` | Module |  |  |

## ServerScriptService

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `SOPBlessingCutsceneServer` | Script | The server half of the LEGENDARY / MYTHICAL / CELESTIAL blessing | creates `SOPBlessingCutscene`, `SOPBlessingRolled`; uses `RollSpent`, `SOPRollCutscene` |
| `SOPRollCutsceneServer` 🔒 | Script | The server half of the blessing DRAW CUTSCENE ( | creates `SOPRollCutscene`; uses `RollSpent`, `SOPBlessingRolled` |
| `PhantomServer` | Script | PHANTOM's blessing "Phase Walk" (replaces the plain 3 s invisibility) | creates `PhantomEvent`; uses `UseKitAbility` |
| `KangarooServer` | Script | KANGAROO's blessing "Kangaroo Bound" (replaces Super Jump) | creates `KangarooEvent`; uses `UseKitAbility` |
| `KeyboardWarriorServer` | Script | KEYBOARD WARRIOR's blessing "CAPS LOCK | creates `KeyboardWarriorEvent`; uses `UseKitAbility` |
| `BuildermanServer` | Script | BUILDERMAN's blessing "Bridge Builder | creates `BuildermanEvent`; uses `RoundStateEvent`, `UseKitAbility` |
| `WebShooterServer` | Script | WEB SHOOTER's blessing "Web Swing" (replaces v478 "Web Zip") | creates `WebShooterEvent`; uses `UseKitAbility` |
| `FlashServer` | Script | FLASH's blessing "Lightning Cloak | creates `FlashEvent`; uses `UseKitAbility` |
| `JudasServer` | Script | JUDAS's blessing "Thirty Pieces | creates `JudasEvent`; uses `UseKitAbility` |
| `PhoenixServer` | Script | PHOENIX's blessing | creates `PhoenixEvent`; uses `UseKitAbility` |
| `SwimmerDashServer` | Script | SWIMMER's blessing "Water Dash | creates `SwimmerDashEvent`; uses `UseKitAbility` |
| `BerserkerRageServer` | Script | BERSERKER's blessing "Rage | uses `UseKitAbility` |
| `HotPotatoServer` | Script | HOT POTATO's blessing "Bomb Pass" (a helper directive #3: Bomb Maniac, ticking bomb, | creates `HotPotatoFX`; uses `UseKitAbility` |
| `PillarCollapse` 🔒 | Script | From 52 % water, sinks a random outer pillar every 2.5 s (2 protected until 85 %), middle never; restores at round end. | uses `RoundStateEvent` |
| `SuddenDeathPacing` 🔒 | Module | Endgame numbers + pure functions: water speed-up, collapse timing, protected pair, last-one-standing keeper. |  |
| `SOPWorldClock` | Module | Time that stops during Chronos stasis (task/Debris wrappers used by abilities and the round). |  |
| `TemporalStasisServer` | Script | Chronos's Temporal Stasis: hourglass to the sky, everyone else frozen 7 s, round clock paused. | creates `TemporalStasis`, `TemporalStasisFX`; uses `UseKitAbility` |
| `InfinitySingularityServer` | Script | INFINITY's Q blessing "HOLLOW SINGULARITY", server side | creates `InfinitySingularity`, `InfinitySingularityFX`; uses `UseKitAbility` |
| `SOPCosmeticToggles` | Script | SERVER, LOOKS ONLY. One switch per cosmetic added on |  |
| `SpectateFocus` | Script |  | creates `SpectateFocusEvent` |
| `StarterPickServer` | Script | The owner: "first players basically get to choose between 3 kits Flash, Kangaroo | creates `StarterPick`; uses `DataSaveNow` |
| `LabItemsR4Server` | Script | Three more lab weapons in the SAME framework as the six |  |
| `LabItemsServer` | Script |  | creates `LabItemsFX`; uses `ItemCooldown`, `ItemFX` |
| `HudSeenServer` | Script | Remembers what a player has LOOKED AT, so the lobby HUD's "!" on Blessings / Items | creates `HudSeen` |
| `ItemsV2Server` | Script | The 14-item rebuild (night/ITEMS-REBUILD.md) | creates `ItemsV2Event`; uses `ItemFX` |
| `MeterItemServer` | Script |  | creates `SOPMeterItemAction` |
| `BPPreviewSetup` 🔒 | Script | The battle pass shows the REAL Seraph morph in a ViewportFrame |  |
| `BattlePassXP` 🔒 | Script | Battle pass XP for PLAYING (BATTLE-PASS-SPEC S3) | uses `PlayerEliminated`, `RoundWon` |
| `SprintServer` | Script | Server-validated sprint for Survive On Pillars | uses `RoundStateEvent` |
| `ClientErrorLogBoot` | Script | Tab v196: starts the client error log (ClientErrorLog keeps the buffer) |  |
| `ClientErrorLog` | Module | Keeps the last 200 client script errors players' devices reported (ClientErrorReport) | creates `ClientErrorReport` |
| `BotChat` | Module | Bots type like real kids — rarely, short, lowercase, sometimes typos — and their | creates `BotChatEvent`, `BotChatMessage` |
| `BotAvatars` | Module | Every bot gets a different, human-looking avatar, new each round |  |
| `BotNames` | Module | Bot usernames that read like real Roblox users |  |
| `BotBackpack` | Module | A bot's "Backpack". Players keep unequipped items in Player.Backpack (not in |  |
| `ItemCap` | Module | A fighter holds at most MAX items | uses `RoundUIEvent` |
| `AbilityFX` | Script | Look-only cast effect + sound when an ability fires (colour per blessing). | creates `Cast` |
| `InviteRewards` | Script | The "Free Rolls!" panel's server | creates `InviteRewards` |
| `CombatUtil` | Module | Shared knockback / speed-modifier helpers (work on players and bots). |  |
| `DataSaveCore` 🔒 | Module | Low-level safe save helper used by DataManager. Never touch. |  |
| `GlobalLuckService` | Module | The SERVER side of Global 2x Luck |  |
| `CodesServer` | Script | RemoteFunction ReplicatedStorage.RedeemCode(code) -> { ok  bool, msg  string } | creates `RedeemCode`; uses `DataSaveNow` |
| `GlobalLuck` | Script | Starts ServerScriptService.GlobalLuckService, which owns the world-wide |  |
| `KitMorph` | Module | Swaps the player into ServerStorage.KitRigs.<name> (and back), keeps tools and health, copies StarterCharacterScripts, camera lift. | creates `KitMorphCamera` |
| `IndexMilestoneHandler` | Script | Grants collection milestone rewards (server-authoritative) | creates `ClaimIndexMilestone`; uses `DataLoadedEvent` |
| `BadgeManager` | Module | Server-authoritative Roblox badge awards for milestones |  |
| `KnockTag` | Module | Remembers who last knocked whom (for KO credit). | uses `RoundStateEvent` |
| `Necromancer` | Script | Necromancer: skeletons rise, leap across gaps and hunt; charges per death. | creates `BotEliminated`, `RaiseSkeleton`; uses `RoundStateEvent` |
| `PassiveKits` | Script | Phoenix once-a-round rebirth when falling (PhoenixRevive BindableFunction). | creates `PhoenixRevive`; uses `RoundStateEvent` |
| `AirWalk` | Module | Keyboard Warrior's passive air-walk |  |
| `WaterImmune` 🔒 | Module | Swimmer water meter (survive in water for a while). |  |
| `DevKitGrant` | Script | Gives every blessing and test rolls to the owner's own developer account only. |  |
| `KitAbilityHandler` | Script | Q ability dispatcher: listens to UseKitAbility, runs the generic kinds (jump, speed, buff, invis, glide, shield, knock, pull, slow, blink, sloth, judas, raise, grapple, bellyflop), cooldowns and refunds. | creates `BellyFlopCast`, `BellyFlopImpact`, `GrappleStart`, `SlothFX`, `UseKitAbility`; uses `RaiseSkeleton` |
| `ShopPurchaseHandler` 🔒 | Script | Shop purchases (Robux). Never touch. | uses `ShopPurchase` |
| `ShopCatalog` 🔒 | Module |  |  |
| `StatsTracker` | Script |  | uses `PlayerEliminated` |
| `ServerUtil` | Module | Helpers to add coins, wins, attributes safely. |  |
| `AntiCheat` | Module | isSane / rateLimit checks used by every remote handler. |  |
| `TimeTracker` | Script |  |  |
| `BattlePassClaimServer` 🔒 | Script |  | uses `AddPotion`, `BattlePassClaim`, `DataSaveNow` |
| `VisualPolish` | Script off |  |  |
| `DailyRewardManager` | Script |  | creates `ClaimDailyReward`; uses `AddPotion` |
| `BotManager` | Module | Creates bots on every empty pillar, names and looks, clears them after the round. |  |
| `BotAI` | Module | Bot brains: move, jump gaps, use items, push players. | uses `BotUseItem` |
| `LeaderboardManager` | Script | Tracks Most Rolls, Most Wins, Most Robux Spent | uses `DataSaveNow`, `DataSaveSync`, `RollSpent`, `ShopRewardGranted` |
| `DataManager` 🔒 | Script | Loads and saves all player data (coins, rolls, owned blessings, potions, quests, battle pass, settings). Never touch. | creates `DataSaveNow`, `DataSaveSync`; uses `AddPotion`, `DataLoadedEvent`, `SettingsUpdate` |
| `PotionManager` | Script |  | creates `AddPotion`; uses `DataLoadedEvent`, `PotionUpdate`, `UsePotion` |
| `DailyQuestManager` | Script |  | uses `ClaimDailyQuest`, `DailyQuestUpdate`, `DataLoadedEvent`, `PlayerEliminated`, `RollSpent`, `RoundWon` |
| `InventoryRequestHandler` | Script | Sends player's unlocked kits when client requests | uses `InventoryUpdate`, `RequestInventory` |
| `InventoryManager` 🔒 | Module | Owned blessings and items per player (what DataManager saves); addKit/hasKit. | uses `InventoryUpdate` |
| `LikeForRewardServer` | Script off | The Free Rolls panel never showed its LikeFrame since v48. Re-enable only with a server-verifiable condition | uses `DataSaveNow` |
| `WinnerCrown` | Script |  | uses `RoundWon` |
| `Leaderstats` | Script | Creates the one leaderstats folder. Do not add another. |  |
| `WaterDeath` 🔒 | Script | Sea at Y −1: drown after ~3 s in the water, swim speed and float band, respawn in lobby, Phoenix revive hook. | uses `PhoenixRevive`, `RoundUIEvent` |
| `RoundSystem` 🔒 | Script | The round loop: intermission + skip vote, teleport to pillars, bots, 3-2-1 freeze, 60 s fight, items every 10 s, water rise, drown checks, winner/draw, rewards, reset to lobby. | creates `RoundStateEvent`, `SettingsUpdate`; uses `BotChatEvent`, `BotEliminated`, `PhoenixRevive`, `PlayerEliminated`, `RoundUIEvent`, `RoundWon`, `SkipVote` |
| `KitHandler` | Script | Rolling: KIT_POOL weights, pity (Legendary 100, Mythic 250), luck passes/potions, PerformRoll RemoteFunction, SelectKit equip remote, legacy daily roll. | creates `ClaimDailyRoll`, `PerformRoll`, `SelectKit`, `SpendRoll`; uses `RollSpent` |
| `KitManager` | Module | Blessing stats table (KitManager.Kits), setKit/getKitName, applies walk/jump/mass, morphs on InRound via KitMorph. |  |
| `ItemHandler` | Script | The item system server (all item tools: use, effects, hits, cooldowns). Very large (~730 KB). | creates `BotUseItem`; uses `ItemAction`, `ItemCooldown`, `ItemFX`, `ItemUsed`, `RoundStateEvent` |
| `CenterLootSpawner` 🔒 | Script | Every 25 s in a round, a gold orb with a special item on the middle pillar; touch to take it. | uses `RoundStateEvent` |
| `PurchaseHandler` 🔒 | Script off | SHOP PURCHASE HANDLER | uses `PurchaseTrail`, `RoundUIEvent` |
| `CoinHandler` | Script | COIN SYSTEM | uses `PlayerEliminated` |
| `SpectatorHandler` | Script off | SPECTATOR SERVER HANDLER (FIXED) | uses `PlayerEliminated`, `RoundStateEvent`, `SpectateEvent` |
| `StarterPickServer.StarterPickCore` | Module | The pure rules behind the first-join starter blessing pick. No services here, |  |

## StarterPlayer.StarterPlayerScripts

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `SwimmerDashGui` | LocalScript |  |  |
| `BlessingSignatureFX` | LocalScript | Client effects for each avatar signature move. | uses `BuildermanEvent`, `FlashEvent`, `JudasEvent`, `KeyboardWarriorEvent`, `PhoenixEvent`, `WebShooterEvent` |
| `SOPBlessingCutscenes` | LocalScript | Cutscene engine for the other Legendary+ blessings; one ModuleScript per scene under it. | uses `RoundUIEvent`, `SOPBlessingCutscene`, `SOPRollCutscene` |
| `SOPRollCutscene` 🔒 | LocalScript | Infinity roll cutscene (client). LOCKED. | uses `RoundUIEvent`, `SOPRollCutscene` |
| `SOPRoundPlates` | LocalScript | LOOK ONLY |  |
| `HotPotatoHUD` | LocalScript | Looks only, read-only (no remotes) |  |
| `SwimmerSwimFX` | LocalScript |  |  |
| `SlothYawnFX` | LocalScript | The Sloth's YAWN wave, drawn on every screen so it rolls | uses `SlothFX` |
| `SOPDarkPlates` | LocalScript | LOOK ONLY. "visually improve UIs |  |
| `PhantomClient` | LocalScript | Looks only for PHANTOM's "Phase Walk" (PhantomServer does everything) | uses `PhantomEvent` |
| `KangarooClient` | LocalScript | Kangaroo's own side of "Kangaroo Bound" (KangarooServer) | uses `KangarooEvent` |
| `HotPotatoFX` | LocalScript | The Hot Potato blast's screen shake + orange flash for players close by | uses `HotPotatoFX` |
| `KeyboardWarriorClient` | LocalScript | Keyboard Warrior's own side of "CAPS LOCK" (KeyboardWarriorServer) | uses `KeyboardWarriorEvent` |
| `BuildermanClient` | LocalScript | Builderman's own side of "Bridge Builder" (BuildermanServer): sends where his camera | uses `BuildermanEvent` |
| `WebShooterClient` | LocalScript | Web Shooter's own side of "Web Swing" (WebShooterServer) | uses `WebShooterEvent` |
| `FlashClient` | LocalScript | Flash's own side of her blessing (FlashServer) | uses `FlashEvent` |
| `JudasClient` | LocalScript | Judas's own side of "Betrayal" (JudasServer) | uses `JudasEvent` |
| `PhoenixClient` | LocalScript | The Phoenix's own side of "Phoenix Dive" (PhoenixServer) | uses `PhoenixEvent` |
| `SOPLeaderboard` | LocalScript | The People / Wins / Coins board starts COLLAPSED |  |
| `SwimmerDashClient` | LocalScript | The Swimmer's own side of her "Water Dash" blessing (SwimmerDashServer) | uses `SwimmerDashEvent` |
| `HotPotatoClient` | LocalScript | The "you have the bomb" banner for Hot Potato's Bomb Pass blessing |  |
| `KangarooLookPreload` | LocalScript |  |  |
| `TemporalStasis` | LocalScript | Hourglass on his back spins and bursts (it no longer leaves his back; the sky hourglass rises out of it), plus his idle hover bob and | uses `RoundUIEvent`, `TemporalStasis`, `TemporalStasisFX` |
| `InfinitySingularity` | LocalScript |  | uses `InfinitySingularity`, `InfinitySingularityFX`, `UseKitAbility` |
| `TankAim` | LocalScript | HOLD TO AIM the Tank's Belly Flop ("he should be able to aim it with | uses `BellyFlopCast`, `UseKitAbility` |
| `BellyFlopFeel` | LocalScript | The camera shake when a Tank's BELLY FLOP hits the ground near you (the owner, Oct 19 | uses `BellyFlopCast`, `BellyFlopImpact` |
| `SeraphSkirtSway` | LocalScript | Seraph's skirt is two pieces - the back/sides (Skin_Skirt, fixed to the torso) and a front |  |
| `SOPAfterFlood` | LocalScript | CLIENT ONLY, LOOKS ONLY: a rainbow after the flood | uses `RoundUIEvent` |
| `SOPSeaLife` | LocalScript | CLIENT ONLY, LOOKS ONLY: ambient life around the arena | uses `RoundUIEvent` |
| `RoundPodium` | LocalScript | Your own in-world YOU tag over the DRAW pill, the ROUND STARTING card over the title). While this result screen (DRAW or podium) is | uses `RoundUIEvent`, `SpectateFocusEvent` |
| `OwnPillarMarker` | LocalScript | Attribute SOPResultScreen is true (RoundPodium sets it while the DRAW screen / podium is up) the tag stays hidden; back after | uses `RoundUIEvent` |
| `ChatPlacement` | LocalScript | Look-only LocalScript |  |
| `StarterPickClient` | LocalScript | The first-join "Pick your first blessing!" screen + the one-time first-round line | uses `StarterPick` |
| `SOPPerfGuard` | LocalScript | Keeps particles cheap on low-end phones. Client only, no gameplay |  |
| `SOPKitSoundFeel` | LocalScript | CLIENT-ONLY sound + feel for all 17 kits | uses `GrappleStart`, `UseKitAbility` |
| `SOPAudioExtras` | LocalScript | CLIENT presentation only |  |
| `SOPAudioDirector` | LocalScript |  |  |
| `LabItemsR4Client` | LocalScript | The client side of the 3 round-4 lab weapons |  |
| `RevampFX` | LocalScript | Tab items lab, ITEM REVAMP package | uses `ItemFX` |
| `ItemJuice` | LocalScript | One shared "you got LAUNCHED" layer for EVERY item hit in the game |  |
| `LabItemsClient` | LocalScript |  | uses `ItemAction`, `ItemCooldown`, `LabItemsFX` |
| `WaterSurfaceFX` 🔒 | LocalScript | SOP Test v313 : CALMER WATER. the owner: "improve the water, it's too much rn". The surface was a |  |
| `ImpactFX` | LocalScript | CLIENT ONLY, VISUALS ONLY: nothing here touches knockback, hits, damage, |  |
| `CenterPopupV2` | LocalScript | FULL redesign of the round's centre popups | uses `RoundUIEvent` |
| `WinScreenV2` | LocalScript | Draws + round-over show a grey empty-state box where the reward cards sit (the lone "NO REWARDS" line looked broken on plain white) | uses `RoundUIEvent` |
| `ItemsV2Client` | LocalScript |  | uses `ItemCooldown`, `ItemFX`, `ItemsV2Event` |
| `MeterItemClient` | LocalScript |  | uses `SOPMeterItemAction` |
| `SOPActionHUD` 🔒 | LocalScript | Action HUD (ability + items + sprint buttons). LOCKED. | uses `UseKitAbility` |
| `SprintClient` | LocalScript |  |  |
| `KnockoffFX` | LocalScript |  | uses `RoundUIEvent` |
| `KillCam` | LocalScript | CLIENT ONLY, LOOK ONLY | uses `RoundUIEvent` |
| `SOPv215_AmbientAudio` | LocalScript | Quiet looping ocean ambience + occasional distant seagulls. Visual/gameplay untouched |  |
| `WaterFX` 🔒 | LocalScript | SOP Test v313 : CALMER WATER (the owner: "improve the water, it's too much rn"). Same realistic | uses `RoundUIEvent` |
| `ClientErrorReporter` | LocalScript | Sends this device's script errors to the server so they can be read later | uses `ClientErrorReport` |
| `ItemClient` | LocalScript | Item system client (aiming, effects). Very large. | uses `ItemAction`, `ItemFX` |
| `SeraphWingFlap` | LocalScript | Slow idle angel-wing motion for every Seraph morph this client can see |  |
| `BotChatClient` | LocalScript | Shows a bot's chat line like a player's — "Name: message" in the chat | uses `BotChatMessage` |
| `HudFeel` | LocalScript | V252 . LOOK-ONLY |  |
| `AbilityFeel` | LocalScript | Super Jump): every TextLabel here now starts with Text  "" (Roblox's default text is "Label"). Look only |  |
| `BarrierProximity` | LocalScript | Out-of-bounds barrier warning, CLIENT VISUALS ONLY |  |
| `KitAbilitySkin` | LocalScript | Art on the ability button per blessing. |  |
| `RoundPopupSkin` | LocalScript | RoundUI's popups in the shop's look. LOOK-ONLY, simple | uses `RoundUIEvent` |
| `RoundUISkin` | LocalScript | The round banner, timer and players-left in the shop's look. LOOK-ONLY, simple |  |
| `DeviceLayout` | LocalScript |  |  |
| `KitMorphCamera` | LocalScript | Re-points the camera when the server swaps our character into a kit morph | uses `KitMorphCamera` |
| `KitAbilityUI` 🔒 | LocalScript | The Q / BLESSING button and cooldown. LOCKED. | uses `GrappleStart`, `UseKitAbility` |
| `SOPBlessingCutscenes.SeraphData2` | Module | Keyframe data for the Seraph 2D cutscene (CS2D player; LZ4+base64, part 2/2) |  |
| `SOPBlessingCutscenes.SeraphData1` | Module | Keyframe data for the Seraph 2D cutscene (CS2D player; LZ4+base64, part 1/2) |  |
| `SOPBlessingCutscenes.PhoenixData2` | Module | Keyframe data for the Phoenix 2D cutscene (CS2D player; LZ4+base64, part 2/2) |  |
| `SOPBlessingCutscenes.PhoenixData1` | Module | Keyframe data for the Phoenix 2D cutscene (CS2D player; LZ4+base64, part 1/2) |  |
| `SOPBlessingCutscenes.NecromancerData1` | Module | Keyframe data for the Necromancer 2D cutscene (CS2D player; LZ4+base64, part 1/1) |  |
| `SOPBlessingCutscenes.BerserkerData1` | Module | Keyframe data for the Berserker 2D cutscene (CS2D player; LZ4+base64, part 1/1) |  |
| `SOPBlessingCutscenes.KeyboardWarriorData1` | Module | Keyframe data for the KeyboardWarrior 2D cutscene (CS2D player; LZ4+base64, part 1/1) |  |
| `SOPBlessingCutscenes.JudasData2` | Module | Keyframe data for the Judas 2D cutscene (CS2D player; LZ4+base64, part 2/2) |  |
| `SOPBlessingCutscenes.JudasData1` | Module | Keyframe data for the Judas 2D cutscene (CS2D player; LZ4+base64, part 1/2) |  |
| `SOPBlessingCutscenes.CS2D` | Module |  | uses `SOPBlessingCutscene` |
| `SOPBlessingCutscenes.ChronosData5` | Module | Part 5 of the Chronos part-1 cutscene draw list (LZ4+base64), read by the Chronos module |  |
| `SOPBlessingCutscenes.ChronosData4` | Module | Part 4 of the Chronos part-1 cutscene draw list (LZ4+base64), read by the Chronos module |  |
| `SOPBlessingCutscenes.ChronosData3` | Module | Part 3 of the Chronos part-1 cutscene draw list (LZ4+base64), read by the Chronos module |  |
| `SOPBlessingCutscenes.ChronosData2` | Module | Part 2 of the Chronos part-1 cutscene draw list (LZ4+base64), read by the Chronos module |  |
| `SOPBlessingCutscenes.ChronosData1` | Module | Part 1 of the Chronos part-1 cutscene draw list (LZ4+base64), read by the Chronos module |  |
| `SOPBlessingCutscenes.Chronos` | Module | Video's own frames, the hourglass frame outline drawn (it was an empty sprite in v486), brighter rain + hourglass sand, lighter text backing, | uses `SOPBlessingCutscene` |
| `SOPBlessingCutscenes.Seraph` | Module | , SOP Test : roll cutscene replayed by the generic CS2D player (sibling ModuleScript) |  |
| `SOPBlessingCutscenes.Necromancer` | Module | , SOP Test : roll cutscene replayed by the generic CS2D player (sibling ModuleScript) |  |
| `SOPBlessingCutscenes.Berserker` | Module | , SOP Test : roll cutscene replayed by the generic CS2D player (sibling ModuleScript) |  |
| `SOPBlessingCutscenes.Phoenix` | Module | , SOP Test : roll cutscene replayed by the generic CS2D player (sibling ModuleScript) |  |
| `SOPBlessingCutscenes.KeyboardWarrior` | Module | , SOP Test : roll cutscene replayed by the generic CS2D player (sibling ModuleScript) |  |
| `SOPBlessingCutscenes.Judas` | Module | , SOP Test : roll cutscene replayed by the generic CS2D player (sibling ModuleScript) |  |

## StarterPlayer.StarterCharacterScripts

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `R6FlightPose` | LocalScript | Applies a flight pose while the character is flying. Works on BOTH |  |
| `Flight` | LocalScript | Flight library (Seraph glide / flying). |  |
| `BackpackUI` | LocalScript | Item hotbar / backpack UI and the "next item in" pill. | uses `ItemCooldown` |
| `Flight.Scripts.Server` | Script |  |  |
| `Flight.Packages.Log` | Module |  |  |
| `Flight.Packages.Spring` | Module |  |  |
| `Flight.Packages.Trove` | Module |  |  |
| `Flight.Packages.Signal` | Module | Batched Yield-Safe Signal Implementation |  |
| `Flight.Packages.Shake` | Module |  |  |
| `Flight.Modules.DampedSpring` | Module |  |  |
| `Flight.Modules.BarrelRoll` | Module |  |  |
| `Flight.Modules.Config` | Module |  |  |
| `Flight.Modules.Preload` | Module |  |  |
| `Flight.Modules.InputActionService` | Module |  |  |
| `Flight.Modules.Util` | Module |  |  |
| `Flight.Modules.AnimationIDs` | Module |  |  |
| `Flight.Modules.SoundIDs` | Module |  |  |
| `Flight.Modules.SoundHandler` | Module |  |  |
| `Flight.Modules.VFXReplication` | Module |  |  |
| `Flight.Modules.ScreenEffect` | Module |  |  |
| `Flight.Modules.ForgeVFX` | Module | The license is placed inside a string in order for it to be preserved when the code is decompiled |  |
| `Flight.Modules.Trails` | Module |  |  |
| `Flight.Modules.Config.VFX` | Module |  |  |
| `Flight.Modules.Config.Physics` | Module |  |  |
| `Flight.Modules.Config.Inputs` | Module |  |  |
| `Flight.Modules.Config.Camera` | Module |  |  |
| `Flight.Modules.ForgeVFX.types` | Module |  |  |
| `Flight.Modules.ForgeVFX.emitters` | Module |  |  |
| `Flight.Modules.ForgeVFX.pkg.Shake` | Module |  |  |
| `Flight.Modules.ForgeVFX.pkg.Promise` | Module |  |  |
| `Flight.Modules.ForgeVFX.services.texture_loader` | Module |  |  |
| `Flight.Modules.ForgeVFX.services.enabled_effects` | Module |  |  |
| `Flight.Modules.ForgeVFX.services.effects` | Module |  |  |
| `Flight.Modules.ForgeVFX.services.caches` | Module |  |  |
| `Flight.Modules.ForgeVFX.obj.ObjectCache` | Module |  |  |
| `Flight.Modules.ForgeVFX.obj.Bezier` | Module |  |  |
| `Flight.Modules.ForgeVFX.mod.utility` | Module |  |  |
| `Flight.Modules.ForgeVFX.mod.tween` | Module |  |  |
| `Flight.Modules.ForgeVFX.mod.shape` | Module |  |  |
| `Flight.Modules.ForgeVFX.mod.logger` | Module |  |  |
| `Flight.Modules.ForgeVFX.mod.lerp` | Module |  |  |
| `Flight.Modules.ForgeVFX.mod.attributes` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.tweener` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.spin` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.sound` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.shockwave_ring` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.shockwave_line` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.shockwave_debris` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.screen` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.randomizer` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.particle` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.mesh` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.lightning` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.camera_shake` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.bezier` | Module |  |  |
| `Flight.Modules.ForgeVFX.effects.beam` | Module |  |  |
| `Flight.Modules.ForgeVFX.mod.common.flipbook` | Module |  |  |
| `Flight.Modules.ForgeVFX.mod.common.bezier` | Module |  |  |
| `Flight.Modules.ForgeVFX.mod.color.sRGB` | Module |  |  |
| `Flight.Modules.ForgeVFX.mod.color.Oklab` | Module |  |  |

## Workspace

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `GrapplingSystem` | Module | Old grapple library (Web Shooter legacy). |  |
| `GrapplingSystem.grappleUtils` | Module |  |  |
| `GrapplingSystem.grappleMain` | Module |  |  |

## StarterGui.BattlePassUI

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `DarkSkin` 🔒 | LocalScript | V394 : dark restyle of this menu to the owner's protocol palette, the same look as |  |
| `BattlePassView` 🔒 | LocalScript | V233 : Season 1 battle pass to night/BATTLE-PASS-SPEC.md, built on ReplicatedStorage.SopUI | uses `BattlePassClaim`, `SelectKit` |
| `BuilderV5Legacy` 🔒 | LocalScript off | BattlePassUI v3 — built on the GameUI design system (bold, depth, gloss, shine) | uses `BattlePassClaim` |

## StarterGui.BlessingsGUI

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `DarkSkin` | LocalScript | V394 : dark restyle of this menu to the owner's protocol palette, the same look as |  |
| `BlessingsView` | LocalScript | Blessings panel: cards, rarity filter chips, showcase, equip (SelectKit). | uses `InventoryUpdate`, `RequestInventory`, `SelectKit` |

## StarterGui.BrainrotUI

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `DarkSkin` | LocalScript | V394 : dark restyle of this menu to the owner's protocol palette, the same look as |  |
| `RewardsView` | LocalScript | V2 : FULL redesign of the "Free Rolls!" panel | uses `InviteRewards` |
| `ButtonAnimator` | LocalScript |  |  |
| `CloseButtonScript` | LocalScript |  |  |

## StarterGui.CrosshairUI

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `CrosshairBuilder` | LocalScript |  |  |

## StarterGui.DailyRewardsGUI

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `DarkSkin` | LocalScript | V394 : dark restyle of this menu to the owner's protocol palette, the same look as |  |
| `DailyView` | LocalScript | V2 : FULL redesign of the Daily Rewards panel | uses `ClaimDailyReward` |

## StarterGui.HUD

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `HudSkin` | LocalScript | No numbers; the owner: "an ! or sum to emphasize something is lurking there they need to check"). A "!" shows on Roll (> 1 roll), | uses `HudSeen`, `InventoryUpdate`, `RequestInventory` |
| `LobbyHUDVisibility` | LocalScript | Hides ALL top-level HUD elements while a round is active, | uses `RoundUIEvent` |
| `IndexButton.OpenIndex` | LocalScript |  |  |
| `Icon.OpenBrainrot` | LocalScript |  |  |
| `CurrencyContainer.CurrencyUpdater` | LocalScript |  |  |
| `DailyRewardsButton.OpenDailyRewards` | LocalScript |  |  |
| `Icons.HUDIconAnimator` | LocalScript | Vide hover/press springs for all HUD icon buttons |  |
| `DailyRewards.ButtonAnimator` | LocalScript |  |  |
| `DailyRewards.DailyRewardHandler` | LocalScript | Daily Rewards client handler: live countdown, exit button, claim button | uses `ClaimDailyReward` |
| `Icons.SpectateIconPanel.OpenSpectate` | LocalScript |  |  |
| `Icons.IconPanel.Icon.OpenBattlePass` | LocalScript |  |  |
| `Icons.IconPanel.Icon.OpenClasses` | LocalScript |  |  |
| `Icons.IconPanel.InventoryIcon.OpenInventory` | LocalScript |  |  |
| `Icons.IconPanel.SettingsIcon.OpenSettings` | LocalScript | Toggle the imported SettingsGUI when the SettingsIcon is clicked |  |
| `Icons.IconPanel.Icon.OpenShop` | LocalScript |  |  |
| `Icons.IconPanel.Icon.OpenRoll` | LocalScript |  |  |
| `DailyRewards.Day7.Info.RainbowAnimated.Handler` | LocalScript | Https://lua.expert/ |  |

## StarterGui.IndexGUI

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `DarkSkin` | LocalScript | V394 : dark restyle of this menu to the owner's protocol palette, the same look as |  |
| `IndexView` | LocalScript | Index (collection book) and milestone rewards. | uses `ClaimIndexMilestone`, `InventoryUpdate`, `OpenPlayerCard`, `RequestInventory` |

## StarterGui.InventoryGUI

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `DarkSkin` | LocalScript | V394 : dark restyle of this menu to the owner's protocol palette, the same look as |  |
| `ItemsView` | LocalScript | V2 : FULL redesign of the Items / Potions panel (InventoryGUI.ItemsView) | uses `PotionUpdate`, `UsePotion` |
| `PotionsClient` | LocalScript |  | uses `PotionUpdate`, `UsePotion` |

## StarterGui.PlayerCard

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `PlayerCardUi_DarkTech.client.lua` | LocalScript | PlayerCard v235 : the player profile as a holographic TRADING CARD in the Shop's family | creates `OpenPlayerCard` |

## StarterGui.QuestsGUI

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `DarkSkin` | LocalScript | V394 : dark restyle of this menu to the owner's protocol palette, the same look as |  |
| `QuestsView` | LocalScript | V2 : FULL redesign of the Daily Quests drawer | uses `ClaimDailyQuest`, `DailyQuestUpdate` |
| `ButtonAnimator` | LocalScript |  |  |

## StarterGui.RollUI

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `DarkSkin` | LocalScript | V394 : dark restyle of this menu to the owner's protocol palette, the same look as |  |
| `RollView` 🔒 | LocalScript | The roll machine screen: reel, odds popup, pity bars, result card; calls PerformRoll. LOCKED. | uses `PerformRoll` |

## StarterGui.SOPClientScripts

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `UIPolishVide` | LocalScript | Vide-powered UI polish: animated counters + smooth button hover/press (FIXED - no leaks) |  |
| `FontEnforcer` 🔒 | LocalScript | Forces the game UI font everywhere. LOCKED. |  |
| `WaterRisingEffects` | LocalScript | Is gentler (blur 5 -> 1.5 at the top, softer darkening / blue tint) and the red danger pulse past 70% is a soft edge glow | uses `RoundUIEvent` |
| `SoundSystem` | LocalScript | Music & SFX driven by round state and settings | uses `RoundUIEvent` |
| `ControlSystem` | LocalScript |  |  |
| `PillarCrumbling` | LocalScript |  | uses `RoundUIEvent` |
| `WaterSplashEffect` | LocalScript | SOP Test v207 : the splashes moved to StarterPlayer.StarterPlayerScripts.WaterFX, which splashes for |  |
| `ItemUsedEffects` | LocalScript |  | uses `ItemUsed` |
| `UnderwaterBubbles` | LocalScript |  |  |
| `HitMarker` | LocalScript |  |  |
| `RoundUILocalScript` | LocalScript | Client side of RoundUIEvent: countdown, timer, banners, water %, winner. | uses `ItemsV2Event`, `RoundUIEvent`, `SkipVote` |
| `CelebrationParticles` | LocalScript |  | uses `RoundUIEvent` |
| `WeaponTrails` | LocalScript |  |  |
| `DeathMarker` | LocalScript |  | uses `RoundUIEvent` |
| `ItemPickupEffects` | LocalScript |  | uses `RoundUIEvent` |
| `UnderwaterEffect` | LocalScript |  |  |
| `CameraShake` | LocalScript | DROWNING CAMERA SHAKE (INTENSE) | uses `RoundUIEvent` |
| `QuickEmotes` | LocalScript | V235 : a key pops a speech bubble over your head with one of the game's own |  |

## StarterGui.SettingsGUI

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `SettingsView` | LocalScript | SFX, Camera Shake, Low Detail Mode, Particle FX. Custom toggle switch graphics ... smooth TweenService animations") |  |
| `ButtonAnimator` | LocalScript |  |  |
| `SettingsController` | LocalScript | __UIWRAP__ | uses `SettingsUpdate` |
| `Holder.CloseButton.CloseScript` | LocalScript |  |  |

## StarterGui.ShopGui

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `ShopHud` 🔒 | Module | Hides the lobby HUD while the shop is open so the shop can sit dead centre, | uses `RoundUIEvent` |
| `ShopRewardFX` 🔒 | Module | The purchase reward "fly-to-counter" (EFFECTS-NOTES.md section 14, preview |  |
| `ShopFX` 🔒 | Module | The idle + interaction effects of the v4m shop look (ShopGui.ShopView builds the |  |
| `ShopViewLegacy` 🔒 | Module | ShopView (legacy look, v22) - the pre-Oct-2026 shop drawn as a swappable view module |  |
| `ShopView` 🔒 | Module | V15 : one stable layout centred below Roblox's top bar (no per-frame re-fit  no vibration), |  |
| `ShopController` 🔒 | LocalScript | Bootstrap only. Wiring lives in ReplicatedStorage.ShopService, ids/prices/catalog |  |

## StarterGui.SpectateGUI

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `SpectateSkin` | LocalScript | The spectate bar in the shop's look. LOOK-ONLY |  |
| `ButtonAnimator` | LocalScript |  |  |
| `SpectateController` | LocalScript |  | uses `SpectateFocusEvent` |

## StarterGui.UITextScaler

| Script | Type | What it does | Remotes |
|---|---|---|---|
| `TextScaler` | LocalScript | ANIMATED GUI BY TERRAINXD |  |

## ServerStorage (not archives)

| Script | What it is |
|---|---|
| `KitRigs.<blessing>.Animate` (17) | Each avatar's own animation script (idle/walk/run/jump/fall/land/item variants + signature). |
| `R6Template.Animate` | Template animate script. |
| `ShopCodes` | Server-only list of redeem codes and rewards (read by `CodesServer`). Code names redacted in the export. |
| `RobloxScript.Memory`, `StarCode.Memory`, `ZeroScript.Memory` | Old notes from earlier editing tools, stored as text. Not run. |
