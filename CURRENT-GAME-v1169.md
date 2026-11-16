# Current SOP game: published v1169

Snapshot checked November 15, 2026, at about 10:13 PM America/New_York. The test game is PRIVATE. This PR records the published game, not an unpublished visual trial.

## Read the current source

Download and extract `1-SOP-v1169-SOURCE-REFERENCE.zip`. It contains all 1,740 LuaSourceContainers found in the current place, including stored archives and third-party packages. The number is not a count of active scripts. The archive includes a per-file manifest with class, disabled flag, exact exported SHA256, original-source SHA256 and redaction status. `3-SOP-v1169-MANIFEST.csv` is also available beside this note for browsing.

This is a privacy-redacted reference export, not a runnable backup or complete game. Account/test names and owner/test/place/commerce identifiers are removed; redacted numeric values are 0. Models, GUI objects and other non-source instances are not included. Never paste these redacted sources into the game. Start any future work from a fresh download of the current published place, preserve an untouched whole-place backup, and reconcile newer changes before publishing.

Full original place SHA256 at export:

`a8eed9fdc20644887a97b3931a7c7a56d95203373b3779eadbc40a6a1c8c9dce`

## What is published

The current snapshot preserves the existing game, including the latest roster work, and the narrow repairs made this evening:

- RocketDash accepts the enabled roster item without enabling the retired item pool. Its movement packet now reaches the original client movement handler instead of being swallowed by the roster visual interceptor.
- SnapTrap placement and ongoing lifecycle checks respect item/round state.
- Delayed roster effects cancel at the correct lifecycle boundaries.
- Bonk/Snap startup wrappers retain their intended ordering.
- Overlapping hitstop shares and restores the original PlatformStand state only after the final hold ends.

These are source-level descriptions, not a claim that every possible bug has been found or that gameplay is fully playtested.

## Validation and limits

- All 1,740 original sources compile.
- Each narrow repair was checked against an untouched full-place backup, including reverse-change whole-place structural comparison.
- RocketDash dispatcher plus original Lab handler plus actual movement function: 7/7 native checks on published v1169, versus 6/7 before the routing correction. The fixture uses a synthetic client environment, not real mobile input or a multiplayer session.
- Overlapping hitstop: 5/5 native checks on the preceding published build, including overlapping attackers, versus 3/5 before correction. Its source is preserved in this snapshot.
- Existing 15 roster assets loaded with meshes/textures and no imported scripts in the earlier delivery pass. Item-chain and R6/R15 hold fixtures passed. These are structural/runtime checks, not final visual proof.
- Actual mobile UI, round pacing, network conditions and final rendered effects still need real gameplay inspection.

## Not published

The RoVFX punch-impact adapter remains separate and is NOT in v1169 or this source export. An isolated candidate and separate Studio inspection place were prepared. The adapter's lifecycle/emitter checks passed 7/7 and its proposed confirmed-hit-only hook passed 4/4 with mocked hit outcomes; all 11 texture references loaded. Its actual placement, orientation, brightness, body occlusion and overlap with SOP effects have not been inspected in a rendered Roblox client. Do not treat that candidate or its creator showcase as published SOP footage.

No new animation/asset uploads, payments, visibility changes, repository merges or GitHub Actions were performed for this sync.

## Repository history

This is additive. Existing snapshots, Grok work, PR branches, the v1157 handoff and reference libraries remain unchanged. Root README/BOTS notes below the new snapshot banner describe older states; use this note and the versioned archive for this export. Main may remain older until the owner reviews and merges this PR. Creating this PR does not change the Roblox game or approve a merge.
