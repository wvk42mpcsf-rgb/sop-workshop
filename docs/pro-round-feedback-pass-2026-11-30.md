# Pro round-feedback pass — v1409 onward

## Product goal

Optimize the first minute of play for immediate comprehension and satisfying response: a new player should know when the fight starts, feel a successful knockback, and recognize water danger without reading a paragraph. The pass favors visual feedback, short loops, and clear anticipation over additional menus or economy changes.

## Live audit

The exact private live place was inspected at v1409. Settings and Blessings already use `ReplicatedStorage.SopUI`, white Shop-family panels, thick ink outlines, saturated rarity/section gradients, icon chips, mobile fit logic, reduced-motion handling, and existing interaction feedback. They are not changed in this pass because a cosmetic rewrite would add risk without improving the core moment-to-moment loop.

## Scoped changes

Only `StarterPlayer.StarterPlayerScripts.SOPRoundStartV2Client` changes:

- Show a short icon-led `FIGHT!` cue at round start for fighters.
- Show a short personal success cue when the client already knows the local player knocked someone off (`LastHitBy` + existing elimination event). This adds response/satisfaction only; it does not alter knockback or elimination.
- Make the existing water callout pulse once/twice as an urgent visual state, while retaining the existing coral/orange warning treatment and safe-area placement.

No server rules, item timing, abilities, rewards, economy, purchases, data, pillar geometry, collapse cadence, or protected scripts change. Existing event names and attributes are reused; no new remotes or polling loops are introduced.

## Kid-readability bar

A child should be able to infer: `FIGHT!` means act now; `KNOCKED OFF!` means your action worked; the pulsing splash warning means move to a pillar/center now. Text remains as a backup for accessibility and clarity, but icons, color, position, and movement carry the first read.

## Validation and limitations

The workflow must download exact live v1409, apply an exact three-replacement patch to one script, verify full-place integrity and protected paths, confirm postpublish byte identity, and keep the universe `PRIVATE`. This is static/code validation, not a real Roblox client playtest. The owner still needs to test phone, low graphics, reduced motion, bots, and multiplayer when available.
