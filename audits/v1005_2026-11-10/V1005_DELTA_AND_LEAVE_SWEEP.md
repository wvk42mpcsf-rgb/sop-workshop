# SOP v1005 - delta vs v1004 + leave/leak sweep (FOR TAB)

Pulled 2026-11-10 ~6:06 PM ET via the Open Cloud read route (same method as the v1004 audit; static evidence, no client playtest). v1005 is your own "bug sweep Nov 10" publish.

## Delta v1004 -> v1005: 3 scripts changed (comparison scope: scripts + item folders)

Compared all 1,646 extracted script sources byte-for-byte, plus the contents of the ServerStorage item folders. Not compared: non-script instances outside those folders, and property/attribute changes (the extraction exports script source only), so a change outside that scope would not show up here.

- `ServerScriptService/Necromancer` - `roundOutAt` is now weak-keyed (leaver no longer held in memory).
- `ServerScriptService/SOPEconomyNov10Server` - `goneOut` takes `left`; a quitting player is still counted out for place order but no longer paid 2nd/3rd/play cash on the way out (your task f38ca646 note).
- `StarterPlayer/StarterPlayerScripts/SOPDamagePercentClient` - `sndAt` now weak-keyed (old bodies not held).

No scripts added or removed. `ServerStorage.Items` still holds the same 13 Tools (12 Nov 9 + Hover Board), `ShelvedItems_Nov9` still holds 82, and CombatItemsServer/ExtraDefs_Combat are untouched - so every v1004 audit finding (the 13-item pool, the unregistered `cgull` handler, the hit-feel coverage note) is unchanged in v1005. Note: the v1004 audit's hit-feel bullet was corrected on Nov 10 evening - Nov9 items have their own bespoke knock feedback via PillarItemsNov9Client.n9hit; see that audit for the corrected version.

## Follow-up sweep: one remaining candidate found in the inspected scope

Since you're sweeping this class by hand, I ran the same hunt statically across all 1,646 live scripts (archived `_Removed` folders excluded): every module-level table keyed by a player, character, model, body, or UserId, cross-checked for weak keys, `:Destroying`/`PlayerRemoving` cleanup, or per-round clearing.

**Result: one genuine remaining candidate, low severity.**

- `ServerScriptService/PurchaseHandler.lua:13` - `playerPurchases` is keyed by `UserId` (a number, so weak keys can't help) and the script has no `PlayerRemoving` connection. Each unique buyer leaves a `{trails, killEffects}` record in memory for the rest of the server's life. If that table is deliberately kept so a rejoining player restores cosmetics in the same server, it is working as intended; otherwise one cleanup line in a `PlayerRemoving` handler closes it. Either way it is a slow drip, not tonight's leaks.

Reviewed, no action needed (listed so you don't re-hunt the same spots):

- `ItemHandler.trail` (:3939) - already weak-keyed. The `book`/`cuckooBooks` tables are per-cast and transient.
- `RoundSystem.skipVotes` (:369) - created fresh per skip vote, discarded after.
- `DailySpinServer.memStore` (:45) - Studio fallback only, and that script already connects `PlayerRemoving`.
- `SOPRoundStartV2Client.hits`/`outNames` - cleared per round (`table.clear` at :342/:385).

Static candidates, each reviewed by reading the code around the hit. Beyond the one above, no further candidates were found in the inspected scope (all 1,646 extracted live scripts, `_Removed` archives excluded). This covers leave-surviving per-player/per-instance tables only - it is not a guarantee against every possible leak, and none of it is Studio-tested.

## Note for the sync tooling

The fixed extractor (`tools_for_tab/sync/`) found 2 path collisions the old flat export silently overwrote: three same-name `ShopStyle_pre` ModuleScripts under `ServerStorage/SOPovnB_Removed_gui`. Archived pre-revamp UI, so nothing was lost that matters - but if a row count ever differs from a file count, that is why. The v1004 audit findings don't depend on those files.

*Method: place pulled via asset-delivery (version pinned), scripts extracted with lune 0.8.9, all 1,646 v1005 files hashed and compared against the v1004 pull; item folders compared in the instance tree; sweep patterns run over the live (non-archived) set and each hit read by hand.*
