# Round-state clarity pass — v1410 onward

## Goal

Make the emotional transition after a player loses or wins unmistakable. The player should never wonder whether they are still in the fight, watching, or finished.

## Scoped behavior

Only `StarterPlayer.StarterPlayerScripts.SOPRoundStartV2Client` changes:

- When the existing elimination event identifies the local player, show an icon-led `ELIMINATED` / `SPECTATING NOW` cue.
- On the existing `Winner` event, show a trophy-led `YOU WIN!` cue when the payload identifies the local player; otherwise show `ROUND COMPLETE` with the winner payload as supporting text.
- Preserve the existing `Intermission` and `ResetToLobby` cleanup behavior.

This uses only the already-delivered `KillFeed`/`WaterDeath` and `Winner` client events. It adds no RemoteEvents, server state, reward logic, leaderboard changes, spectate camera logic, or economy behavior.

## Why this matters

A short visual state transition reduces confusion for new and younger players, turns failure into a readable next action, and gives the winner a satisfying payoff. The message is intentionally brief and icon-led; text is only the backup read.

## Protected systems

Shop, Battle Pass, RollView, economy, odds/pity, purchases, saves/data, RoundSystem, PillarCollapse, SuddenDeathPacing, ItemsV2Server, ItemCap, RewardService, KitHandler, and all gameplay rules remain untouched.

## Validation

The publish workflow must require exact live v1410, patch exactly one client script, validate full-place integrity, verify protected paths and postpublish byte identity, and confirm the universe remains `PRIVATE`. No real Roblox client playtest is claimed.
