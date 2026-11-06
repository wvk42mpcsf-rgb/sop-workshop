# SOP roster revamp - per-item status (as of v730, 2026-11-05 ~8 PM ET)

> **Note:** `ServerScriptService.ItemHandler.lua` and `StarterPlayerScripts.ItemClient.lua` full sources on this branch are PRE-v731 (see README's first section for base versions, patches, and expected v731 hashes). ItemHandler v731 change touches the shared projectile broadcast only; the per-item statuses below are unaffected.
Legend:
- PUBLISHED REWORK: reworked and live in SOP Test (private). Version noted.
- UNCHANGED: audited against the design roster; live mechanics already match. VFX-quality and mobile/runtime fit NOT verified (no live session possible).
- PARKED (NOT LIVE): implemented on this branch, held for the owner's visual-preview verdict. Files carry a PARKED banner.
- HELD: needs an owner decision before any implementation.

## PUBLISHED REWORK (18 items)
v724: Hookshot (refund on refused shot), SwapBlaster (full-body landing clearance + cancel/refund), Bola (grace refuse-before-spend + knock-break), KickMeSign (strong-knock consume, dedicated SOPKick attrs), GullCall (lock at call).
v726: TornadoJar (recapture grace + max 3 caught).
v727: SlamHammer (airborne whiff + refund; Tide Wave slot release).
v729: GlueBottle (tiny hops instead of no-jump; jumpMult 0.4).
v730: SnowPlow (early release re-press), ZiplineGun (two-support follow + live-rope rider lifecycle), RopeLadder / SkyStairs / UpdraftVent (support-follow), CloudBottle (underfoot rescue 3.5 s), BounceHelmet (per-target bonk cooldown), FreezeRay (refreeze grace + refund), RubberBall (unique-surface power), MirrorDecoy (replays owner's captured path), BubbleWand (steerable escape, escape 5 vs drift 6.5).
v730 PARTIAL: BearTrap - mechanics live (knock-free, server countdown/free events); the client countdown billboard + free cue are PARKED visuals, not live.

## PARKED (NOT LIVE) - visual candidates awaiting the owner's verdict
- AimIndicators.lua: continuous trajectory line rendering (owner direction: straight line + drop, no dots).
- AimCore.lua: Longbow arc indicator from the live ballistic sampler.
- AimCrosshair.lua: v725 per-item-type reticle shapes (owner rejected the look; parked, live reverted in v728).
- StarterPlayerScripts.CombatItemsClient.staged-visual.lua: BearTrap countdown billboard + broke-free cue.
- StarterPlayerScripts.LabItemsClient.staged-visual.lua: MagmaWrench geyserWarn telegraph handler.
- ServerScriptService.LabItemsServer.staged-visual.lua: MagmaWrench warn-ahead timing (ships ONLY with the telegraph; damage shifts +0.45 s).
- Also held for the same gate (not yet implemented): FlashBomb whiteout opacity cap, FireworkRocket burst rings (replace star burst).

## UNCHANGED (55 items, mechanics verified against the design roster)
Lasso, BowlingBall, CometGauntlet, ShockwaveDrum, TideWave, FrostAxe, ThunderBat, StompBoots, AnvilDrop, ThunderCloud, GrabbyHand, BumperPost, TripWire, FryingPan, WindUpChomper, CactusSuit, SpudBomb, StickyBomb, SmokeBomb, IronAnchor, LifeBuoy, WreckingBall, WhoopeeCushion, BlinkCrystal, RecallBell, WarpPads, PlankBridge, RewindHourglass, Trampoline, HoverBoard, PogoStick, ClimbingClaws, MoonMilk, Jetpack, BalloonBundle, FrogCharm, DashBoots, SpringBoots, CloudWalkers, PoleVault, PillarPop, Shield, BananaPeel, JellyWall, ShadowKnife (rename deferred), SpringGlove, GustFan, BlackHoleBomb, TurboSoda, Fireball, WindSword, PhoenixFeather, SwingHook, PillarCannon, LaunchPad, MagmaWrench (mechanics live; the sequential-geyser landing telegraph is the PARKED part).

## HELD
- Longbow trajectory LOOK (arc is parked; owner verdict pending on the line concept).
- Renames (Shadow Tag, Zipline Spool, Wind Baton): deferred per the Snap Pad precedent.

Counts: 18 published-rework items + BearTrap partial + 55 unchanged (incl. MagmaWrench mechanics) + parked/held visuals = all 79 roster ids classified. Not verified anywhere: live-session behavior, VFX quality, mobile fit.
