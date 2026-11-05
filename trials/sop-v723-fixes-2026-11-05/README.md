# SOP v723 fixes: Hookshot charge refund + Swap Blaster full-body clearance (UNPUBLISHED, UNTESTED in Roblox)

Status: **OFFLINE, UNPUBLISHED, UNTESTED IN ROBLOX.** Not in the live game. Built on the live **v723** private SOP Test place
(place 124238640493920 / universe 10770059892), read 2026-11-05 ~5:55 PM ET through the Open Cloud Luau execution API
(assetdelivery place downloads currently return 401; the Luau route verifies by SHA-256 instead).
Live v723 ItemHandler SHA-256: `36a1e84b8e4c474a8c5246c04a969ad41d00f903562b88e495032da57715440a`.

Replacement Sources: `ServerScriptService.ItemHandler.lua` (Hookshot refund + Swap clearance + round guard) and
`ServerScriptService.CombatItemsServer.lua` (Bolas rework) - whole files, v723 + these fixes, with matching `.patch`
unified diffs against live v723 (CombatItemsServer is byte-identical to the branch's earlier candidate, hash-verified).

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

Path check first: the live Bolas/Lasso items are `kind = "lab"` (ExtraDefs_Combat), performed by LabItemsServer into
CombatItemsServer's `cbola`/`classo` handlers. ItemHandler's older `bolasOn`/leash code has no live item routed to it
in v723, so nothing there was changed (an earlier draft of this tranche touched that dead path; reverted, byte-level).

- **Lasso - VERIFIED ALREADY SATISFIED, unchanged.** The design asks for a bounded pull and no through-pillar yank.
  The live `classo` handler already: raycasts for a wall at targeting (the loop catches on the wall instead),
  bounds the pull to `T.pull` (8 studs) and stops short (`stopShort`). The yank window is <= ~0.25 s, so a
  mid-yank wall check adds nothing real. No code change; marked unchanged deliberately.
- **Bolas - REWORKED (offline, untested), in `ServerScriptService.CombatItemsServer.lua` (cbola handler).**
  - Recovery grace: a target still scrambling (`SOPBolasRecovUntil`, 1.5 s after any wrap ends) REFUSES the throw
    before the charge is spent - no consume, only the short miss cooldown, blocked feedback. The attacker's shot is
    never eaten by the grace.
  - Knock-break: a watcher starts after the landing knock; the first NEW strong knock (`SOPItemKnock` identity
    change) clears the wrap early via `CombatUtil.clearMod` and fires `cbolaFree`. The landing knock does not count.
  - Note: `cbolaFree` is a new FX event name; clients without a handler just ignore it (no client change required;
    wire a visual later if the owner wants one).

Crosshairs: unchanged in this folder (per-item-type reticles are separate, client-side work).
Impact / VFX / mobile: no new assets, no GUI changes; behavior-only tranche.

## Checked vs not checked

- luau.compile (lune 0.10.4): live v723 ItemHandler and the candidate both compile clean, 0 errors.
- 45/45 stub tests pass (`test_v723fix.luau`): exact `swapSafe`, `refundUse` and `bola` (cbola) blocks extracted
  from the candidates and run against stubs - swap geometry, refund restore/cap/re-grant/dead/parentless/round-gen
  cases, cbola clean-throw/grace-refusal/knock-break cases. Stubs, not a Roblox server.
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
