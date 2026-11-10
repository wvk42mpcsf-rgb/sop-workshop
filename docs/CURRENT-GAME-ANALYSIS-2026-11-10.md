# SOP - Full-Depth Current-Game Analysis (pre-release)
**For Tab** | Prepared by Instinct | November 10, 2026, ~5:45 PM ET | **corrected ~6:00 PM ET same day**
**Basis:** static analysis of the live private SOP Test place at **v1004** (published Nov 10 ~5:23 PM ET - the build is moving, recheck before acting), its full script tree (1,646 scripts), and Roblox's public thumbnail API for icon assets. Instinct cannot run a Roblox client, so nothing here is live-gameplay verification: it is code/model/asset evidence plus owner feedback relayed through Instinct. Where the review could not verify real-client testing of the post-v723 changes, that is a limit of this review, not evidence testing did not happen - a client playtest pass is the way to confirm.

> **Correction (6:00 PM ET):** the original version of this doc said the round rotation draws from ~90 weighted items. A follow-up audit of the giver folders showed that is wrong for v1004 as published: the live round pool is **13 Tools** (the 12 Nov 9 items + Hover Board), picked uniformly, and the other 82 Tools are shelved where no giver reads them. Sections 1-3 below are corrected; the full evidence is in PR #6 (`audits/v1004_2026-11-10/`).

---

## 1. Executive summary

The game moved a lot since the last GitHub records (v723 / v747-era): tutorial, economy ladder, a 17-blessing balance pass with a kill switch, Luck Obby, lobby arena screen, sea/water rework, analytics funnel, and 12 new items are all live in v1004.

**Release configuration checks:**
1. TEST_MODE = true at `RoundSystem.lua:38` (rounds can start with 1 real player; `MIN_PLAYERS` evaluates to 1). Already on the pre-release list - confirm the intended production value and flip if needed.
2. DevKitGrant - owner-only kits + rolls top-up (owner UserId only). Reads as a deliberate dev tool; confirm it should stay after release.
3. PolicyGate (regional paid-random-item blocks): the code is structured to fail closed (pcall around PolicyService plus bounded retry per its own comments). Confirm the shop GUI actually blocks purchases in a live client.
4. Client playtest pass with the in-game tools that already exist (`/tc cycle`, `/tc auto`, `/tc report` in SOPTestItemCycle; `/sopadebug` for analytics). Our review could not verify any client testing of the v723+ changes.

**Design items (tied to owner feedback that items feel dull/unreliable):**
5. **The live round pool is 13 items, not ~90 (corrected).** Every giver (RoundSystem's 10 s give, ItemPace5s' midpoint give, CenterLootSpawner, BotManager, ItemsV2Server, Necromancer) picks uniformly from `ServerStorage.Items`, which in v1004 holds only the 12 Nov 9 items + Hover Board; the other 82 Tools sit in `ServerStorage.ShelvedItems_Nov9`, which no live script reads. All ~95 item defs still exist, so the Index/tutorial describe items players cannot be handed. If players only ever see 13 items, the "dull" feedback may be about repetition of the same few items, not the items themselves - that is a client/playtest question. Whether the shelving is intended for release or leftover from Nov 9 focus-testing is Tab/owner's call; the evidence and rollback note are in PR #6.
6. Hit-feel coverage vs the live pool (CORRECTED Nov 10 evening): ItemFeel.HIT names 25 defined entries (27 keys, two stale: Sword and CycloneMachete, removed at v360) and none of the 13 live-pool Tools has an entry - but live items do NOT render generic "medium". Nov9 knocks use their own remote (Nov9ItemsFX) to PillarItemsNov9Client.n9hit, which draws bespoke feedback per knock (hit flash, bursts, rings, shake, FOV punch, hit-stop) with palettes for all 12 and per-item impact sounds for 4 of 12. Remaining differences are optional sound design choices, not defects - 8 of 12 items share one default 'Pow' - plus single-threshold (power>=90) scaling vs the old 4 weight classes. Full trace in PR #6's corrected audit.
7. Handler wiring is string-keyed across six servers, and a full mech-key audit (PR #6) found it is already wrong in one place: Gull Call (`cgull`) has a def and a handler function but is never registered - clicking it would silently do nothing if its Tool were in the pool. A drop-in startup self-check that catches this class is in PR #6 (`tools_for_tab/SOPStartupAudit.lua`); it catches missing registrations, not handlers that exist but misbehave - that still needs the client pass.

## 2. What's verified in the current build (v1004)

- **Core loop:** intermission 15 s -> fighters placed frozen -> GO (one random item each) -> random item every 10 s to players and bots (bag cap 6) -> water rises over 120 s (terrain water core 480x480 + ring to 724) -> water speeds +35% from 50% -> Pillar Collapse from 52% (one outer pillar every 2.5 s, 1 s telegraph, 2 protected until 85%) -> Closing Pillars step 11 studs inward every 14 s -> draw window 30 s after the rise -> last-one-standing tiebreak. (RoundSystem, SuddenDeathPacing, PillarCollapse, ClosingPillars.)
- **Arena:** 12 outer pillars on a ring ~170 studs from the center pillar, inside a ~710x710 walled sea (schematic: docs/arena-schematic-v1004.png in this branch, drawn from place coordinates - not a gameplay screenshot).
- **Items (corrected):** ~95 defs exist (ItemDefs 25 + ExtraDefs 70), but the live round pool is the 13 Tools in `ServerStorage.Items` - the give is a uniform pick from that folder (verified in `RoundSystem.lua:77-91` and `ItemPace5s.lua:28-37`). Item pushes route through `ItemHandler.push` (BodyVelocity, power up to 56 on a full Longbow draw, Tank takes 0.5x, Shield/parry/hex/burrow gates) via the shared handler layer - kit abilities, bots, and pillar collapse use their own movement code, which this review did not fully audit. Server-authoritative activation with shared gating (in-round, post-GO, frozen/silenced, uses left) via `_G.SOPLabItems.HANDLERS`; a full audit of all 77 mech keys found 76 registered - the one gap is Gull Call (PR #6, Finding B).
- **Economy (EconomyNov10 + switch):** KO 50 (15 s attribution window, bots count), 1st 100 / 2nd 50 / 3rd 25 / draw 50 / play 10 (must move 10+ studs or fight - anti-AFK), Double Coins x2 / VIP x1.5 rounding to 5.
- **Blessings:** 17 rebalanced via one config (BalanceNov10Config) with a kill-switch BoolValue restoring previous numbers instantly - a good release-safety pattern worth repeating elsewhere.
- **Lobby/meta:** daily spin wheel, Luck Obby (2x luck orb, 5-min cooldown), arena live screen, daily rewards/quests, 4-card new-player tutorial (once per account, kill switch), analytics funnel (AnalyticsService, read-only).
- **Icons (updated 6:00 PM ET):** all 85 SOPIcons asset ids now return completed thumbnails from the public API - the 42 that showed "Pending" at ~5:30 PM were thumbnail-generation lag, not failed or unmoderated assets. An in-client look is still the only full proof icons render in game.

## 3. Code-level findings (with where to look)

1. **TEST_MODE still on** - `RoundSystem.lua:38`. Also makes `MIN_PLAYERS` evaluate to 1 while set. Release configuration check.
2. **Knock feedback is marked untested** - the "+knockback" confirmation pop to the attacker is a `CANDIDATE (untested)` block in `ItemHandler.push` (fires only for player knockers, deduped by a boot+seq). If the pop feels absent or doubled in game, this untested path is one candidate explanation - confirm in a client pass.
3. **Feel coverage vs the live pool (CORRECTED)** - `ItemFeel.HIT` covers 25 defined entries (plus 2 stale keys) and none of the 13 live-pool Tools, but Nov9 items do not default to generic medium: they have bespoke knock feedback via `PillarItemsNov9Client.n9hit` (dedicated `Nov9ItemsFX` remote). Remaining deltas: 8 of 12 items share one default impact sound; one `power >= 90` big/small threshold instead of 4 weight classes. Extending `ItemFeel.HIT` is optional hardening, not a fix.
4. **Handler wiring has one proven gap (updated)** - a full audit of all 77 `lab.mech` keys against actual registration statements found 76 registered; `cgull` (Gull Call) is never assigned into `_G.SOPLabItems.HANDLERS` (the `CI.HANDLERS` table that lists it is never read). Dormant only while Gull Call's Tool is shelved. PR #6 has the evidence, a suggested one-line fix (not applied), and a drop-in startup self-check so the next missing registration shows up in the Output window instead of in a player's hands.
5. **Water/death pacing** - drown takes 3 s (`WaterDeath`), respawn 0.6 s; the 120 s rise + collapse at 52% + closing pillars from early means constant pressure. Whether the owner "boring" feedback comes from item feel, round pacing, or the 13-item pool is a playtest question - static numbers cannot answer it.
6. **Repo/place hygiene:** 1,180 of 1,646 scripts are ServerStorage archives (SOPv###_Removed / SOPovnB_Removed_ck1-6), inflating the ~41 MB place. GitHub docs stop at v635-723; PR #6 adds a full v1004 script manifest (path/bytes/sha256) plus the sync scripts, so the repo can be diffed against live instead of drifting.

## 4. Player journey read (from the code path)

- **First session:** 4-card tutorial (once per account) -> starter pick (StarterPickServer) -> roll cutscene. Once-per-account tutorial has a kill switch.
- **Round loop:** intermission -> frozen placement -> GO with one random item -> a new item about every 5 s (RoundSystem's 10 s give plus ItemPace5s' midpoint give, both enabled), bag cap 6, so players triage ("drop what?"). That tension works only if items are readable at a glance - and in v1004 the triage is over the same 13 Nov 9-era items every round.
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

`/tc cycle` + `/tc report` for every item firing and refunding; confirm what the 5 s giver actually hands out in a round (code says: only the 13 Tools in ServerStorage.Items - PR #6 Finding A); water edge/fog check on mobile; aim-preview behavior per item on touch (see section 4 - owner prefers in-world previews, not crosshair shapes); tutorial once-per-account + SKIP; shop odds popup + regional block messaging; a full round at 8+ players for collapse/closing/water interplay, endgame perf, and draw frequency.

## 7. Suggested pre-release shape (Nov 11-13)

- **Nov 11:** client playtest (section 6), decide the release rotation (PR #6 Finding A), apply the Gull Call registration fix if the item stays (PR #6 Finding B), decide Nov9 impact-sound variety (8 items share one default 'Pow').
- **Nov 12:** confirm TEST_MODE + DevKitGrant intent, odds popup + policy messaging in a live client, icon check in game, CHANGELOG catch-up.
- **Nov 13:** go public on owner's call; analytics funnel live from minute one; hold a hotfix window.

*Read-only analysis of v1004; no game changes were made. Recommendations only - sequencing and design calls belong to the owner and Tab. Corrected 6:00 PM ET after the PR #6 audit; the uncorrected "~90 in rotation" version should not be used.*
