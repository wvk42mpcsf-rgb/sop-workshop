# Water danger color pass — v1412 onward

## Goal

Make the existing rising-water warning readable before the red high-danger pulse begins. The active client already provides a restrained edge pulse above 70%; this pass adds an amber edge state from 50% through 70%, then keeps the established red state above 70%.

## Scoped change

Only `StarterGui.SOPClientScripts.WaterRisingEffects` changes:

- Existing screen-edge overlay becomes amber during the earlier warning band.
- Existing high-danger red pulse remains red.
- Existing pulse cadence, water-level events, fighter-only guard, reset behavior, and screen center clarity remain unchanged.

No water height, kill plane, drown check, round pacing, damage, rewards, economy, saves, purchases, or server logic changes.

## Validation

The guarded workflow requires exact live v1412, full-place integrity, exactly one changed active client script, protected-path checks, candidate size bound, postpublish byte identity, and `PRIVATE` visibility. No real Roblox client playtest is claimed.
