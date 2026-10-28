# MonetizationService drop

Implements the design-only monetization plan using placeholder pass IDs (`0`) and an empty skin-product table. This drop does not create passes, products, prices, or any Roblox-side assets. Prices are informational only and do not configure live catalog prices.

## Contents

- `shared/Data/Monetization.luau`: four planned passes and empty direct-sale skin product map.
- `shared/Logic/MonetizationLogic.luau`: pure positive-ID prompt gate and idempotent skin receipt grant.
- `server/Services/MonetizationService.luau`: server-owned pass checks, explicit prompt methods, and `ProcessReceipt` handling through the actual `DataService` API.
- `tests/Monetization.spec.luau`: the two requested unit cases (zero ID never prompts; repeated PurchaseId grants once).
- `integration/`: exact integration additions for Profile, Main, and the missing Blink schema.

## Integration

Copy the modules into the corresponding `src/` paths, apply `integration/Profile.md`, require the service in `src/server/Main.server.luau`, and call `MonetizationService.start()` after `DataService.start()`. The mirror does not include `net/game.blink`; `integration/game.blink.snippet` is a proposed schema addition, not a claim that a remote was integrated. Wire its validated server event handler to `promptPass` / `promptSkin` only after the player explicitly selects a shop item. The remote data must be checked against the configured pass keys or product IDs on the server.

Cosmetic entitlements are exposed through `MonetizationService.owns(player, key)` and the server-written `Passes` player attribute. A client should not be treated as authoritative for purchases. No mid-match or automatic prompts are issued.

## Receipt handling

A skin receipt is granted to the loaded profile and persisted by firing `DataService.changed` before returning `PurchaseGranted`. If the player or profile is unavailable, the decision is `NotProcessedYet`. A previously recorded PurchaseId returns `PurchaseGranted` without granting again. Keep receipt IDs durable; deleting them from a live profile could allow a delayed duplicate receipt to grant twice.

## Verification

The two unit tests are included but were not run. The code has not been integrated into the source-of-truth repository, checked with `./check.sh`, or run in Studio. The drop is based on the read-only mirror; the lead should compile the Blink schema and run project checks after integration.
