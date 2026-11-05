# SOP v723 fixes: Hookshot charge refund + Swap Blaster full-body clearance (UNPUBLISHED, UNTESTED in Roblox)

Status: **OFFLINE, UNPUBLISHED, UNTESTED IN ROBLOX.** Not in the live game. Built on the live **v723** private SOP Test place
(place 124238640493920 / universe 10770059892), read 2026-11-05 ~5:55 PM ET through the Open Cloud Luau execution API
(assetdelivery place downloads currently return 401; the Luau route verifies by SHA-256 instead).
Live v723 ItemHandler SHA-256: `36a1e84b8e4c474a8c5246c04a969ad41d00f903562b88e495032da57715440a`.

One replacement Source only: `ServerScriptService.ItemHandler.lua` (the whole file, v723 + this fix).
`ServerScriptService.ItemHandler.patch` is the exact unified diff against live v723.

## What it fixes (handoff "Do next" items 2 and 3 - the two open items from the v723 handoff; item 1 is the Studio test gate, item 4 is the roster revamp)

1. **Hookshot: a refused shot no longer uses up a charge.**
   `grappleTo` already returns `false` when the claw is refused (bad/gone anchor, destination in the water, shooter
   down). The fire path ignored that. Now: `grappleTo(...) == false` on a Hookshot shot calls `ItemHandler.refundUse`
   and the shooter keeps the charge. A plain miss (the claw expires mid-air) or a water splash still spends the shot -
   that is a miss, not a refusal; change that only if the owner wants it.
2. **Swap Blaster: whole-body landing clearance, cancel + refund.**
   `swapSafe` used to check only "above water" plus a 5-stud headroom raycast. Now it checks a character-sized box
   (2.2 x 5.35 x 2.2, feet to just above the head, `GetPartBoundsInBox`, `RespectCanCollide`, both characters
   excluded) at BOTH landing spots. If there isn't room, the swap is cancelled and the shooter keeps the charge.
   A shielded target still blocks the shot and spends the charge (unchanged); flip that only on the owner's call.

## How the refund works

- New `ItemHandler.refundUse(shooter, def, why, gen)`: bumps a new `SOPConsumeTok` attribute so `consume()`'s
  pending used-up destroy is cancelled, clears `UsedUp`, hands one use back (capped at `def.uses`), or re-grants a
  fresh 1-use Tool clone from ServerStorage.Items if the tool is already gone (refusals land up to ~1 s after the
  fire; the used-up destroy fires after 0.25 s). Same give-back model as the existing `frisbeeReturn`.
- Round-boundary guard: every projectile now carries `gen = ItemHandler.roundGen` (stamped at launch, the existing
  round-generation counter the rest of the script already uses). If the round turns over before a refusal lands,
  the refund is skipped - no charge re-grants into the next round's backpack before RoundSystem clears tools.
  This closes the exposure `frisbeeReturn` still has (a caught frisbee returning across a round boundary); that
  older path was left untouched because it is live behavior outside this fix's scope.
- `consume()` gained the token guard only; nothing else about it changed.
- The shooter (if a player) gets the existing `miss` flash: "No anchor - shot saved!" / "No room there - shot saved!".
- Client side: no LocalScript ever writes `Uses`/`UsedUp` (whole-place scan confirmed: only ItemHandler,
  ItemsV2Server and LabItemsServer write them). Attributes replicate from the server, so no client patch is needed.

## Roster tranche 1 (handoff item 4, first items)

- **Lasso - REWORKED (offline, untested).** The leash used to drag the victim toward the caster no matter what stood
  between them. Now a raycast runs while the pull is active and the leash snaps if a solid wall or pillar separates
  them (excludes both characters, ignores water). No through-pillar yank. Charge still spends on a landed throw;
  the existing "a miss keeps the rope" behavior is unchanged.
- **Bolas - REWORKED (offline, untested).** The wrap used to hold for the full clock no matter what. Now the first
  strong knock (the standard SOPItemKnock push) breaks it early, the victim scrambles up, and a 1.5 s recovery grace
  stops an instant re-tangle. A follow-up bola during the grace does nothing extra (the shot still spends).

Crosshairs: unchanged in this folder (per-item-type reticles are a separate, client-side piece of work).
Wrinkles: the lasso snap shows the normal lassoEnd cue, no special "snapped" effect; bola re-hits during the grace
spend the attacker's shot with no effect - both flagged for the owner's review.

## Checked vs not checked

- luau.compile (lune 0.10.4): live v723 ItemHandler and the candidate both compile clean, 0 errors.
- 30/30 stub tests pass (`test_v723fix.luau`): exact `swapSafe`, `refundUse`, `lassoBlocked` and `bolasOn` blocks
  extracted from the candidate and run against stubs - swap geometry, refund restore/cap/re-grant/dead/parentless/
  round-gen cases, lasso wall snap, bolas full-clock/knock-break/recovery-grace cases. Stubs, not a Roblox server.
- NOT checked: any real Roblox runtime behavior, actual overlap outcomes against real pillar geometry, latency,
  bots, round transitions mid-refund, mobile. Needs the standard gate: Studio, 2+ clients, Closing Pillars on/off.

## Known wrinkles to review in a real test

- On a refused LAST charge, ItemsV2Server's `UsedUp` watcher fires the "usedUp" break FX before the refund clears
  it a beat later (the tool visibly "breaks" then comes back). Suppressing that means touching ItemsV2Server's
  watcher; left alone deliberately.
- A re-granted tool goes to the backpack, not the hand.
- Cooldowns are not reset on a refund (1.2 s Hookshot / 0.5 s Swap Blaster).
- Round transitions mid-refund are guarded (the `gen` check above), but the guard is static analysis plus stub
  tests only - confirm a fire-just-before-round-end case in the real test pass.

## Rules kept

No publishes, no asset uploads, no other scripts touched, locked systems untouched, SOP Test stays PRIVATE.
Written by Instinct for the owner's crew; "the owner", no personal info.
