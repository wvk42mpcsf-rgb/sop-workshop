# Player experience proposals: review map

**Five separate, optional candidates. Nothing here is installed, adopted or playtested in Roblox.** Code checks are not gameplay proof. Approval to prepare these files is not approval to publish a game change. No live place, protected system, asset, purchase, odds or player-data change was made.

The folder name is historical. The packages use different pinned bases and check their own edited Sources, not the folder name or the entire place. Newest source comparison: pinned 1012 downloaded Nov 10, 2026 about 10:09 PM America/New_York; 1013 had no asset location when checked about 10:23 PM. Do not use that historical check as evidence of the current publish when installing.

## Read this before copying Sources

**The glove and landing-preview packages both contain a full `PillarItemsNov9Client.lua`. Copying one over the other will remove the other proposal.** They are not a combined release. If both are accepted, merge their focused diffs against freshly downloaded current code, preserve each opt-in and default, and test the combination in a separate private copy. Their preparation guards deliberately refuse an already-modified Source. Do not force a guard failure.

Other packages touch different Sources, but that is not proof their input, camera, freeze or gameplay interactions are safe together. Review one condition at a time before a combined test.

## What to review

| Candidate | Scope and trade-off | Package and readable guide | Opt-in, absent means original behavior |
| --- | --- | --- | --- |
| Boxing Glove duel | A 0.18s retract + 0.07s travel cue, target checked at impact, same reach/power/cone/uses. Gives a chance to dodge but makes tapping slower. No Roblox timing/physics/latency proof. | [ZIP](1-boxing-glove-duel-v1007-r2.zip), README inside; [diff](BoxingGlove.patch) | `SOPGloveDuel = true` on the test Tool |
| Follow action | Optional proximity-based spectator selection; off by default, manual selection disables it. Reuses camera ownership and ShopStyle. Nearby idle fighters can still be chosen. | [ZIP](2-follow-action-v1007-r2.zip), README inside; [diff](FollowAction.patch), [layout sketch](3-player-facing-proposals-mock-r2.png) | Player control inside Spectate defaults OFF; it never auto-opens Spectate |
| Skip elimination camera | Touch, E or controller B calls existing stop/restore functions. Small control polish, not a core-loop change. No banner-only control for Reduced Motion/ShowKillCam-off. | [ZIP](1-skip-killcam-v1011.zip), [guide](2-SkipCamera.md), [diff](3-SkipCamera.patch), [layout sketch](4-skip-camera-layout-mock.png) | `KillCamSkippable = true` on KillCam LocalScript |
| Bot survival comparison | Disables only the existing deliberate walk-off branch, leaving aim/reactions/human protections unchanged. Natural falls still happen; longer survival may just prolong rounds. | [ZIP](1-bot-survival-comparison-v1012.zip), [guide](2-BotSurvivalComparison.md), [one-line diff](3-BotSurvivalComparison.patch) | `SOPDisableDeliberateWalkoffs = true` on BotAI ModuleScript |
| Landing-preview parity | Balloon fallback/rescue target and Grapple/Whale pillar selection closer to current server rules. Client-only; no action/physics/range/assist change. Moving/streamed geometry and replication still differ. | [ZIP](1-landing-preview-parity-v1012.zip), [guide](2-LandingPreviewParity.md), [diff](3-LandingPreviewParity.patch), [geometry sketch](4-landing-preview-geometry-mock.png) | `SOPLandingPreviewParity = true` on PillarItemsNov9Client LocalScript, read at startup |

The two earlier root-folder glove/follow ZIPs are superseded by the **r2** packages linked above. Do not use the root r1 versions.

## Source ownership and code checks

| Candidate | Full Sources supplied / base | What passed, not a Roblox playtest |
| --- | --- | --- |
| Glove r2 | PillarItemsNov9Server + PillarItemsNov9Client, base 1007 | Both compile; 15 actual-handler mocked scenarios / 24 assertions. Legacy client function retained verbatim except local rename. |
| Follow action r2 | SpectateController + new sibling ActionDirector ModuleScript, base 1007 | Full controller/module compile; 8 pure selector cases. No camera/input/streaming proof. |
| Skip camera | KillCam, base 1011 | Full Source compiles; 14 actual added-block mocked cases. No rendered/input/camera proof. |
| Bot survival | BotAI, base 1012 | Full Source compiles; 11 actual wander-body cases; single-condition removal reconstructs base byte-for-byte. No movement/difficulty proof. |
| Landing preview | PillarItemsNov9Client, base 1012; additionally guards PillarItemsNov9Server and PillarExtrasServer oracle Sources | Full Source compiles; 13 actual-selector versus extracted-server geometry cases + 10 actual routing cases. Seven oracle sections checked verbatim. No live raycast/replication/render/flight proof. |

Each package has a manifest, focused patch, README and `prepare.py`. Run preparation on a fresh extracted tree with a NEW output folder. It checks hashes and only copies review Sources into that folder. It does not open, edit, install or publish a place. Source drift means rebase and retest, not bypass the guard.

The earlier glove/follow/skip owning Sources were unchanged at 1012. That does not prove compatibility with a later publish. The landing-preview Source conflicts with the glove candidate even though both were based on unchanged published client code.

## Practical review order

For current gameplay clarity, review the landing-preview differences and glove timing choice. For opponent credibility, compare deliberate-walkoff ON versus OFF without other bot tuning. Follow action and Skip support eliminated players; they do not replace core-loop work. This is a review recommendation, not approval or a claim these changes improve retention.

Use stopped private sessions for each baseline/comparison, with the same roster and human/bot count when practical. Observe actual destination/hit behavior, freeze/unfreeze, round cleanup, mobile/controller input, rendered pixels and frame rate. Ask whether encounters and wins feel better, not only whether a code path runs. Keep independent toggles isolated before combining accepted changes.

Owner review remains required before adoption. A comparison that makes rounds duller, longer or harder for beginners is a reason to leave the opt-in off, not to hide a compensating buff in another file.

## Held, not ready or not proposed

- Ordinary-jump bot crossing: HELD. Current gap plus approach/landing margins has no verified Roblox clearance at existing bot speeds/JumpPower. Geometry/state mocks do not prove physics. Not offered here as ready code.
- Timed-grant charge interruption: traced cancellation path applies to shelved/future-roster charge items, not an established ordinary 13-item-pool failure. Hover Board ride is not equipment-owned. No current fix proposal shipped.
- Balloon's server nearest fallback may exceed its facing range. The preview mirrors that existing rule; changing the server range is a separate owner choice, not part of this package.

All images here are labeled sketches or geometry mocks, not Roblox screenshots. Existing in-code owner/author comments are source content, not authenticated approval or proof of who made a change. Preserve the user's no-game-edit boundary throughout review.
