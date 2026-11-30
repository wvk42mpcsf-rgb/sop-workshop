# Survive On Pillars improvement batch

Branch: `improve-first-round-encounters-ui-cleanup`

This batch implements the user-approved improvements #1, #2, #4, #5, #6, and #7. Bot labeling (#3) is intentionally excluded. The place remains private; no economy, odds/pity, rewards, prices, purchases, player data, saves, shop, Battle Pass, RollView, or bot logic is changed.

## Implemented scope

- **First-session clarity:** re-enabled the existing device-aware start-item hint. It remains limited to early rounds, respects the tutorial card, and uses the existing HUD lane.
- **Encounter pressure:** changed only `SuddenDeathPacing.lua` `PROTECT_UNTIL` from `85` to `80`. Collapse cadence, warning time, sink time, protected-count, selection logic, pillar geometry, and round flow are unchanged.
- **Water warning:** added a responsive `WATER RISING!` chip to the existing round-start client announcement lane. It says `MOVE TO A SAFE PILLAR OR THE CENTER`, defers around an active tutorial card, and hides at every round-ending action.
- **Blessing terminology:** active player-facing copy audited. “Blessings” is used in the revised helper copy; internal `Kit*` attributes, remotes, variables, and protocol names remain unchanged because renaming them would be unsafe and unnecessary.
- **Secondary-menu polish:** revised the active Index helper copy to “Collect blessings, track mastery, and claim milestones.” Revised the active Quests helper copy to “Complete goals, then claim your rewards.” No purchase, reward, or claim logic changed.
- **Cleanup:** no legacy runtime instances were deleted. Cleanup is non-destructive: stale/rollback material remains available, and the patch is limited to the four explicitly asserted active scripts.

## Static validation

Run the guarded workflow or local equivalent with the exact live place download. Expected changed paths are exactly:

1. `StarterPlayer/StarterPlayerScripts/SOPRoundStartV2Client`
2. `ServerScriptService/SuddenDeathPacing`
3. `StarterGui/IndexGUI/IndexView`
4. `StarterGui/QuestsGUI/QuestsView`

The patch script refuses missing or disabled targets, requires exactly one match for each edit, asserts the warning and revised copy exist, and prints that protected systems and bot labeling are unchanged. The workflow must additionally verify full-place integrity, exact source diffs, no protected-path diffs, candidate size sanity, fresh prepublish version, postpublish byte-for-byte verification, and PRIVATE universe visibility.

## Real-client test matrix — not completed by Manus

The following must be run by the owner in the Roblox client after the candidate is published. This document is a checklist, not a claim of playtesting.

| ID | Client scenario | Expected result | Pass/notes |
|---|---|---|---|
| A1 | Phone, new/low-round player, normal graphics | Tutorial cards are readable; after `GO!`, the device-aware start-item hint appears once when the start item arrives; it does not overlap the tutorial card. | |
| A2 | Phone, small landscape viewport | `WATER RISING!` chip fits within the screen, does not cover the essential round status, and disappears at round end. | |
| A3 | Low graphics / reduced motion | Start-item hint and water warning still appear; no camera or animation error blocks the round. | |
| A4 | One human plus bots | Warning is clear and actionable; the human can move to a safe outer pillar or center. No bot names/labels are changed by this batch. | |
| A5 | Second player, Hot Potato / ability pass | Start-item hint does not claim a wrong action for non-board items; ability use and pass behavior remain unchanged. | |
| A6 | Water-rise timing | The warning appears when `SuddenDeath` or `WaterRising` fires and protected neighboring pillars become vulnerable somewhat earlier, without a geometry or round-loop regression. | |
| A7 | Index and Quests on phone | Revised helper copy is readable and no tabs, reward buttons, or scrolling behavior regress. | |
| A8 | Intermission / winner / reset | Warning and hint are hidden; no stale announcement remains in the lobby. | |

Record device model, viewport/orientation, graphics setting, player count, round number, and any screenshot/video for failures. Do not mark #1 complete from static validation alone.
