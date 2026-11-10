# SOP v1005 - delta vs v1004 + leave/leak sweep (FOR TAB)

Pulled 2026-11-10 ~6:06 PM ET via the Open Cloud read route (same method as the v1004 audit; static evidence, no client playtest). v1005 is your own "bug sweep Nov 10" publish.

## Delta v1004 -> v1005: exactly 3 scripts, nothing else

Compared all 1,646 extracted scripts byte-for-byte, plus the ServerStorage item folders:

- `ServerScriptService/Necromancer` - `roundOutAt` is now weak-keyed (leaver no longer held in memory).
- `ServerScriptService/SOPEconomyNov10Server` - `goneOut` takes `left`; a quitting player is still counted out for place order but no longer paid 2nd/3rd/play cash on the way out (your task f38ca646 note).
- `StarterPlayer/StarterPlayerScripts/SOPDamagePercentClient` - `sndAt` now weak-keyed (old bodies not held).

No scripts added or removed. `ServerStorage.Items` still holds the same 13 Tools (12 Nov 9 + Hover Board), `ShelvedItems_Nov9` still holds 82, and CombatItemsServer/ExtraDefs_Combat are untouched - so every v1004 audit finding (the 13-item pool, the unregistered `cgull` handler, the feel-table inversion) is unchanged in v1005.

## Follow-up sweep: the rest of this bug class is already clean

Since you're sweeping this class by hand, I ran the same hunt statically across all 1,646 live scripts (archived `_Removed` folders excluded): every module-level table keyed by a player, character, model, body, or UserId, cross-checked for weak keys, `:Destroying`/`PlayerRemoving` cleanup, or per-round clearing.

**Result: one genuine remaining candidate, low severity.**

- `ServerScriptService/PurchaseHandler.lua:13` - `playerPurchases` is keyed by `UserId` (a number, so weak keys can't help) and the script has no `PlayerRemoving` connection. Each unique buyer leaves a `{trails, killEffects}` record in memory for the rest of the server's life. If that table is deliberately kept so a rejoining player restores cosmetics in the same server, it is working as intended; otherwise one cleanup line in a `PlayerRemoving` handler closes it. Either way it is a slow drip, not tonight's leaks.

Checked and cleared so you don't re-hunt them:

- `ItemHandler.trail` (:3939) - already weak-keyed. The `book`/`cuckooBooks` tables are per-cast and transient.
- `RoundSystem.skipVotes` (:369) - created fresh per skip vote, discarded after.
- `DailySpinServer.memStore` (:45) - Studio fallback only, and that script already connects `PlayerRemoving`.
- `SOPRoundStartV2Client.hits`/`outNames` - cleared per round (`table.clear` at :342/:385).

Static candidates, all reviewed by reading the code around each hit - the "clean" claim covers this specific bug class (leave-surviving per-player/per-instance tables), not every possible leak.

## Note for the sync tooling

The fixed extractor (`tools_for_tab/sync/`) found 2 path collisions the old flat export silently overwrote: three same-name `ShopStyle_pre` ModuleScripts under `ServerStorage/SOPovnB_Removed_gui`. Archived pre-revamp UI, so nothing was lost that matters - but if a row count ever differs from a file count, that is why. The v1004 audit findings don't depend on those files.

*Method: place pulled via asset-delivery (version pinned), scripts extracted with lune 0.8.9, all 1,646 v1005 files hashed and compared against the v1004 pull; item folders compared in the instance tree; sweep patterns run over the live (non-archived) set and each hit read by hand.*
