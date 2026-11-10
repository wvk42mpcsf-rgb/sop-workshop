# SOP - Full-Depth Current-Game Analysis (pre-release)
**For Tab** | Prepared by Instinct | November 10, 2026, ~5:30 PM ET
**Basis:** static analysis of the live private SOP Test place at **v1004** (published today ~5:23 PM ET - the build is moving, recheck before acting), the place's script tree (1,646 scripts), and Roblox's public thumbnail API for icon assets. **No live playtest** - Instinct has no Roblox client, so everything here is code/model/asset evidence plus Nguyen's stated feedback, not gameplay confirmation. Code comments that cite owner directives are noted as provenance only, not verified authority.

---

## 1. Executive summary

The game has moved a lot since the last GitHub records (v723 / v747): tutorial, analytics, lobby arena screen, Luck Obby, sea/water rework, economy ladder, full 17-blessing balance pass, and 12 new items are all in v1004. The core systems (round loop, aim, knockback, feel) are more complete than the "boring/broken" verdict from Nov 8 suggests - the gap is now **verification and polish**, plus a few release gates.

**P0 - before release (Nov 13):**
1. `RoundSystem.lua:38` still has `TEST_MODE = true` (published v1004). With it, rounds start with 1 real player. It's on the pre-release list - confirm it flips before go-public.
2. DevKitGrant is live but owner-only (kits + 1000 rolls top-up for the owner account only). That's a deliberate dev tool, not a leak - just confirm it's wanted after release, since paying players stand next to it.
3. Real-client playtest pass: everything since v723 is effectively untested in a live client. `/tc cycle`, `/tc auto`, `/tc report` (SOPTestItemCycle) is built for exactly this - run it and record which items do nothing.
4. GitHub is ~280 versions behind the game. The repo stops at v635 exports / v723 handoff notes; Tab's v723->v1004 work isn't documented anywhere we can see. A CHANGELOG catch-up matters for handoffs.

**P1 - player experience (Nguyen's Nov 8 verdict: "boring", items "dull", "sometimes never rlly work"):**
5. Roster is now ~90 items in the random rotation (13 core + 5 Lab + 3 LabR4 + 27 combat + 26 movement + 4 Nov7 + 12 Nov9). That fights "quality over quantity": with rarity weights Common 10 / Rare 6 / Epic 3 spread over ~90 items, any specific item shows up rarely, players can't learn what items do, and weak items dilute the pool. Recommend a curated **round pool of ~20-24 proven items** (the rest shelved to ServerStorage.ShelvedItems or a rotating weekly subset) - this is the single biggest "feel" win available.
6. "Items sometimes never rlly work" is plausible from code: Nov9 items route through kind="lab" handlers in PillarItemsNov9Server (all 12 mech handlers present - good), but reliability depends on one handler per item across 4 different server scripts (ItemHandler, ItemsV2Server, CombatItemsServer, MovementItemsServer, LabItemsServer/R4, PillarItemsNov9Server). One missed `mech` key = a silent do-nothing item. A startup self-check that warns on any def without a handler would catch this class permanently (see section 5).
7. The aim system is already the BedWars-style standard Nguyen asked for (AimIndicators: dotted real-ballistics arc + true-size landing ring; AimCrosshair: white/gold, pulse on fire, no assist tells). Make sure every aimed item actually uses it - item-by-item check is worth 30 minutes of playtest.

**P2 - polish/retention:**
8. Water/sea visuals reworked Nov 9 (plain Roblox terrain water 1280x1280, fog edge, decor pushed out) - verify in game that the "blocky edge / split surface" complaints are gone.
9. Retention loop is now solid on paper (daily rewards, daily spin, quests, battle pass, luck obby, tutorial, analytics funnel). The analytics funnel (SOPAnalytics) is the tool to check whether the tutorial actually lifts day-1 retention after release - watch it.

---

## 2. Current state snapshot (v1004, verified from place)

**Core loop:** 15s intermission -> fighters placed on 12 outer pillars (ring radius ~170 studs) + 1 middle -> one random item every 10s (bag cap 6) -> water rises over 120s (+35% speed from 50%) -> Pillar Collapse from 52% (one outer pillar every 2.5s, 2 protected until 85%) -> Closing Pillars step inward every 14s from early in the round -> last one standing; 30s post-rise draw window.
**Arena:** verified top-down from the place model: 12 outer shafts + center pillar inside a 710x710 walled sea (map attached in PR).
**Items:** ~90 in rotation (full list in section 4). Tools built from parts (no uploads), knockback-only (no HP damage), every push through CombatUtil (protection, shields, freeze, Tank 0.5x knockback).
**Blessings:** 17, rebalanced Nov 10 via one config table (BalanceNov10Config) with a kill-switch BoolValue (BalanceNov10) that restores v999 numbers instantly - good release-safety pattern.
**Economy:** KO 50 (15s attribution window) / 1st 100 / 2nd 50 / 3rd 25 / draw 50 / play 10 (anti-AFK move-or-fight check); Double Coins x2 / VIP x1.5 round to nearest 5. Cash -> rolls (Common 10 / Rare 6 / Epic 3 weights), RELEASE code path, PolicyGate regional paid-random-item blocks with fail-closed + retry.
**Lobby/meta:** Daily Spin wheel (3D lobby wheel + GUI), Luck Obby (2x luck orb, 5-min server-locked cooldown), arena live screen (round state + kill feed), daily rewards/quests, invite rewards, BrainrotUI rewards panel, how-to-play + new 4-card tutorial (once per account, NewPlayerTutorial kill switch).
**Analytics:** SOPAnalytics (AnalyticsService, read-only, pcall-wrapped) - onboarding funnel + low-volume custom events.
**Bots:** full bot roster (names, AI, backpacks) fill rounds; KO on a bot pays same 50.

## 3. Verified release gates

| Gate | State in v1004 | Note |
|---|---|---|
| TEST_MODE | `true` (RoundSystem.lua:38) | Must flip before public release; on the pre-release list already |
| DevKitGrant | live, owner UserId only | Deliberate dev tool; confirm it stays post-release |
| PolicyGate (paid random items) | live, fail-closed + retry | Good; restricted users keep free roll path |
| Odds popup | present (per Nov 4 work) | Verify it opens from the current shop GUI in a live client |
| Age questionnaire / game name | not observable in code | Confirm with owner |
| GitHub CHANGELOG | stale (v723-era) | Catch up for handoff hygiene |

**Icon assets:** 43 of 85 SOPIcons ids return completed thumbnails (the set looks cohesive and on-standard - glossy cartoon, distinct shapes); 42 still return "Pending" from the thumbnail API. Pending is not proof of a failed or unmoderated asset (thumbnails lag), but if icons show blank in game this is the first place to check; every HUD has a drawn fallback by design.

## 4. Item roster (as of v1004)

- **Core 13:** Shield, Longbow, Fireball, SlamHammer, Hookshot, PhoenixFeather, LaunchPad, GustFan, SwapBlaster, TurboSoda, BlackHoleBomb, BananaPeel, FreezeRay
- **Lab 5 + R4 3:** ThunderBat, FrostAxe, ShadowKnife, MagmaWrench, WindSword; BubbleWand, CometGauntlet, SpringGlove
- **Combat 27:** ShockwaveDrum, AnvilDrop, TornadoJar, BowlingBall, KickMeSign, IronAnchor, LifeBuoy, Lasso, WreckingBall, GlueBottle, StickyBomb, BumperPost, BearTrap, WhoopeeCushion, ThunderCloud, SmokeBomb, Bola, FryingPan, FlashBomb, GrabbyHand, SpudBomb, WindUpChomper, CactusSuit, TripWire, SnowPlow, TideWave, GullCall
- **Movement 26:** BlinkCrystal, CloudBottle, PlankBridge, SpringBoots, DashBoots, Jetpack, BalloonBundle, FrogCharm, PillarCannon, RecallBell, PogoStick, SkyStairs, ClimbingClaws, MoonMilk, ZiplineGun, WarpPads, UpdraftVent, HoverBoard, Trampoline, RopeLadder, SwingHook, StompBoots, RewindHourglass, CloudWalkers, PoleVault, BounceHelmet, PillarPop
- **Nov7 4:** LilyPad, PaperGlider, BubbleShield, ShortDash
- **Nov9 12:** ShockwaveOrb, BridgeRoll, BouncePad, BoxingGlove, BubbleTrap, SoapBar, ReelRod, PopUpFort, GrapplePlunger, Pufferfish, PartyBalloon, WhaleCall

All 12 Nov9 `mech` handlers verified present in PillarItemsNov9Server.

## 5. Code findings worth fixing (recommendations - nothing changed)

1. **Handler coverage self-check (high value, tiny).** At server start, iterate ItemDefs.Items and warn (`[ItemAudit] <id> has no handler`) if no server claims its kind/mech. Kills the "item does nothing" class of bug permanently. ItemsV2Server already has the def table; the four handler servers can register into a shared `_G.SOPItemHandlers` set.
2. **Curate the rotation.** Move unproven items to a `ShelvedItems` folder (the Nov9 pack already documents this rollback pattern) and keep ~20-24 in the round pool. Rotate a "featured item" weekly instead of growing the pool - every featured item is a content beat kids can actually find and learn.
3. **Rarity weights vs pool size.** Common 10 / Rare 6 / Epic 3 over ~90 items makes Epics ~1-in-several-rounds. If the pool stays large, weights need rebalancing; if the pool is curated, current weights are fine. Pick one.
4. **ServerStorage bloat.** 1,180 of 1,646 scripts are archived copies in ServerStorage (SOPv###_Removed, SOPovnB_Removed_ck1-6...). That inflates the 41 MB place file and every publish/download. Old versions live in git/Roblox version history - consider pruning to the last 2-3 archives. (Cosmetic, not a blocker.)
5. **`/tc` tooling is excellent - use its output.** `/tc auto` + `/tc report` already tracks "items never seen used". Wire that list into the bug list before release.

## 6. Player-experience read (code + owner's Nov 8 verdict)

- **First 5 minutes:** tutorial (4 cards, once per account) + starter pick + free rolls + daily reward + bots that fill the round. This is the right shape for kids; the risk is HUD overload (shop, roll, battle pass, index, inventory, daily, quests, spectate, settings, brainrot, luck obby, arena screen). Consider a "first session" HUD subset - tutorial already has the hook to do it.
- **Round pacing:** 120s rise + collapse from 52% + closing pillars from early = constant pressure; 15s intermission is snappy. Draw window 30s with last-one-standing keeps draws near 0. This is good - the boring complaint is about items/feel, not pacing.
- **Feel:** ItemFeel (hit-stop, camera kick, target flash, sparks, per-item sound sets) covers the 23 core/lab items; the ~67 extra items mostly fall back to generic feel. Feel parity across the pool is the fastest "not dull" upgrade after curation.
- **Aim:** already the requested standard (see summary #7).

## 7. Creative ideas worth stealing (mapped to SOP's constraints: no paid/UGC assets, BedWars-kit art bar, mobile-first, kid-friendly, knockback-not-HP)

1. **Blade Ball: one-button timing drama.** Its whole game is "ball comes, you tap at the right moment". SOP equivalent: a **Duel Ball / Hot Potato variant** that locks onto a player and speeds up per pass - pure timing, instantly readable, perfect for endgame 1v1s on the last two pillars. (HotPotatoServer exists - a targeted-ball mode is a variant, not a new system.)
2. **The Hive PILLARS: every item does ONE huge obvious thing.** That's the stated Nov9 direction - extend it to a **rule for the curated pool**: if an item needs more than one line of tooltip, it's two items or it's cut.
3. **BedWars: map events as appointment viewing.** BedWars trains players to watch the clock (diamond gen, bed destruction). SOP has the beats (closing pillars, collapse) but they're quiet - a **big readable "pillars close in 10s" horn + countdown** makes the round feel directed instead of slow. (v681 pop-up pattern exists; extend it.)
4. **Fall Guys: crowd spectacle.** Kill feed + arena screen exist; add **podium moments** (top 3 walk out, crown drops on winner) - WinnerCrown exists, so this is sequencing, not new art.
5. **Blox Fruits / Pet Sim: visible progression in lobby.** LobbyChampions exists; a **"this week's featured item/blessing" pedestal** next to the spin wheel ties the curated pool (idea 5.2) into the lobby.
6. **Brawl Stars: endgame circle.** Closing Pillars is already this - keep tuning cadence (14s) against water rise so the last fight lands on 2-3 pillars as collapse finishes.

## 8. What needs a real client (Tab playtest list)

1. `/tc cycle` + `/tc report` full pass - every item fires, feels, refunds correctly.
2. Water: blocky edges / surface split gone after Nov9 rework? Fog reads right on mobile?
3. Aim previews on touch: arc + landing ring on every throw item; no forced center crosshair anywhere.
4. Tutorial shows once for a fresh account, never for a veteran; SKIP works.
5. Shop: odds popup opens; restricted-region block message reads right; cash roll purchases fire.
6. Full round with 8+ players: collapse + closing pillars + water interplay; no pillar snaps home early; draw window triggers.
7. Mobile performance near endgame (all VFX + water + 12 players).

## 9. Suggested pre-release plan (Nov 11-13)

- **Nov 11:** playtest pass (section 8), handler self-check (5.1), curate pool (5.2), fix what playtest proves broken.
- **Nov 12:** flip TEST_MODE, decide DevKitGrant, odds popup + policy check in a live client, GitHub CHANGELOG catch-up, icon moderation check.
- **Nov 13:** ship private->public per owner's call; analytics funnel live from minute one; hotfix window held.

*Analysis by Instinct from the v1004 place file; recommendations only - no game changes were made.*
