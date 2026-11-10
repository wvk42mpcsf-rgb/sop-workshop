# SOP - Full-Depth Current-Game Analysis (pre-release)
**For Tab** | Prepared by Instinct | November 10, 2026, ~5:45 PM ET
**Basis:** static analysis of the live private SOP Test place at **v1004** (published Nov 10 ~5:23 PM ET - the build is moving, recheck before acting), its full script tree (1,646 scripts), and Roblox's public thumbnail API for icon assets. Instinct cannot run a Roblox client, so nothing here is live-gameplay verification: it is code/model/asset evidence plus owner feedback relayed through Instinct. Where the review could not verify real-client testing of the post-v723 changes, that is a limit of this review, not evidence testing did not happen - a client playtest pass is the way to confirm.

---

## 1. Executive summary

The game moved a lot since the last GitHub records (v723 / v747-era): tutorial, economy ladder, a 17-blessing balance pass with a kill switch, Luck Obby, lobby arena screen, sea/water rework, analytics funnel, and 12 new items are all live in v1004.

**Release configuration checks:**
1. TEST_MODE = true at `RoundSystem.lua:38` (rounds can start with 1 real player; `MIN_PLAYERS` evaluates to 1). Already on the pre-release list - confirm the intended production value and flip if needed.
2. DevKitGrant - owner-only kits + rolls top-up (owner UserId only). Reads as a deliberate dev tool; confirm it should stay after release.
3. PolicyGate (regional paid-random-item blocks): the code is structured to fail closed (pcall around PolicyService plus bounded retry per its own comments). Confirm the shop GUI actually blocks purchases in a live client.
4. Client playtest pass with the in-game tools that already exist (`/tc cycle`, `/tc auto`, `/tc report` in SOPTestItemCycle; `/sopadebug` for analytics). Our review could not verify any client testing of the v723+ changes.

**Design items (tied to owner feedback that items feel dull/unreliable):**
5. The random rotation draws from ~90 items (13 core + 5 Lab + 3 LabR4 + 27 combat + 26 movement + 4 Nov7 + 12 Nov9, defined in ItemDefs plus four ExtraDefs modules), with rarity weights (Common 10 / Rare 6 / Epic 3) spread over all of them - any one item appears rarely, so players can't build the "I know what this does" moments that make items feel good. Options: a curated proven core pool + a weekly featured item, or rebalanced weights - a design call, not a bug.
6. Game feel is uneven across the pool by construction: ItemFeel's custom hit classes/palettes cover 27 items (ItemFeel.lua HIT/COLOR tables); everything else falls back to a generic "medium" hit class. Feel parity on the kept pool is a client-only, low-risk "not dull" upgrade.
7. Several item-path features are explicitly marked untested in code comments (e.g., the knock-confirmation pop, ItemHandler.lua "CANDIDATE (untested)" block). A startup audit that warns when any def's kind/mech has no registered handler would catch missing registrations; it would not catch handlers that exist but misbehave - that still needs the client pass.

## 2. What's verified in the current build (v1004)

- **Core loop:** intermission 15 s -> fighters placed frozen -> GO (one random item each) -> random item every 10 s to players and bots (bag cap 6) -> water rises over 120 s (terrain water core 480x480 + ring to 724) -> water speeds +35% from 50% -> Pillar Collapse from 52% (one outer pillar every 2.5 s, 1 s telegraph, 2 protected until 85%) -> Closing Pillars step 11 studs inward every 14 s -> draw window 30 s after the rise -> last-one-standing tiebreak. (RoundSystem, SuddenDeathPacing, PillarCollapse, ClosingPillars.)
- **Arena:** 12 outer pillars on a ring ~170 studs from the center pillar, inside a ~710x710 walled sea (schematic: docs/arena-schematic-v1004.png in this branch, drawn from place coordinates - not a gameplay screenshot).
- **Items:** ~90 in rotation. Item pushes route through `ItemHandler.push` (BodyVelocity, power up to 56 on a full Longbow draw, Tank takes 0.5x, Shield/parry/hex/burrow gates) via the shared handler layer - kit abilities, bots, and pillar collapse use their own movement code, which this review did not fully audit. Server-authoritative activation with shared gating (in-round, post-GO, frozen/silenced, uses left) via `_G.SOPLabItems.HANDLERS`; the sampled def keys resolve to handlers (all 12 Nov9 mech keys, all 27 combat mech keys).
- **Economy (EconomyNov10 + switch):** KO 50 (15 s attribution window, bots count), 1st 100 / 2nd 50 / 3rd 25 / draw 50 / play 10 (must move 10+ studs or fight - anti-AFK), Double Coins x2 / VIP x1.5 rounding to 5.
- **Blessings:** 17 rebalanced via one config (BalanceNov10Config) with a kill-switch BoolValue restoring previous numbers instantly - a good release-safety pattern worth repeating elsewhere.
- **Lobby/meta:** daily spin wheel, Luck Obby (2x luck orb, 5-min cooldown), arena live screen, daily rewards/quests, 4-card new-player tutorial (once per account, kill switch), analytics funnel (AnalyticsService, read-only).
- **Icons:** 43 of 85 SOPIcons asset ids return completed thumbnails from the public API (the set reads cohesive and on-style); 42 return "Pending". Pending is not proof of failed or unmoderated assets (thumbnails lag) - but if icons show blank in game, this is the first place to check; GUIs have drawn fallbacks by design.

## 3. Code-level findings (with where to look)

1. **TEST_MODE still on** - `RoundSystem.lua:38`. Also makes `MIN_PLAYERS` evaluate to 1 while set. Release configuration check.
2. **Knock feedback is marked untested** - the "+knockback" confirmation pop to the attacker is a `CANDIDATE (untested)` block in `ItemHandler.push` (fires only for player knockers, deduped by a boot+seq). If the pop feels absent or doubled in game, this untested path is one candidate explanation - confirm in a client pass.
3. **Feel coverage is a partial table** - `ItemFeel.HIT`/`COLOR` name 27 items; the rest default to generic medium. Extending the table to the kept pool is low-risk (client-only visuals).
4. **Handler coverage is string-keyed across servers** - defs in ItemDefs plus four ExtraDefs modules map to handlers in LabItemsServer, LabItemsR4Server, CombatItemsServer, MovementItemsServer, MeterItemServer, PillarItemsNov9Server. All sampled keys resolve today, but nothing checks that at startup: a startup audit (`warn` on any def whose kind/mech no server claims) would catch missing registrations as items are added or renamed; it does not prove handlers run correctly.
5. **Water/death pacing** - drown takes 3 s (`WaterDeath`), respawn 0.6 s; the 120 s rise + collapse at 52% + closing pillars from early means constant pressure. Whether the owner "boring" feedback comes from item feel, round pacing, or both is a playtest question - static numbers cannot answer it.
6. **Repo/place hygiene:** 1,180 of 1,646 scripts are ServerStorage archives (SOPv###_Removed / SOPovnB_Removed_ck1-6), inflating the ~41 MB place. GitHub docs stop at v635-723; a CHANGELOG catch-up would keep handoffs honest.

## 4. Player journey read (from the code path)

- **First session:** 4-card tutorial (once per account) -> starter pick (StarterPickServer) -> roll cutscene. Once-per-account tutorial has a kill switch.
- **Round loop:** intermission -> frozen placement -> GO with one random item -> a new item every 10 s, bag cap 6, so players triage ("drop what?"). That tension works only if items are readable at a glance - which loops back to the feel/readability items above.
- **Aiming:** the code includes world-space arcs/landing rings, lanes/cones, and an AimCrosshair module. Documented owner preference (Nov 5): BedWars-style in-world previews (continuous line for the Longbow, arcs for throws, lanes/cones for area), and per-item-type center-screen crosshair shapes were rejected. Which of these is actually live per item needs a client check; the code's presence alone does not confirm the preferred behavior.
- **Endgame:** collapse + closing pillars funnel onto few pillars, with last-one-standing as the tiebreak after the 30 s draw window. Whether draws feel rare in practice needs round data (the analytics funnel may already capture it).
- **After:** KO/placement cash + Double Coins/VIP multipliers feed rolls; lobby has spin wheel, Luck Obby, arena screen, quests.

## 5. Ideas worth stealing (mapped to systems that already exist)

1. **Blade Ball's one-button timing drama** -> a targeted Hot Potato mode that locks on and speeds up per pass (HotPotatoServer exists - a variant, not a new system). Pure endgame tension, readable by kids.
2. **Hive PILLARS' one-obvious-thing rule** -> the stated Nov 9 direction; make it the bar for which items stay in the rotation. If a tooltip needs two lines, it's two items or it's cut.
3. **BedWars' appointment events** -> Closing Pillars already fires every 14 s; give it the v681-style pop-up/horn treatment so rounds feel directed ("pillars close in 10...").
4. **Fall Guys' podium moment** -> WinnerCrown exists; a top-3 walkout + crown drop is sequencing, not new art. Makes the arena screen worth watching.
5. **Featured-item pedestal in the lobby** (Blox Fruits/Pet Sim style visible progression) -> sits next to the spin wheel (LobbyChampions precedent), rotates weekly, and doubles as item literacy for new players.

## 6. What still needs a real client (suggested Tab playtest list)

`/tc cycle` + `/tc report` for every item firing and refunding; water edge/fog check on mobile; aim-preview behavior per item on touch (see section 4 - owner prefers in-world previews, not crosshair shapes); tutorial once-per-account + SKIP; shop odds popup + regional block messaging; a full round at 8+ players for collapse/closing/water interplay, endgame perf, and draw frequency.

## 7. Suggested pre-release shape (Nov 11-13)

- **Nov 11:** client playtest (section 6), handler self-check, feel-table extension for the kept pool.
- **Nov 12:** confirm TEST_MODE + DevKitGrant intent, odds popup + policy messaging in a live client, icon check in game, CHANGELOG catch-up.
- **Nov 13:** go public on owner's call; analytics funnel live from minute one; hold a hotfix window.

*Read-only analysis of v1004; no game changes were made. Recommendations only - sequencing and design calls belong to the owner and Tab.*
