# Paid-roll restriction gaps - re-verified at v1005 (FOR TAB / owner decision)

Read-only trace of the two unresolved limits recorded Nov 4 (v699 era) against the live v1005 place
(pulled Nov 10, 6:06 PM ET). **No game changes were made. This is a code trace, not a compliance
certification.** Code findings are stated separately from policy interpretation; policy statements are
grounded in the official pages cited at the bottom. Nothing here characterizes any finding as a proven
exploit or as confirmed noncompliance - a code path existing is not evidence it has been used.

Related todo: "Resolve remaining paid-roll restriction gaps before release" (roll odds / roll screen
remain locked; no player-data schema change is authorized; RollCash prices are unresolved separately).

## Gap A - one shared Rolls balance, no paid/free provenance: PERSISTS, unchanged

- The balance is a single player attribute `Rolls`, saved as one number (`DataManager.lua:358`, `data.rolls`).
- Every source writes that same counter:
  - Robux roll products (Rolls25/100/250/600) via the receipt handler: `LeaderboardManager.lua:121`
  - Cash shop (cash is Robux-purchasable): `ShopPurchaseHandler.lua:36` (custom qty), `:66` (catalog)
  - Free earnable paths: `DailySpinServer.lua:180`, `BattlePassClaimServer.lua:61`,
    `IndexQuestHandler.lua:53`, `DailyQuestManager.lua:133`, `IndexMilestoneHandler.lua:57`,
    `KitHandler.lua:269`; consumption at `KitHandler.lua:190-193` (1 per roll).
- Whole-tree sweep for any paid/free split (`PaidRoll`, `FreeRoll`, `paid_roll`, ...): none exists.
  (`FreeRollsConfig.lua` configures a free-rolls panel; it is not a balance split.)
- Consequence recorded Nov 4 still holds: existing balances cannot be attributed paid vs free after
  the fact. Any remedy that needs provenance must decide what historical balances count as
  (all-free, all-paid, or some rule) - that is an owner decision, and the schema change itself has
  never been authorized.

## Gap B - Robux receipt path policy recheck: PARTIALLY CLOSED since Nov 4

What changed: the bonus-spins branch of the only `ProcessReceipt` in the game now rechecks policy at
receipt time - restricted or unverified players return `NotProcessedYet` and are never granted
(`LeaderboardManager.lua:88-93`, the v742 change; products Spin1/Spin10, `ShopConfig.lua:28-29`).

Still without any receipt-time recheck (same handler, generic branches):
- Robux roll products Rolls25/100/250/600 - granted at `LeaderboardManager.lua:116-121`
- Robux coin packs Cash500/2000/5000/15000 - granted at `:112-114` (policy-relevant because that
  cash buys rolls: the official policy covers currency purchasable with Robux spent on random outcomes)
- Global 2x Luck 1h product - granted at `:96-107`

Those three product types are gated **client-side only** today:
`ReplicatedStorage/ShopService.lua:112` + `:126`, `StarterPlayerScripts/SOPConfirmBuy.lua:40` + `:46`,
`StarterPlayerScripts/DailySpinClient.lua:580-592`. `ShopService` is required only by client scripts
(`ShopGui/ShopController.lua:27`, `SOPConfirmBuy.lua:18`, `PassTrackView.lua:49`); no server script
requires it. So the only server chokepoint for these Robux products is `ProcessReceipt`, which does
not recheck policy for them.

Server-side gates that DO exist and are unchanged: the cash shop refuses restricted players for roll
purchases with a distinct CheckFailed/Restricted message (`ShopPurchaseHandler.lua:22-38` RollsCustom,
`:48-52` catalog rolls), and PolicyGate itself tags players fail-closed with bounded retries
(10/30/60/120 s) and a separate `PaidRandomCheckFailed` state (`PolicyGate.lua:13-28`).

## Remedy options (for the owner to choose; NOT implemented, no payment-path changes made)

Sources for the mechanics: the official ProcessReceipt example keeps a receipt open and retries it
when the player rejoins if the handler returns `NotProcessedYet`, and records durable purchase
history in a DataStore before returning `PurchaseGranted` (MarketplaceService class reference). The
official paid-random-items page lists the full menu of allowed treatments for restricted users.

Gap B options:
1. Extend the receipt-time recheck to the rolls / coins / globalluck product branches (the bonusspins
   pattern). Reversible, server-side, no client change. Open question that needs an owner decision
   first: a restricted player who somehow completed payment would hold an OPEN receipt that retries on
   every rejoin indefinitely - the cited Roblox docs describe no automatic refund path, so a handling
   decision (support/refund route, or a different decline behavior) is part of this option, not a
   detail. Note the game currently dedupes receipts in-memory per server plus a save-right-away; the
   official pattern is a durable DataStore purchase history, which this option would likely want.
2. Apply a different official treatment for restricted users instead of blocking: the policy menu
   includes an unpaid earnable path (already the game's design for rolls), a pre-determined
   non-random order disclosed before purchase, or guaranteed direct purchase at expected-value pricing.
   These are product/design choices with pricing consequences, not code patches.
3. Coins nuance: coins are mixed-use (they also buy non-random items). Treating all purchased cash as
   policy-covered (today's design) is one reading; tracking purchased-cash provenance is another and
   requires the Gap A schema decision. Flagged for owner/policy decision - not asserted either way here.
4. Global luck nuance: probability-modifier items are a listed paid-random-item type, but this product
   benefits every player in every server for an hour. Whether a restricted user's purchase of a
   multi-audience boost is in scope is a policy/owner decision; this document makes no claim.

Gap A options:
1. Schema split (paid vs free counters). Needs the historical-balance rule decided above; not authorized
   today; reversible only if the old single number is kept alongside during a transition.
2. Non-schema designs: keep provenance out of the data model and instead treat ALL rolls as
   potentially-paid for restricted users' purchase paths only (the current design), or apply one of the
   official treatment-menu options to roll use. Each has different UX and policy trade-offs not decided
   here.

## What this trace did NOT establish

- No runtime observation: whether a restricted user can actually reach the Robux prompt in practice
  (client gates only), and no analytics review for past bypass events.
- Receipt retry/fulfillment behavior beyond the cited official example.
- Any judgment that the current state violates policy - that assessment is the owner's, with their
  compliance advice.

Sources (fetched live Nov 10, 2026, ~8:07 PM ET):
- https://create.roblox.com/docs/production/monetization/paid-random-items
- https://create.roblox.com/docs/reference/engine/classes/MarketplaceService (ProcessReceipt callback example)
- https://create.roblox.com/docs/production/monetization/developer-products
