# Spectate state polish pass — v1411 onward

## Goal

Make the post-elimination Spectate bar readable at a glance. The target name is already visible; the status pill should also communicate whether the player is actively watching, waiting for a fighter, loading a streamed target, or switching after an elimination.

## Scoped change

Only the active `StarterGui.SpectateGUI.SpectateController` changes. Its existing status pill receives a dynamic Shop-family palette based on the controller-owned status text. The older `SpectateSkin` script is intentionally disabled in the live place and is not enabled or modified:

- `SPECTATING` → purple
- `LOADING` → orange
- `TARGET ELIMINATED` → red
- `NO PLAYERS` / `WAITING` → grey
- other states → purple fallback

This is a visual listener added to the existing controller. No camera, target list, RemoteEvent, input, streaming, or lifecycle behavior changes.

## Product rationale

After elimination, color makes the state legible before a child reads the words. The red transition confirms that a watched fighter changed; orange communicates that the arena is loading; grey communicates waiting rather than a broken UI. The treatment stays within the existing Shop-family language and does not add a new panel or persistent animation.

## Validation

The guarded workflow requires exact live v1411, full-place integrity, exactly one changed script, protected-path checks, candidate size bound, postpublish byte identity, and `PRIVATE` visibility. No real Roblox client playtest is claimed.
