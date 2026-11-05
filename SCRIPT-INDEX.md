> **2026-11-05: live test place is v721 (PRIVATE).** Overnight item work v714-v721 (Instinct). Every publish byte-verified after propagation; rollback place files v712-v721 retained outside the repo. **UNTESTED at runtime** (no Studio access): every behavioral claim below is source-verified only until the revamp brief's section-6 multiplayer pass runs.
> - Changed scripts (10): `ReplicatedStorage.ItemSystem.AimCore`, `ReplicatedStorage.ItemSystem.AimCrosshair`, `ReplicatedStorage.ItemSystem.ExtraDefs_Combat`, `ReplicatedStorage.ItemSystem.ExtraDefs_Movement`, `ServerScriptService.CombatItemsServer`, `ServerScriptService.MovementItemsServer`, `StarterPlayer.StarterPlayerScripts.CombatItemsClient`, `StarterPlayer.StarterPlayerScripts.MovementItemsClient`, `StarterPlayer.StarterPlayerScripts.ItemClient`, `StarterPlayer.StarterPlayerScripts.LabItemsClient`. +26 instances (3 Tools + FX), 0 removed. Compile parity 51=51 (0 new errors).
> - New items (3): Tide Wave (melee AoE slam, 14-stud ring aim), Pillar Pop (temporary pillar, `mv_pillar`), Gull Call (nearest-enemy dive-bomb, 30-stud ring). Their Tools joined `ServerStorage.Items` (76 -> 79): RoundSystem's and CenterLootSpawner's uniform gives now include them; picking logic untouched.
> - Icons: 32 new image asset ids now referenced in defs (3 new-item icons, 23 glossy restyles, 6 dark-slot rim fixes). Uploaded Nov 4 BEFORE the owner's Nov 5 07:35 ET zero-upload rule; no uploads since. One more uploaded id (Iron Anchor rim-fix) is superseded and unreferenced.
> - Aim previews added: Tide Wave ring via `AimCore.INDICATORS` (radius = its real def.range 14); Snow Plow `PlowLane` charge-lane dots; Gull Call `GullRange` 30-stud ring (both `CombatItemsClient` EXT; white ready / grey cooling - cooldown-state, not target-based).
> - Crosshair + use-feedback revamp (v714): reticle states, hit-confirm markers, use pulses (`AimCore`, `AimCrosshair`, `ItemClient`). No aim assist: the Nov 2 no-assist code paths stand.
> - Locked scripts verified byte-identical v713 -> v721 (programmatic compare incl. FontEnforcer, RoundSystem, CenterLootSpawner, PillarCollapse, Water*, cutscene modules); all 17 KitRigs present; place PRIVATE.
> - Rollback: restore from the retained v713 place file (pre-night) or any per-step v714-v720 file.

# Script index (live-v508)

> **2026-11-04: live test place is v677 (PRIVATE).** Scripts added or changed on 2026-11-03/04 (the v661/v662 water changes are not listed here):
> - `ServerScriptService.ClosingPillars` (Script, new, v676): the Closing Pillars test, off by default. Moves the outer pillars toward the middle at 18/36/54 s of round time, carries bots, keeps PillarCollapse/PillarCrumbling working (keeps each model's WorldPivot at home and the cover's OriginalPos attribute current), adds the extra 5 s item while on, resets at intermission. Disables itself if the arena layout doesn't match.
> - `StarterPlayer.StarterPlayerScripts.ClosingPillarsClient` (LocalScript, new): renders the slide smoothly and carries the local player along.
> - `ReplicatedStorage.ClosingPillars` (BoolValue, new, default false): the toggle. Rollback = delete these three.
> - `ItemHandler`: a one-line cache refresh so Octopus's edge throw works after pillars have moved.
> - `ItemsView` (new Items GUI, v663-v667): card grid + detail card + 3D part-built bottles. The previous ItemsView is kept in `ServerStorage.SOPovnD_Removed`.
> - `StarterPlayer.StarterPlayerScripts.RoundResults` (LocalScript, new, v664/v669): end-of-round results card, read-only (no remotes, no data writes). Rollback = delete it.
> - `SOPPerfStats` (new, test tool): F7 or /perf, creator + test account only; remove before launch (release checklist).
> - A low-graphics toggle (SOPLowGfx) went in on v665 and was rolled back on v672 (no fps gain); it is kept in `ServerStorage.SOPovnD_Removed`.
> - Unchanged and locked: RoundSystem (holds the 10 s `ITEM_INTERVAL`), CenterLootSpawner (the 25 s legendary orb), PillarCollapse.

> **2026-11-02: STALE paths below (v508).** The live test place is **v635**. The current source of every live script is in `INSTINCT/scripts/` (synced to v635, with `MANIFEST.csv`), and `INSTINCT/04-SCRIPT-MAP.md` explains what each one does (written at v567; the scripts added since are listed in `INSTINCT/scripts/README.md`). The 37 locked scripts: `docs/LOCKED-SCRIPTS.md`.

> **2026-11-01:** live test place is **v597**. v597 changed avatar meshes/textures only: **every script is byte-identical to v596** (1,367 scripts). Scripts changed between v574 and v596 were made by the AI editors; see their PRs and `INSTINCT/LOG/`. The v567 map in `INSTINCT/04-SCRIPT-MAP.md` is the newest full map.

> **Newer:** `INSTINCT/04-SCRIPT-MAP.md` maps every script in the test place as of **v567** (2026-10-30), and `INSTINCT/scripts/` has their source at v567. The live test place is now **v574** (2026-10-31): the scripts changed since v567 are listed per version in `INSTINCT/LOG/2026-10-31-overnight/CHANGES.md` (SwimmerDashServer, KitAbilityHandler, WebShooterServer/Client, InfinitySingularityServer, Necromancer, KitMorph, PassiveKits, BuildermanServer, JudasServer, ItemClient, BlessingCatalog, BlessingsView, KangarooServer, IndexView, DailyView, RewardsView). Start at `INSTINCT/00-START-HERE.md`. This page and `live-v508/` are history only.

Where each system lives in `live-v508/` (the code export of v508; the live game is now **v511** and the private test place is at **v539**, so many scripts changed since: see [Changed since live-v508](#changed-since-live-v508-private-test-place-up-to-v539) below, `shared-memory/game-facts.md` and `docs/SOP-TEST-CHANGELOG.md`).
Only enabled scripts are listed. `ServerStorage/` holds disabled archive copies and templates: don't edit those. Full list with sizes: `live-v508/MANIFEST.csv`.

Legend: **server** = ServerScriptService (runs on the server), **client** = StarterPlayer / StarterGui (runs on each player), **shared** = ReplicatedStorage modules. 🔒 = LOCKED: propose changes only, never edit without the owner's OK.

Quick find: blessing `X` usually = `ServerScriptService/XServer.server.lua` + `StarterPlayer/StarterPlayerScripts/XClient.client.lua`. Shared blessing logic is in `KitHandler`, `KitAbilityHandler`, `KitAbilities` and `PassiveKits`; blessings with no own server script (Sloth, Tank's belly flop, Seraph's glide, Necromancer's skeletons) are handled there or in the listed files.

## Contents
- [Changed since live-v508 (test place, up to v539)](#changed-since-live-v508-private-test-place-up-to-v539)
- [Blessing: Kangaroo](#blessing-kangaroo)
- [Blessing: Flash](#blessing-flash)
- [Blessing: Tank](#blessing-tank)
- [Blessing: Swimmer](#blessing-swimmer)
- [Blessing: Hot Potato](#blessing-hot-potato)
- [Blessing: Sloth](#blessing-sloth)
- [Blessing: Phantom](#blessing-phantom)
- [Blessing: Web Shooter](#blessing-web-shooter)
- [Blessing: Builderman](#blessing-builderman)
- [Blessing: Keyboard Warrior](#blessing-keyboard-warrior)
- [Blessing: Phoenix](#blessing-phoenix)
- [Blessing: Judas](#blessing-judas)
- [Blessing: Berserker](#blessing-berserker)
- [Blessing: Infinity](#blessing-infinity)
- [Blessing: Necromancer](#blessing-necromancer)
- [Blessing: Seraph](#blessing-seraph)
- [Blessing: Chronos](#blessing-chronos)
- [Blessings: shared](#blessings-shared)
- [Items](#items)
- [Cutscenes](#cutscenes)
- [UI and game feel](#ui-and-game-feel)
- [Round flow](#round-flow)
- [Data, money and progression (mostly LOCKED)](#data-money-and-progression-mostly-locked)
- [Bots (AI players)](#bots-ai-players)
- [Audio](#audio)
- [Core / other](#core--other)
- [Flight library (Seraph glide / flying; vendored)](#flight-library-seraph-glide--flying-vendored)

## Changed since live-v508 (private test place, up to v539)
The code in `live-v508/` is older than these scripts. Before editing any of them, pull the current copy from the test place, not from this folder. Script names only; balance numbers live in `KitAbilities` and the per-blessing scripts. Updated 2026-10-29 from the build notes.

- v509–v511 (bug sweeps): menus, item ammo, round start, test commands, Shadow Kunai, Judas refund, roll card text. See `shared-memory/decisions.md`. Exact script list not recorded here.
- v512–v516 (12 new blessing avatars): rigs and textures under the kit rig folder, new animation sets, plus a new client effects script `BlessingSignatureFX` (not in the v508 export). Old rigs moved to ServerStorage `SOPv51x_Removed` folders. Ability gameplay unchanged.
- v517–v521 (Necromancer, Hot Potato, Seraph, Swimmer looks): textures and animations only, no scripts changed except the Swimmer water dash in v521 (`SwimmerDashServer`, `SwimmerDashClient`).
- v522–v526 (Swimmer dash rework): `SwimmerDashServer`, `SwimmerDashClient`, `KitAbilities` (Swimmer description, cooldown now 24 s).
- v527 (Berserker / Flash / Judas abilities): `BerserkerRageServer`, `CombatUtil`, `KitAbilities`, `BlessingSignatureFX`, `FlashServer`, `FlashClient`, `BotAI` (bots lose an invisible Flash), `JudasServer`, `BlessingsView`, `BlessingCatalog` (descriptions).
- v528–v537 (Chronos one-hourglass, Web Shooter web swing, Phoenix egg rebirth + true-phoenix bird, new oct28 avatars): the Chronos `TemporalStasis` scripts, `WebShooterServer` (several fix passes), `JudasServer` (coin throw + back coin), `FlashServer` (bigger sky bolt), `PhoenixServer` (rebirth rise/glide). New back-bling meshes on the Chronos, Judas and Keyboard Warrior rigs; Judas coin props in a ServerStorage assets folder.
- v538: Builderman + Keyboard Warrior avatars only, no scripts.
- v539: `KangarooServer` + `PhoenixServer`: reach raised so Kangaroo hops and Phoenix dives work to and from the middle pillar (it sits ~170 studs from the ring pillars, past the old range).

Every changed script keeps its previous copy in ServerStorage `SOPv<version>_Removed`. Locked (🔒) scripts were not changed in any of these versions.

## Blessing: Kangaroo
- server: `live-v508/ServerScriptService/KangarooServer.server.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/KangarooClient.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/KangarooLookPreload.client.lua`

## Blessing: Flash
- server: `live-v508/ServerScriptService/FlashServer.server.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/FlashClient.client.lua`

## Blessing: Tank
- client: `live-v508/StarterPlayer/StarterPlayerScripts/BellyFlopFeel.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/TankAim.client.lua`

## Blessing: Swimmer
- server: `live-v508/ServerScriptService/SwimmerDashServer.server.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SwimmerDashClient.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SwimmerSwimFX.client.lua`

## Blessing: Hot Potato
- server: `live-v508/ServerScriptService/HotPotatoServer.server.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/HotPotatoClient.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/HotPotatoFX.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/HotPotatoHUD.client.lua`

## Blessing: Sloth
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SlothYawnFX.client.lua`

## Blessing: Phantom
- server: `live-v508/ServerScriptService/PhantomServer.server.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/PhantomClient.client.lua`

## Blessing: Web Shooter
- server: `live-v508/ServerScriptService/WebShooterServer.server.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/WebShooterClient.client.lua`

## Blessing: Builderman
- server: `live-v508/ServerScriptService/BuildermanServer.server.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/BuildermanClient.client.lua`

## Blessing: Keyboard Warrior
- server: `live-v508/ServerScriptService/KeyboardWarriorServer.server.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/KeyboardWarriorClient.client.lua`

## Blessing: Phoenix
- server: `live-v508/ServerScriptService/PhoenixServer.server.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/PhoenixClient.client.lua`

## Blessing: Judas
- server: `live-v508/ServerScriptService/JudasServer.server.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/JudasClient.client.lua`

## Blessing: Berserker
- server: `live-v508/ServerScriptService/BerserkerRageServer.server.lua`

## Blessing: Infinity
- server: `live-v508/ServerScriptService/InfinitySingularityServer.server.lua`
- shared: `live-v508/ReplicatedStorage/InfinitySingularityConfig.module.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/InfinitySingularity.client.lua`

## Blessing: Necromancer
- server: `live-v508/ServerScriptService/Necromancer.server.lua`

## Blessing: Seraph
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SeraphSkirtSway.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SeraphWingFlap.client.lua`

## Blessing: Chronos
- server: `live-v508/ServerScriptService/TemporalStasisServer.server.lua`
- shared: `live-v508/ReplicatedStorage/TemporalStasisConfig.module.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/TemporalStasis.client.lua`

## Blessings: shared
- server: `live-v508/ServerScriptService/AbilityFX.server.lua`
- server: `live-v508/ServerScriptService/AirWalk.module.lua`
- server: `live-v508/ServerScriptService/BotAvatars.module.lua`
- server: `live-v508/ServerScriptService/DevKitGrant.server.lua`
- server: `live-v508/ServerScriptService/KitAbilityHandler.server.lua`
- server: `live-v508/ServerScriptService/KitHandler.server.lua`
- server: `live-v508/ServerScriptService/KitManager.module.lua`
- server: `live-v508/ServerScriptService/KitMorph.module.lua`
- server: `live-v508/ServerScriptService/PassiveKits.server.lua`
- server: `live-v508/ServerScriptService/StarterPickServer.server.lua`
- server: `live-v508/ServerScriptService/StarterPickServer/StarterPickCore.module.lua`
- shared: `live-v508/ReplicatedStorage/BlessingCatalog.module.lua`
- shared: `live-v508/ReplicatedStorage/KitAbilities.module.lua`
- shared: `live-v508/ReplicatedStorage/KitAvatarBuilder.module.lua`
- shared: `live-v508/ReplicatedStorage/KitAvatarDefs.module.lua`
- shared: `live-v508/ReplicatedStorage/SOPKitSoundDefs.module.lua`
- shared: `live-v508/ReplicatedStorage/StarterPickLayout.module.lua`
- client: `live-v508/StarterGui/BlessingsGUI/` (1 script: BlessingsView)
- client: `live-v508/StarterPlayer/StarterPlayerScripts/AbilityFeel.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/KitAbilitySkin.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/KitAbilityUI.client.lua` 🔒
- client: `live-v508/StarterPlayer/StarterPlayerScripts/KitMorphCamera.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/RevampFX.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPKitSoundFeel.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/StarterPickClient.client.lua`

## Items
- server: `live-v508/ServerScriptService/BotBackpack.module.lua`
- server: `live-v508/ServerScriptService/ItemCap.module.lua`
- server: `live-v508/ServerScriptService/ItemHandler.server.lua`
- server: `live-v508/ServerScriptService/ItemsV2Server.server.lua`
- server: `live-v508/ServerScriptService/LabItemsR4Server.server.lua`
- server: `live-v508/ServerScriptService/LabItemsServer.server.lua`
- server: `live-v508/ServerScriptService/MeterItemServer.server.lua`
- server: `live-v508/ServerScriptService/PotionManager.server.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/AimCamera.module.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/AimController.module.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/AimCore.module.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/AimIndicators.module.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/AimInput.module.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/Ballistics.module.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/HookshotFX.module.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/ItemAnims.module.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/ItemDefs.module.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/ItemFeel.module.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/LabFX.module.lua`
- shared: `live-v508/ReplicatedStorage/ItemSystem/ProjectileFX.module.lua`
- shared: `live-v508/ReplicatedStorage/SOPAmmoCore.module.lua`
- shared: `live-v508/ReplicatedStorage/SOPMeterItem.module.lua`
- shared: `live-v508/Workspace/GrapplingSystem.module.lua`
- shared: `live-v508/Workspace/GrapplingSystem/grappleMain.module.lua`
- shared: `live-v508/Workspace/GrapplingSystem/grappleUtils.module.lua`
- client: `live-v508/StarterGui/CrosshairUI/` (1 script: CrosshairBuilder)
- client: `live-v508/StarterGui/InventoryGUI/` (2 scripts: ItemsView, PotionsClient)
- client: `live-v508/StarterGui/SOPClientScripts/` (3 scripts: ItemPickupEffects, ItemUsedEffects, WeaponTrails)
- client: `live-v508/StarterPlayer/StarterCharacterScripts/BackpackUI.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/ItemClient.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/ItemJuice.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/ItemsV2Client.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/LabItemsClient.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/LabItemsR4Client.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/MeterItemClient.client.lua`

## Cutscenes
- server: `live-v508/ServerScriptService/SOPBlessingCutsceneServer.server.lua`
- server: `live-v508/ServerScriptService/SOPRollCutsceneServer.server.lua` 🔒
- client: `live-v508/StarterGui/RollUI/` (1 script: RollView 🔒)
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPBlessingCutscenes.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPBlessingCutscenes/` (22 scripts: Berserker, BerserkerData1, CS2D, Chronos, ChronosData1, ChronosData2, ChronosData3, ChronosData4, ChronosData5, Judas, JudasData1, JudasData2, KeyboardWarrior, KeyboardWarriorData1, Necromancer, NecromancerData1, Phoenix, PhoenixData1, PhoenixData2, Seraph, SeraphData1, SeraphData2)
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPRollCutscene.client.lua` 🔒

## UI and game feel
- server: `live-v508/ServerScriptService/LeaderboardManager.server.lua`
- shared: `live-v508/ReplicatedStorage/CandyTheme.module.lua`
- shared: `live-v508/ReplicatedStorage/DeviceProfile.module.lua`
- shared: `live-v508/ReplicatedStorage/GameUI.module.lua`
- shared: `live-v508/ReplicatedStorage/PanelHud.module.lua`
- shared: `live-v508/ReplicatedStorage/SOPActionHUDCore.module.lua` 🔒
- shared: `live-v508/ReplicatedStorage/SOPIcons.module.lua`
- shared: `live-v508/ReplicatedStorage/SopUI.module.lua`
- client: `live-v508/ReplicatedFirst/SOPLoadingScreen.client.lua`
- client: `live-v508/StarterGui/BlessingsGUI/` (1 script: DarkSkin)
- client: `live-v508/StarterGui/HUD/` (6 scripts: HUDIconAnimator, HudSkin, LobbyHUDVisibility, OpenClasses, OpenRoll, OpenSettings)
- client: `live-v508/StarterGui/PlayerCard/` (1 script: PlayerCardUi_DarkTech)
- client: `live-v508/StarterGui/RollUI/` (1 script: DarkSkin)
- client: `live-v508/StarterGui/SOPClientScripts/` (7 scripts: CameraShake, ControlSystem, FontEnforcer 🔒, HitMarker, QuickEmotes, SoundSystem, UIPolishVide)
- client: `live-v508/StarterGui/SettingsGUI/` (4 scripts: ButtonAnimator, CloseScript, SettingsController, SettingsView)
- client: `live-v508/StarterGui/SpectateGUI/` (1 script: ButtonAnimator)
- client: `live-v508/StarterGui/UITextScaler/` (1 script: TextScaler)
- client: `live-v508/StarterPlayer/StarterPlayerScripts/CenterPopupV2.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/ChatPlacement.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/DeviceLayout.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/HudFeel.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPActionHUD.client.lua` 🔒
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPDarkPlates.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPLeaderboard.client.lua`

## Round flow
- server: `live-v508/ServerScriptService/CenterLootSpawner.server.lua` 🔒
- server: `live-v508/ServerScriptService/KnockTag.module.lua`
- server: `live-v508/ServerScriptService/PillarCollapse.server.lua` 🔒
- server: `live-v508/ServerScriptService/RoundSystem.server.lua` 🔒
- server: `live-v508/ServerScriptService/SpectateFocus.server.lua`
- server: `live-v508/ServerScriptService/WaterDeath.server.lua` 🔒
- server: `live-v508/ServerScriptService/WaterImmune.module.lua` 🔒
- client: `live-v508/StarterGui/HUD/` (1 script: OpenSpectate)
- client: `live-v508/StarterGui/SOPClientScripts/` (8 scripts: CelebrationParticles, DeathMarker, PillarCrumbling, RoundUILocalScript, UnderwaterBubbles, UnderwaterEffect, WaterRisingEffects 🔒, WaterSplashEffect 🔒)
- client: `live-v508/StarterGui/SpectateGUI/` (2 scripts: SpectateController, SpectateSkin)
- client: `live-v508/StarterPlayer/StarterPlayerScripts/BarrierProximity.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/KillCam.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/KnockoffFX.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/OwnPillarMarker.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/RoundPodium.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/RoundPopupSkin.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/RoundUISkin.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPAfterFlood.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPRoundPlates.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPSeaLife.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/WaterFX.client.lua` 🔒
- client: `live-v508/StarterPlayer/StarterPlayerScripts/WaterSurfaceFX.client.lua` 🔒
- client: `live-v508/StarterPlayer/StarterPlayerScripts/WinScreenV2.client.lua`

## Data, money and progression (mostly LOCKED)
- server: `live-v508/ServerScriptService/BadgeManager.module.lua`
- server: `live-v508/ServerScriptService/BattlePassClaimServer.server.lua` 🔒
- server: `live-v508/ServerScriptService/BattlePassXP.server.lua` 🔒
- server: `live-v508/ServerScriptService/CodesServer.server.lua`
- server: `live-v508/ServerScriptService/CoinHandler.server.lua`
- server: `live-v508/ServerScriptService/DailyQuestManager.server.lua`
- server: `live-v508/ServerScriptService/DailyRewardManager.server.lua`
- server: `live-v508/ServerScriptService/DataManager.server.lua` 🔒
- server: `live-v508/ServerScriptService/DataSaveCore.module.lua` 🔒
- server: `live-v508/ServerScriptService/GlobalLuck.server.lua`
- server: `live-v508/ServerScriptService/GlobalLuckService.module.lua`
- server: `live-v508/ServerScriptService/HudSeenServer.server.lua`
- server: `live-v508/ServerScriptService/IndexMilestoneHandler.server.lua`
- server: `live-v508/ServerScriptService/InventoryManager.module.lua`
- server: `live-v508/ServerScriptService/InventoryRequestHandler.server.lua`
- server: `live-v508/ServerScriptService/InviteRewards.server.lua`
- server: `live-v508/ServerScriptService/Leaderstats.server.lua`
- server: `live-v508/ServerScriptService/ShopCatalog.module.lua` 🔒
- server: `live-v508/ServerScriptService/ShopPurchaseHandler.server.lua` 🔒
- shared: `live-v508/ReplicatedStorage/BattlePassData.module.lua` 🔒
- shared: `live-v508/ReplicatedStorage/ShopConfig.module.lua` 🔒
- shared: `live-v508/ReplicatedStorage/ShopProducts.module.lua` 🔒
- shared: `live-v508/ReplicatedStorage/ShopService.module.lua` 🔒
- client: `live-v508/StarterGui/BattlePassUI/` (2 scripts: BattlePassView 🔒, DarkSkin 🔒)
- client: `live-v508/StarterGui/BrainrotUI/` (4 scripts: ButtonAnimator, CloseButtonScript, DarkSkin, RewardsView)
- client: `live-v508/StarterGui/DailyRewardsGUI/` (2 scripts: DailyView, DarkSkin)
- client: `live-v508/StarterGui/HUD/` (10 scripts: ButtonAnimator, CurrencyUpdater, DailyRewardHandler, Handler, OpenBattlePass 🔒, OpenBrainrot, OpenDailyRewards, OpenIndex, OpenInventory, OpenShop 🔒)
- client: `live-v508/StarterGui/IndexGUI/` (2 scripts: DarkSkin, IndexView)
- client: `live-v508/StarterGui/InventoryGUI/` (1 script: DarkSkin)
- client: `live-v508/StarterGui/QuestsGUI/` (3 scripts: ButtonAnimator, DarkSkin, QuestsView)
- client: `live-v508/StarterGui/ShopGui/` (6 scripts: ShopController 🔒, ShopFX 🔒, ShopHud 🔒, ShopRewardFX 🔒, ShopView 🔒, ShopViewLegacy 🔒)

## Bots (AI players)
- server: `live-v508/ServerScriptService/BotAI.module.lua`
- server: `live-v508/ServerScriptService/BotChat.module.lua`
- server: `live-v508/ServerScriptService/BotManager.module.lua`
- server: `live-v508/ServerScriptService/BotNames.module.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/BotChatClient.client.lua`

## Audio
- shared: `live-v508/ReplicatedStorage/SOPAudio.module.lua`
- shared: `live-v508/ReplicatedStorage/SoundManager.module.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPAudioDirector.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPAudioExtras.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPv215_AmbientAudio.client.lua`

## Core / other
- server: `live-v508/ServerScriptService/AntiCheat.module.lua`
- server: `live-v508/ServerScriptService/BPPreviewSetup.server.lua` 🔒
- server: `live-v508/ServerScriptService/ClientErrorLog.module.lua`
- server: `live-v508/ServerScriptService/ClientErrorLogBoot.server.lua`
- server: `live-v508/ServerScriptService/CombatUtil.module.lua`
- server: `live-v508/ServerScriptService/SOPCosmeticToggles.server.lua`
- server: `live-v508/ServerScriptService/SOPWorldClock.module.lua`
- server: `live-v508/ServerScriptService/ServerUtil.module.lua`
- server: `live-v508/ServerScriptService/SprintServer.server.lua`
- server: `live-v508/ServerScriptService/StatsTracker.server.lua`
- server: `live-v508/ServerScriptService/SuddenDeathPacing.module.lua`
- server: `live-v508/ServerScriptService/TimeTracker.server.lua`
- server: `live-v508/ServerScriptService/WinnerCrown.server.lua`
- shared: `live-v508/ReplicatedStorage/Net.module.lua`
- shared: `live-v508/ReplicatedStorage/SOPSprint.module.lua`
- shared: `live-v508/ReplicatedStorage/SopUI/FX.module.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/ClientErrorReporter.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/ImpactFX.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SOPPerfGuard.client.lua`
- client: `live-v508/StarterPlayer/StarterPlayerScripts/SprintClient.client.lua`

## Flight library (Seraph glide / flying; vendored)
- client: `live-v508/StarterPlayer/StarterCharacterScripts/Flight/` (59 files: the flight controller + the ForgeVFX effects library). A third-party library: change only its `Config/` modules.
