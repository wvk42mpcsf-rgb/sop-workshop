# Visual/gameplay pass — v1408 → next private test version

## Scope

This first second-wave pass changes exactly three live scripts:

1. `StarterPlayer.StarterPlayerScripts.SOPRoundStartV2Client`
2. `StarterPlayer.StarterCharacterScripts.BackpackUI`
3. `StarterGui.QuestsGUI.QuestsView`

Shop logic and appearance remain untouched. Spectate, Settings, Blessings, Index, Battle Pass, RollView, economy, purchases, odds/pity, rewards, saves, RoundSystem, PillarCollapse, and server item/ability logic remain untouched.

## Visual-cue decisions

- **Water escalation:** keep the existing announcement lane and event timing, but make the water callout visually urgent through the saturated coral warning disc and orange-to-red gradient. The icon remains the primary recognition cue; the words provide backup clarity.
- **Next item:** keep the server-supplied `SOPNextItemAt` deadline and 10-second interval unchanged. Restyle the timer pill into the Shop-family white/ink treatment with a stronger gold fill cue and red urgent state for the final seconds. No item timing or capacity changes.
- **Quests:** keep the drawer’s existing layout, data, claim remote, and scroll interaction. Replace the parchment-heavy treatment with a clean white/blue Shop-family surface while preserving the existing quest icons, gradients, progress bars, claim pulse, and stamps.

## Validation requirements

The publish workflow must download the exact current live version, assert the three exact source paths, apply only exact-once replacements, verify full-place integrity and exactly three changed scripts, check protected paths, enforce a small size delta, re-check the live version immediately before publish, confirm postpublish byte identity, and confirm universe visibility remains `PRIVATE`.

Static validation is not a real Roblox client test. The owner still needs to test phone, small-screen, low-graphics, reduced-motion, bots, item arrivals, water escalation, quest claiming, and a second-player round.
