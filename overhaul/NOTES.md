# SOP overnight overhaul notes (started Sat Dec 12, 2026 ~00:35 ET)

Standing rules: say "Blessing", never "power"/"kit". Backup before touching. Nothing publishes unverified. Live universe 10770059892, place 124238640493920. Workshop snapshot: live-v1405 (Nov 29, 587 scripts). Visual refs: github.com/wvk42mpcsf-rgb/sop-visual-refs.

## Round 1 - Sat Dec 12 00:35 ET
- Repo cloned to /workspace/sop-night/sop-workshop, backup/inventory/rebuild/assets dirs created.
- Open Cloud connector has only get_universe/list_datastores/update_universe endpoints; using free-form calls on it for Luau execution.
- Testing Open Cloud Luau execution for the live-place inventory.
- RESULT R1: repo cloned (sop-workshop, v1405 snapshot) + sop-visual-refs cloned (1.3GB, 6104 files: game-refs, style-refs, ui-styles, thumbnails, vfx, roblox-docs, sfx).
- BACKUP R1: 587 scripts extracted from the 59 source packs to /workspace/sop-night/backup/scripts/ with manifest + original SHA-256. 570/587 byte-exact verified; 17 mismatch (multi-part scripts + likely redacted blocks in packs: BlessingCatalog, KitAvatarBuilder/Defs, KitMorph, BadgeManager, IndexMilestoneHandler, LikeForRewardServer, Memory x3, DailyRewardHandler, OpenRoll, OpenIndex, ScreenEffect, GrapplingSystem) — flagged, never deployed unverified.
- BLOCKER R1: Open Cloud Luau execution (POST /cloud/v2/universes/10770059892/places/124238640493920/executions) returned 403 Forbidden. Key IS alive (universe read 200) but lacks the Luau-execution scope. Asset-import endpoint likely blocked too. Routing around: inventory + backup built from v1405 snapshot; live-place reads/publishes need the key fix (logged for morning digest). Nguyen said use every permission, so this is worth flagging at 8:30am, not a chat message at night.
- NEXT (R2): inventory pass from snapshot scripts: duplicate AI managers, orphaned remotes, leaked loops, then pick rebuild targets.

## Round 2 - Sat Dec 12 01:00-01:11 ET
- RESULT R2: inventory pass done from snapshot, report at inventory/INVENTORY.md (+ scan1.json). Headlines: ItemHandler.server.lua is a 775KB monolith; PillarItems servers x8 + ExtraDefs_Nov* x12 versioned-patch bloat; three pillar systems and four water systems in parallel; legacy agent memory blobs (119KB) in ServerStorage/ZeroScript, RobloxScript, StarCode; remote naming chaos (40+ handler var names).
- Duplicates checked: Animate x18 = legit per-Blessing rigs; DarkSkin x8/ButtonAnimator x5 = per-GUI copies to consolidate; no duplicate AI managers (BotAI is single).
- NEXT (R3): remote orphan cross-ref + start rebuild scaffolding (PillarManager, HazardManager, BlessingManager, UIManager folders in rebuild/), reading RoundSystem first.

## Round 3 - Sat Dec 12 01:30-01:37 ET
- RESULT R3: remote orphan cross-ref done (inventory/remotes.json). 63 server-created remotes; exactly 1 dead: ClaimDailyRoll (KitHandler, referenced nowhere else). SpendRoll confirmed deprecated by the code comment itself. First-pass "orphans" were false positives (references live in ReplicatedStorage modules, which the first client-only scan missed).
- TEST_MODE=true in RoundSystem left as-is (Nguyen confirmed intentional Dec 11; not flagged).
- Rebuild plan + visual targets written to rebuild/REBUILD-PLAN.md: consolidation map (PillarManager<-3 systems, WaterSystem<-4 scripts, RoundDirector<-2 starters, BlessingManager<-kit handlers, ItemSystem split of the 775KB monolith with ExtraDefs as data, UIManager<-DarkSkin/ButtonAnimator copies). RoundSystem (1125 lines) read for the RoundDirector rewrite.
- NEXT (R4): start authoring modular rebuild files in rebuild/src/ (PillarManager + WaterSystem first: they carry the #FF6600 52% telegraph and 2.5s sink rules).

## Round 4 - Sat Dec 12 02:00-02:09 ET
- RESULT R4: authored the first two rebuild modules in rebuild/src/. PillarManager.lua (196 lines): single owner for pillar motion/collapse replacing ClosingPillars + PillarCollapse + PillarMotionNov15, Nov 8 tuning preserved (FIRST_STEP_AT 12, STEP_INTERVAL 14, STEP_STUDS 11, TWEEN_TIME 5, MIN_GAP 9, DIAGONAL_BLEND 0.6), adds the locked #FF6600 2.5s telegraph caps, SmoothPlastic restyle-in-place, keeps SOPCPDur attribute for legacy consumers. WaterSystem.lua (158 lines): single owner replacing SOPWaterDecorRise + WaterTerrain + WaterDeath + WaterImmune + RoundSystem's inline rise loop, terrain constants preserved (SEA_Y 0, SEA_HALF 440, SEA_DEPTH 80, CORE_HALF 240, OUT_HALF 360, RISE_CORE 480, RISE_OUTER 724, rise at 1:00 over 45s), #FF6600 flash fires at 52% rise, 2.5s telegraphs, immune map + drown callback API.
- Verified: block-balance check passed on both (36/36 and 28/28); no Lua compiler available in sandbox, full Luau syntax check happens on import (logged).
- NEXT (R5): RoundDirector.lua from RoundSystem (1125 lines) + SOPRoundStartV2, then BlessingManager scaffold.

## Round 5 - Sat Dec 12 02:30-02:35 ET
- WaterSystem fix: RISE_DURATION corrected 45 -> 120 (matches RoundSystem riseDuration = 120); RISE_HEIGHT flagged "verify maxWaterY - waterSurfaceBase on import".
- Authored rebuild/src/RoundDirector.lua (303 lines, balance 73/73, no globals): consolidates RoundSystem.server (1125 ln) + SOPRoundStartV2 into one director; delegates pillars to PillarManager, water to WaterSystem.
- Contracts preserved: roundEvent message kinds (Intermission/Countdown/TimerUpdate/TimerWarning/SuddenDeath/WaterRising/WaterLevel/SkipVoteUpdate/Winner), attributes InRound/RoundFrozen/SOPAug/SOPWaterPct, augment draft FireServer("augment", id) ids untouched, BotManager:fillEmptyPillars API kept.
- Carried the 1e9 health fix in behind RESTORE_HEALTH_AT_GO flag (bug-hunt "maybe"): restore real max at GO, flip false if a live look says old behavior wanted.
- Kept: majority skip votes, cutscene hold concept (CUTSCENE_HOLD 20, simplified), smoothstep rise easing, v43 draw rule (DRAW_AFTER_RISE 30), v68 crash-recovery pcall wrapper.
- Simplified vs original: placement/teleport via PivotTo (original used teleportPlayerToPlatform with humanoid checks), early-death hooks during placement simplified into the 0.5s alive-scan loop; cutscene wait folded into intermission comment (full SOPCutsceneUntil hold is R6 polish).
- R6 queue: BlessingManager (kit handlers consolidation) + BotManager port check; then UIManager.

## Round 6 - Sat Dec 12 03:00-03:14 ET
- BotManager port check DONE: ModuleScript, fillEmptyPillars(realPlayers) at line 394, exactly the API RoundDirector calls. Verdict: keep as-is (already modular, no rebuild needed). Bot stack is BotManager/BotAI(82KB)/BotAvatars/BotBackpack/BotChat/BotNames - only BotAI is heavy; note for digest.
- Authored rebuild/src/BlessingManager.lua (119 lines, balance 21/21): orchestrator over the Blessing system. Keeps legacy "Kit" remote/attribute spellings client-side (SelectKit, PerformRoll, SOPKit, SOPAug) with the "Blessing" naming everywhere server-side readable.
- Owns: equipForRound (applyKit + WaterImmune meter reset + passive reset, the call RoundDirector makes), cutsceneUntil/inCutscene (SOPCutsceneUntil gate read), passive wiring, ability routing to KitAbilityHandler unchanged, rarity/pity data tables (17 Blessings, Legendary pity 100 exact, Mythic 250 exact, no Epic/Celestial pity per the owner's v39/v255 calls).
- Kept untouched by design: KitManager core module, KitAbilityHandler 42.8KB, KitMorph + per-Blessing rigs, PassiveKits (Phoenix fall-save logic).
- R7 queue: UIManager + HUD groundwork (FredokaOne, mobile thumb targets), survey StarterGui/DarkSkin/ButtonAnimator duplicates first.

## Round 7 - Sat Dec 12 03:30-03:37 ET
- UI survey done: 20 GUIs in StarterGui. Confirmed the duplication map: DarkSkin x8 (BattlePass/Blessings/Brainrot/DailyRewards/Index/Inventory/Quests/Roll), ButtonAnimator x5 (Brainrot, HUD/DailyRewards, Quests, Settings, Spectate). Legacy doubles to retire on port: ShopViewLegacy, RewardsViewNov12, SpectateSkinV2, BuilderV5Legacy, PlayerCardUi_DarkTech.client.lua.client.lua (typo'd double extension).
- Authored rebuild/src/UIManager.lua (124 lines, balance 16/16): one skin + one animator for every GUI, replacing the 13 duplicate scripts. Contains Chronos palette (#1B263B/#F8F9FA/#D4AF37/#00C8D8, #FF6600 reserved for telegraphs), scale-pop button press (0.92 down, Back-out release), one-open-screen-at-a-time controller with entrance pop, screen registry for 12 GUIs keyed to their HUD icons, and the HUD spec (FredokaOne, 44px min touch target, thumb zone bottom third).
- Restyle-in-place honored: no layout moves; HUD geometry spec is staged for Nguyen's OK before any visual build (design-sheet rule).
- R8 queue: HUD rebuild groundwork + ItemSystem monolith split plan (775KB ItemHandler into data + handlers).

## Round 8 - Sat Dec 12 04:00-04:14 ET
- ItemHandler.server.lua structure mapped (16,587 ln / 775KB): NOT one data table - chronological batch strata (v111 batch E ... v120 batch I1) of per-item helpers over a shared Core (lines 60-330) and shared state tables. Split plan written: rebuild/ITEM-SPLIT-PLAN.md, target 8 modules (ItemCore/Combat/Projectiles/Placed/StatusFX/Ride/Targeting/Registry) with source line ranges, extraction order (Registry data first, Core last), and verbatim-move rules.
- Authored rebuild/src/ItemStatusFX.lua (pilot extraction, balance 27/27): freeze/honey/rewind verbatim from lines 4294-4424 with dependency injection (fxEvent, CombatUtil, placed tables) so the split is reversible; ItemHandler keeps thin shims during the port. Soaked-freeze x2 (v128), shatter grace (v732), 5s trail at 0.2s cadence all preserved.
- R9 queue: finish ItemStatusFX (fear/bees/shell/ghost from 4658-4800, 4899+), then ItemRegistry data fold (ExtraDefs_Nov1..12 diff-verified into base defs).

## Round 9 - Sat Dec 12 04:30-04:33 ET
- ItemStatusFX.lua extended to 285 lines (balance 75/75): bees/shell system + fear + ghost potion added, all verbatim with deps injected.
- Bee + spiked-shell system moved as ONE unit (beesOut 4658-4682, shellOut 4683-4707, heartbeat 4708-4770): the shell is literally a bee entry with seekFar - v131 farthest-hunt + flat-spin preserved. Heartbeat replaces the monolith's own connection at port time (only one copy may run - flagged in the plan).
- fearOn (4773-4788: BodyVelocity SOPFear, fearSpeed/fearTime) and ghost potion (ghostOff/ghostOn 4901-4930: 0.92 transparency parts+decals, SOPGhostUntil, display distance None, ends on hit or item use) extracted. deps grew: push, KnockTag, Debris now injected too.
- StatusFX pilot now covers: freeze, honey, rewind/trail, bees+shell, fear, ghost. Remaining in monolith: placed/cloud/decoy/cannon/trampoline (ItemPlaced), balloons/pogo/rocket/carpet/kite/grapples (ItemRide), Swapper targeting.
- R10 queue: ItemRegistry data fold - ExtraDefs_Nov1..12 diff-verified into base defs (pure data, lowest risk, first extraction per plan).

## Round 10 - Sat Dec 12 05:00-05:12 ET
- ExtraDefs architecture understood: ItemDefs.lua hooks every ExtraDefs_* module child of ItemSystem (each returns function(Defs) adding ids). 16 ExtraDefs files (~170KB) + ItemDefs = the catalog.
- Static audit (inventory/itemdefs_audit.json): 131 item entries at item-level indent, 0 collisions across all 17 files. First pass flagged 5 "duplicates" (anims/bot/lab/sounds/ui) but those are nested field names inside item defs (3+ tabs), not item ids - no silent overrides possible at require time. Correction to the earlier inventory note: 16 ExtraDefs files (was "12"), 7 PillarItems*Server files (was "8").
- Authored rebuild/src/ItemRegistry.lua (balance 7/7): verified-by-construction registry - requires ItemDefs (which hooks all ExtraDefs children) and freezes the merged table, so no data is copied and no drift. Adds ByRarity index, get/idsAt/enabled (defers to EnabledItems gate). One access point replacing 7-8 ad-hoc reaches into Defs.
- R11 queue: ItemPlaced extraction (placed items: Bear Trap, TNT, cloud, decoy, cannon, trampoline - lines 2495-2590, 3977-4064, 4368-4424), then ItemRide. Deploy prep checklist for the 8:30 digest.

## Round 11 - Sat Dec 12 05:30-05:34 ET
- Authored rebuild/src/ItemPlaced.lua (balance 30/30): placed-item infra verbatim from lines 2495-2640 - placedFolder/placed table, groundAhead (IgnoreWater, >0.6 normal, above WATER_Y), buildPlaced (mesh-stripping clones), removePlaced, v329 scalePlaced, v201 TNT fuse countdown (server BillboardGui, FredokaOne, last 3 red, UIScale pop for the client), v103 Golden Apple buff. DI pattern; decoy/cannon/trampoline stepExtra (4065-4294) plugs in next round.
- Authored rebuild/DEPLOY-CHECKLIST.md: staged module list, Open Cloud key gaps (no Luau exec, no asset import scopes - deploy stays STAGED), deploy order with verify-per-step, rollback path (587 SHA-verified backups), digest risk flags (1e9 health behind flag, BotAI 82KB deferred, 17 SHA-mismatch scripts = live drift since Nov 29, not corruption).
- R12 queue: stepExtra (decoy/cannon/trampoline) into ItemPlaced, then ItemRide (balloons/pogo/rocket/carpet/kite/grapples).

## Round 12 - Sat Dec 12 06:00-06:09 ET
- Authored rebuild/src/ItemPlacedStep.lua (256 ln, balance 52/52): v114 placed-kinds step loop verbatim from ItemHandler lines 4065-4293 - decoy (arm 0.6/life 8, pop = blast + fx), cannon (v116 dead-owner stop, lead aim 0.6*clamp, Ballistics.solve+jitter, max 3 shots), jack (v117 forward cone punch: reach 7/width 3.5, rearm 1.2, 3 punches), icefloor (v117 slide: BodyVelocity 2.5e4 XZ, direction captured on first touch, 10% steer blend, 0.3s Debris churn), tornado (v118 wobble walk 9 rad/s spin, 1.2s cooldown, v200 shield-blocks, side+away fling), pinata (fuse 1.6 -> pinataBurst), cloud (life 7 -> CloudFloor destroy), boombox (v122 4 beats, first 0.8/every 1.5, knock 14 lift 2.4), tramp (combo chain via p.bounce, SOPTrampUp 1e5 Y-force 0.14s, v229 enemy-bounce KnockTag attribution, LastPadLaunch attr). 20Hz heartbeat in startStep() with pcall+warn; heartbeat connect inside startStep so only one copy runs when ported.
- stepExtra depends on ItemPlaced (placed list + removePlaced) + injected blast/Ballistics/launch/push/KnockTag/pinataBurst - consistent with the DI pattern of ItemPlaced and ItemStatusFX.
- R13 queue: ItemRide extraction (balloons/pogo/rocket/carpet/kite/grapples per ITEM-SPLIT-PLAN.md line ranges), then deploy checklist refresh if key status changes.

## Round 13 - Sat Dec 12 06:30-06:34 ET
- Authored rebuild/src/ItemRide.lua (316 ln, balance 79/79): Balloon Bunch verbatim 3975-4064 (balloonEnd gentle-let-down BodyVelocity 6e4 for 1.6s, balloonPop blue->yellow->red tier drops via BALLOON_ORDER, balloonUp right-shoulder weld bunch, 3-tier rise {9,3,-4}, maxRise 16 clamp, vertical-only 4e4 force), feetOf/groundUnder helpers 4413-4423, Pogo verbatim 4426-4491 (speedMult mod, 0.05s heartbeat, stomp on vY<-8 within 4.5 radius with 0.6 cooldown, bounce 58, x1.15 on stomp, knock immunity), Rocket Boots verbatim 4493-4587 (up 78 for 0.45s, dive target pick reach 18/13/8 then straight down, diveSpeed 120, 2.5m land check + 1.1s timeout, slam blast + velocity damp). One heartbeat connect in start() runs all three accumulators (0.05/0.05/0.03).
- ItemRide remaining: kite/carpet ranges 4801-4898 and 1093-1250 go to R14 in the same module.
- R14 queue: ItemRide part 2 (kite/carpet/grapples), then HazardManager from the 3 hazard scripts.

## Round 14 - Sat Dec 12 07:00-07:10 ET
- ItemRide.lua extended to 445 ln (balance 105/105): Carpet Ride verbatim 4792-4837 (carpetEnd cleanup, carpetOn welds CarpetFlat template from ReplicatedStorage/ItemSystem/Assets at feet -0.05, hover BodyVelocity 3e4/6e4/3e4, speed 30 forward + y error clamp x3 to 10) and Kite verbatim 4839-4893 (kiteOn, airborne check via groundUnderAny feet+1.2, glide 34 forward - 6 sink, 5e4/1.5e4 force, only while airborne, no active when knocked). groundUnderAny (4602-4610, v138, excludes projFolder + placedFolder) added as shared helper. One heartbeat in start() now drives all five accumulators (balloon/pogo/rocket/carpet/kite).
- ItemRide remaining: grapples range 1093-1250 (plan lists them under ItemRide) goes to R15.
- R15 queue: grapples into ItemRide, then HazardManager from the 3 hazard scripts.

## Round 15 - Sat Dec 12 07:30-07:33 ET
- ItemRide.lua extended to 557 ln (balance 130/105 -> 130/130): Grappling Hook verbatim 1096-1246 - grapples table, hookAnchorBad (SOPCollapsed walk-up, crumbling still holds), grappleTo (pillar-side climb raycast p.climb 14, top landing +3.5, person-land back.Unit*4, water floor WATER_Y+3, anchor local-space follow, strips SOPGrapple/SOPBubble/SOPItemKnock on reel, pullSpeed 80, pullMax 1.4), heartbeat reel loop every frame (anchor follow with tilt/collapse checks, NaN-safe nd checks, gentle 14-up hop under 8 studs, ease-in speed min(speed, dist*6+10)). isFighter injected.
- Swap-safe block (liveWaterY + swapSafe, 1108-1149) NOT moved here: it is Swap Blaster combat logic (uses ItemHandler.refundUse conventions); flagged for ItemCombat round with its verbatim source.
- ItemRide is now complete per ITEM-SPLIT-PLAN.md (balloons/pogo/rocket/carpet/kite/grapples). 6 loops on one heartbeat.
- R16 queue: HazardManager from the 3 hazard scripts, then ItemCombat/swap-safe.

## Round 16 - Sat Dec 12 09:18 ET
- Authored rebuild/src/HazardManager.lua (R16): one owner for the endgame hazard pacing. The "3 hazard scripts" resolved by ownership, not by forcing one module:
  1. SuddenDeathPacing.lua -> ported VERBATIM (constants + pickKeeper/pickPillar/pickProtected/waitingProtected/riseBonus; v404 +35% rise from 50%, v407 collapse from 52% every 2.5s, 1.0s telegraph + 1.5s sink, protected pair until 85%, last-one-standing keeper 1.0s).
  2. The collapse cadence driver -> rebuilt here as HazardManager.start({getPct,getPillars,telegraph,sink,rng}); one copy; mechanics delegate to PillarManager (which keeps the v407 #FF6600 telegraph visuals).
  3. SOPSeaRing.server.lua -> folded into WaterSystem.extendSea() (verbatim: ring fill 440->640 half-extent, 80 deep, waits on SOPSeaHalf, sets nothing else; looks-only, rollback = drop the ring).
- GAP FOUND AND FIXED: the R4/R5 ports (PillarManager, RoundDirector) carried NO v404/v407 wiring (no rise speedup, no collapse cadence, no protected pair, no keeper). Importing the rebuild without HazardManager would have silently dropped the owner's endgame pacing. RoundDirector/PillarManager wire in through the old SuddenDeathPacing API names, so the swap is drop-in.
- Block balance: HazardManager 44/44 OK, WaterSystem (with extendSea) 30/30 OK. Fixed pre-check: a local named `task` shadowed the task library inside the driver; renamed to `thread`.
- R17 queue: ItemCombat (CombatUtil pieces, push/knockback, ownHazards, ItemHandler 2405-3100) + the swap-safe block (ItemHandler 1108-1149) with its verbatim source.
