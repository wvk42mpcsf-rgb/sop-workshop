# SOP v1004 - rotation pool + handler audit (FOR TAB)

Static audit of the live **SOP Test** place, version **v1004** (pulled 2026-11-10 ~5:50 PM ET through the owner's Open Cloud read route; place last published 5:23 PM ET). No game changes were made. Everything below is static code/instance evidence, not a client playtest - where something needs an in-game look, it says so.

> **v1005 update (Nov 10 ~6 PM ET):** v1005 changed only 3 scripts (Necromancer, SOPEconomyNov10Server, SOPDamagePercentClient - Tab's own bug sweep). Pool, Gull Call, and feel findings here are unchanged. See `audits/v1005_2026-11-10/V1005_DELTA_AND_LEAVE_SWEEP.md`.

Companion files:
- `live_scripts_manifest_v1004.csv` - path, class, byte size and SHA-256 of all 1,646 scripts in the published place, so repo copies can be diffed against live.
- `../../tools_for_tab/SOPStartupAudit.lua` - a proposed drop-in startup check (review it here on GitHub first; no installation has happened or is implied).

---

## Finding A (release-relevant): the live round pool is 13 Tools, not ~90

`ServerStorage.Items` - the folder every item giver reads - contains **13 Tools** in v1004:

Bounce Pad, Boxing Glove, Bridge Roll, Bubble Trap, Grapple Plunger, Hover Board, Party Balloon, Pop-Up Fort, Pufferfish, Reel Rod, Shockwave Orb, Soap Bar, Whale Call

That is the 12-item Nov 9 set plus Hover Board. The other **82 Tools** (all 13 core items, all combat, all movement, all Nov 7) sit in `ServerStorage.ShelvedItems_Nov9`.

Every handout path found reads **only** `ServerStorage.Items`:
- `ServerScriptService.RoundSystem` lines 77-91 - the locked give (`ITEM_INTERVAL = 10`, line 43)
- `ServerScriptService.ItemPace5s` lines 28-37 - the extra midpoint give
- `ServerScriptService.CenterLootSpawner` line 96 (legendary orb), `BotManager` line 275, `ItemsV2Server` line 335, `Necromancer` line 35, `ClosingPillars` line 445

Runtime checks behind this claim:
- **No script moves Tools at runtime.** The only mention of `ShelvedItems_Nov9` anywhere in live code is the rollback comment in `ExtraDefs_Nov9` line 6. No `Parent =` assignment or clone targets the Items folder. The folder contents in the published place file are what the givers see.
- **All key givers are enabled.** `Disabled = false` for RoundSystem, ItemPace5s, CenterLootSpawner, BotManager, ItemsV2Server, Necromancer and ClosingPillars (checked on the instances, not inferred). The 618 disabled scripts in the place are version archives plus a few live-service scripts unrelated to item handouts.
- **Effective cadence:** RoundSystem's own give is 10 s; ItemPace5s (enabled) adds a give at the 5 s midpoint, so in practice an item lands about every 5 s - from the same 13-Tool pool.

So in v1004 as published, every item a player or bot receives in a round comes from those 13. All 95 item *definitions* still exist in `ReplicatedStorage.ItemSystem` (ItemDefs + ExtraDefs_*), so anything presenting the full roster (Index, tutorial text) describes items players cannot be handed this round.

The Nov 9 def header describes the shelving as the Nov 9 test setup, with rollback = "move these Tools out of ServerStorage.Items (and the shelved items back from ServerStorage.ShelvedItems_Nov9)". Whether the shelved state is the intent for release or leftover from focus-testing is a question for Tab/owner - no decision is needed from anyone right now; this is the evidence. If a change is wanted, it is a folder move, not a code change. A 30-second client round (watch what the 5 s giver hands out) would confirm what players actually get.

## Finding B (dormant binding gap): Gull Call's handler is never registered

`GullCall` (Epic, `ExtraDefs_Combat.lua:355`, mech key `cgull`):

- The def exists and points at mech `cgull`; the handler function exists at `CombatItemsServer.lua:1949` (`local function gullcall(...)`).
- **No assignment registers it.** The explicit `Lab.HANDLERS.<key> =` registrations at `CombatItemsServer.lua:1920-1944` cover 25 keys and omit `cgull`. The `CI.HANDLERS = { cgull = gullcall, ... }` table at `:1989` is never read: the only `CI.HANDLERS` reference in the file is its own definition, and no other live script reads `_G.SOPCombatItems` (checked every live script for `SOPCombatItems`, `CI.HANDLERS`, and any string-keyed `HANDLERS["cgull"]` - none).
- **Registration order is not the cause:** `LabItemsServer.perform` (`:739`) resolves `HANDLERS[def.lab.mech]` at call time, so a late registration would still work. This binding simply never happens in the v1004 code.

What this means, stated precisely: this is a **statically verified missing binding**, not a client-reproduced failure (we cannot run a client). If the code path is followed as written, a Gull Call use reaches `Lab.perform`, finds no handler and returns false before any consume/cooldown - no effect and nothing spent server-side; any client-side feedback on that false return is unverified. It is dormant right now only because the Gull Call Tool is in the shelved folder (Finding A); if the Tool is moved back into the pool, this becomes a live dead item. This matches the "item sometimes does nothing" symptom class the owner reported, but we have not shown it is the cause of any specific incident.

Suggested fix (NOT applied - no game edits from our side): add `Lab.HANDLERS.cgull = gullcall` next to the other registrations, or replace the hand-maintained list with a merge loop over `CI.HANDLERS` so the two tables cannot drift again. The proposed `SOPStartupAudit.lua` flags this class automatically at server start.

## Finding C (informational, code health)

- **Orphan handler:** `cyclone` (CycloneMachete) is still registered (`LabItemsServer.lua:733`) but no def references it - dead code, harmless. Same for the `Sword`/`CycloneMachete` rows in `ItemFeel.HIT`/`COLOR`.
- **Hit-feel coverage vs the live pool (corrected Nov 10, evening):** `ItemFeel.HIT` has 27 keys; 2 are stale (`Sword`, `CycloneMachete` - both removed from the roster at v360), the 25 others match exactly the 25 defs in the ItemDefs module, and **none of the 13 Tools in the live round pool** (12 Nov9 ids + HoverBoard) **has a Feel entry**. An earlier version of this audit said live items therefore render the generic `"medium"` class via `Feel.class`/`Feel.confirm` (LabItemsClient.lua:517,564) - **that was wrong.** Nov9 knocks never touch the Feel pipeline: they go through their own remote (`Nov9ItemsFX`, fired at PillarItemsNov9Server.lua:98) to `PillarItemsNov9Client.n9hit` (:485), which draws bespoke feedback per knock - white hit flash, streak, impact bursts + rings, victim shake + FOV punch + impact frame, attacker shake + FOV punch + 0.07 s hit-stop - with per-item impact sounds for 4 of 12 items (BoxingGlove, ShockwaveOrb, ReelRod, PopUpFort; the other 8 share a default `Pow`) and a palette for all 12 (:41-45). So there is **no live functional gap** in hit feedback. The real differences from the v287 feel system are: one `power >= 90` big/small threshold instead of 4 weight classes, and 8 of 12 items sharing one impact sound instead of per-item sound sets. If "items feel dull" feedback persists, the place to extend is `n9hit` (more per-item impact sounds, finer weight steps), not `ItemFeel.HIT` - those entries would only matter if a Nov9 id is ever routed through `Feel.hit`. HoverBoard has no hit feedback in either system, which is expected for a movement item. (Static evidence, not Studio-tested.)

## Resolved since the v1004 analysis doc (PR #5)

- **Icons:** all 85 `SOPIcons` asset thumbnails now return `Completed` from Roblox's thumbnail API (42 were `Pending` at ~5:30 PM ET - generation lag, not moderation or broken uploads). An in-client look is still the only full proof, but no asset is stuck.
- **TEST_MODE:** unchanged - `RoundSystem` still has `TEST_MODE = true` in v1004 (known pre-release config item, confirm production intent before release).

## Roster numbers (v1004, from the defs themselves)

95 defs total: ItemDefs 25 (13 core + 5 lab + 3 lab round-4 + 4 overhaul additions: FireworkRocket/RubberBall/JellyWall/MirrorDecoy - verified by counting `Defs.Items` keys after its three merge loops run; `Defs.LabOrder` lists exactly 5 lab ids and CycloneMachete was removed at v360), ExtraDefs_Combat 27, ExtraDefs_Movement 27, ExtraDefs_Nov7 4, ExtraDefs_Nov9 12.
77 defs declare a `lab.mech`; 77 handler functions exist; 76 of the 77 mech keys are actually registered (Finding B is the one gap).

*Audit method: place pulled via asset-delivery, scripts extracted with lune 0.8.9, defs/handlers/Tools cross-referenced by script, and instance properties (`Disabled`, folder membership) read from the place file itself (reproducible with `tools_for_tab/sync/`). Handler registration was verified against actual assignment statements and runtime lookup paths, not just function existence - that is why Finding B survives a naive grep.*
