# Player experience proposals: review map

**Published1060 warning (Nov11,2026 about4:00PM ET): FOUR review packages are STALE: glove v1013, landing-preview v1013, bot-survival-comparison v1012, and skip-killcam v1011. Newer glove/preview Sources contain upstream gameplay/FX changes; BotAI contains upstream polish; KillCam now docks its card above the hotbar/next-item timer. Do not install these old full-Source packages or bypass their guards: they would overwrite newer work. No rebased replacement is offered. Follow's guarded Source is unchanged, not whole-game compatibility proof.**

**Five separate, optional candidates. Nothing here is installed, adopted or playtested in Roblox.** Code checks are not gameplay proof. Approval to prepare these files is not approval to publish a game change. No live place, protected system, asset, purchase, odds or player-data change was made.

The folder name is historical. The packages use different pinned bases and check their own edited Sources, not the folder name or the entire place. Newest source comparison: pinned1013 downloaded Nov10,2026 about10:46PM America/New_York, decompressed MD5 698abd73a01da1b0d0c7d75f9d15bc2f. Do not use that historical check as evidence of the current publish when installing.

## Read this before copying Sources

**The glove and landing-preview packages both contain a full `PillarItemsNov9Client.lua`. Copying one over the other will remove the other proposal.** They are not a combined release. If both are accepted, merge their focused diffs against freshly downloaded current code, preserve each opt-in and default, and test the combination in a separate private copy. Their preparation guards deliberately refuse an already-modified Source. Do not force a guard failure.

Other packages touch different Sources, but that is not proof their input, camera, freeze or gameplay interactions are safe together. Review one condition at a time before a combined test.

## What to review

| Candidate | Scope and trade-off | Package and readable guide | Opt-in, absent means original behavior |
| --- | --- | --- | --- |
| Boxing Glove duel | A 0.18s retract + 0.07s travel cue, target checked at impact, same reach/cone/uses, preserves1013 conditional shove and percent-gain split. Gives a chance to dodge but makes tapping slower. No Roblox timing/physics/latency proof. | [ZIP](1-boxing-glove-duel-v1013-r3.zip), [guide](3-BoxingGloveV1013.md), [diff](4-BoxingGloveV1013.patch) | `SOPGloveDuel = true` on the test Tool |
| Follow action | Optional proximity-based spectator selection; off by default, manual selection disables it. Reuses camera ownership and ShopStyle. Nearby idle fighters can still be chosen. | [ZIP](2-follow-action-v1007-r2.zip), README inside; [diff](FollowAction.patch), [layout sketch](3-player-facing-proposals-mock-r2.png) | Player control inside Spectate defaults OFF; it never auto-opens Spectate |
| Skip elimination camera | Touch, E or controller B calls existing stop/restore functions. Small control polish, not a core-loop change. No banner-only control for Reduced Motion/ShowKillCam-off. | [ZIP](1-skip-killcam-v1011.zip), [guide](2-SkipCamera.md), [diff](3-SkipCamera.patch), [layout sketch](4-skip-camera-layout-mock.png) | `KillCamSkippable = true` on KillCam LocalScript |
| Bot survival comparison | Disables only the existing deliberate walk-off branch, leaving aim/reactions/human protections unchanged. Natural falls still happen; longer survival may just prolong rounds. | [ZIP](1-bot-survival-comparison-v1012.zip), [guide](2-BotSurvivalComparison.md), [one-line diff](3-BotSurvivalComparison.patch) | `SOPDisableDeliberateWalkoffs = true` on BotAI ModuleScript |
| Landing-preview parity | Balloon fallback/rescue target and Grapple/Whale pillar selection closer to current server rules. Client-only; no action/physics/range/assist change. Moving/streamed geometry and replication still differ. | [ZIP](7-landing-preview-parity-v1013.zip), [guide](5-LandingPreviewParityV1013.md), [diff](6-LandingPreviewParityV1013.patch), [geometry sketch](4-landing-preview-geometry-mock.png) | `SOPLandingPreviewParity = true` on PillarItemsNov9Client LocalScript, read at startup |

Old glove v1007r2 and landing-preview v1012 packages are stale at1013: their server guards fail. Use the v1013 packages above, not the old packages. Historical files remain for traceability. Earlier root-folder r1 glove/follow ZIPs are also superseded. Do not bypass guards.

## Source ownership and code checks

| Candidate | Full Sources supplied / base | What passed, not a Roblox playtest |
| --- | --- | --- |
| Glove v1013r3 | PillarItemsNov9Server + PillarItemsNov9Client, base1013 | Both compile;20 actual-handler mocked scenarios /34 assertions including KnockFixoff/on/custom shove-gain forwarding. Exact1013server reconstruction; Legacy client function retained verbatim except local rename. |
| Follow action r2 | SpectateController + new sibling ActionDirector ModuleScript, base 1007 | Full controller/module compile; 8 pure selector cases. No camera/input/streaming proof. |
| Skip camera | KillCam, base 1011 | Full Source compiles; 14 actual added-block mocked cases. No rendered/input/camera proof. |
| Bot survival | BotAI, base 1012 | Full Source compiles; 11 actual wander-body cases; single-condition removal reconstructs base byte-for-byte. No movement/difficulty proof. |
| Landing preview | PillarItemsNov9Client, base1013; additionally guards PillarItemsNov9Server and PillarExtrasServer oracle Sources | Full Source compiles; 13 actual-selector versus extracted-server geometry cases + 10 actual routing cases. Seven oracle sections checked verbatim. No live raycast/replication/render/flight proof. |

Each package has a manifest, focused patch, README and `prepare.py`. Run preparation on a fresh extracted tree with a NEW output folder. It checks hashes and only copies review Sources into that folder. It does not open, edit, install or publish a place. Source drift means rebase and retest, not bypass the guard.

At1013, Follow/Skip/BotAI guarded Sources still match their package bases. Glove was rebased onto the new server Source; preview client and7oracle sections remain unchanged, with server guards refreshed after exact validation. That does not prove compatibility with a later publish. The landing-preview Source conflicts with the glove candidate even though both were based on unchanged published client code.

## Practical review order

For current gameplay clarity, review the landing-preview differences and glove timing choice. For opponent credibility, compare deliberate-walkoff ON versus OFF without other bot tuning. Follow action and Skip support eliminated players; they do not replace core-loop work. This is a review recommendation, not approval or a claim these changes improve retention.

Use stopped private sessions for each baseline/comparison, with the same roster and human/bot count when practical. Observe actual destination/hit behavior, freeze/unfreeze, round cleanup, mobile/controller input, rendered pixels and frame rate. Ask whether encounters and wins feel better, not only whether a code path runs. Keep independent toggles isolated before combining accepted changes.

Owner review remains required before adoption. A comparison that makes rounds duller, longer or harder for beginners is a reason to leave the opt-in off, not to hide a compensating buff in another file.

## Held, not ready or not proposed

- Ordinary-jump bot crossing: HELD. Current gap plus approach/landing margins has no verified Roblox clearance at existing bot speeds/JumpPower. Geometry/state mocks do not prove physics. Not offered here as ready code.
- Timed-grant charge interruption: traced cancellation path applies to shelved/future-roster charge items in the previous13-item snapshot, not an established ordinary pool failure there. Published1014 expands the pool to25Tools; that earlier finding is historical, not a claim about all12newitems. Hover Board ride is not equipment-owned. No current fix proposal shipped.
- Balloon's server nearest fallback may exceed its facing range. The preview mirrors that existing rule; changing the server range is a separate owner choice, not part of this package.

All images here are labeled sketches or geometry mocks, not Roblox screenshots. Existing in-code owner/author comments are source content, not authenticated approval or proof of who made a change. Preserve the user's no-game-edit boundary throughout review.


## Published1014 follow-up (Nov10,2026 about11:46PM ET)

Pinned1014 adds12Tools to the previous13 (25serializedTools, ItemsBatch1Nov10=true). FournewSourcescompile. No earlierSourcechanged, and all five currentreviewpackages stillpass their ownSourceguards. That is not whole-game compatibility or live-server behavior proof. Do not change their pinned package manifests merely to rename them1014.

[Read the1014integration findings](1-Batch1014Review.md) before deciding on a private comparison: mocked actualsource checks cover Hammer captured-target impact attempts, Snowball wall/target branch priority, and Swap preview range mismatch. Static traces identify missing newhazard carry integration with closing/sinkingpillars. No fixes or live adoption were made; the report preserves what has and has not been verified.


## Published1017 reconciliation

[Read the newer source reconciliation](1-Batch1017Review.md). It supersedes the1014 report as current code state: impact selection, wall ordering, shared Swap targeting and hazard carry code have changed upstream. Three updated extracted-source mocked checks pass and17changed/newSourcescompile, not a Roblox playtest. The serialized itempool is still25Tools, not40+additional completed items. The new rarity-weighted itempool path is separate from blessing roll odds. Protected blessing roll Sources did not change in this comparison.


## Published1034 follow-up (Nov11,2026 about2:49AM ET)

Pinned1034 MD5 941db6085315ae588c7448c17f2450c4 has67serializedTools,42taggedRehaul11 additional to the prior25. That meets40+additional presence in this snapshot, not proof42items are working, distinct, polished or Roblox-playtested. All19changed/newSources versus1025compile. New shared rig-view framing/lighting/pixel-snap code and GUI/settings/bot/cutscene changes need actual rendered/input/performance checks.

BotAI now conditionally changes idle/wander duration, hop/look frequency and in-place turns underPolishNov11. Its existing deliberatewalkoff branch remains, but copying the old bot candidate would erase the newer upstreamchanges. The old optional comparison is stale, not adopted or silently rebased. Earlier dated snapshot reports remain historical.


## Published1060 package safety follow-up (Nov11,2026 about4:00PM ET)

Pinned1060 decompressed MD5 3912311ac8b6be2c3714641bc5c551d9 changes KillCam placement, so the old skip-killcam-v1011 full-Source comparison is now stale too. Preserve the newer hotbar/next-item docking changes. This is a warning, not a rebase, installation, gameplay approval or runtime compatibility check. Earlier dated matches are historical.
