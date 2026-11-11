# Two player-facing candidates (build 1007, not installed)

These are code, not another list of suggested fixes. Both are optional behavior choices for owner review, with full Sources, focused diffs, rollback instructions, and source-drift checks. Neither has been run in Roblox. No game, locked systems, assets, purchases, odds, or player data were changed.

## 1. Boxing Glove: load, snap, dodge
The existing glove pulls back for 0.18 s and snaps forward for 0.07 s. The server checks who is in reach at impact, so stepping away during the cue avoids that punch. Existing reach, power, cone, two uses, protection and knockback calculation stay. Misses spend no use. It trades instant tapping for a readable cue; that trade needs a playtest, not a claim of guaranteed improvement.

Use **1-boxing-glove-duel-v1007-r2.zip** in this proposals/player-feel-v1007 folder; it supersedes the earlier root ZIP. Contains two complete Sources, focused patch, SHA-256 manifest, preparation script and tests. `proposals/player-feel-v1007/BoxingGlove.patch` is readable on GitHub. The r2 client isolates the original gloveFx verbatim (only renamed locally), leaving legacy visuals/timing intact. During the proposed load the tip retracts by 1.8 studs, then snaps forward; it is not a static hold. Starts OFF unless the test Tool gets boolean `SOPGloveDuel = true`. No live Tool was changed.

Verified: both full Sources compile; actual candidate handler passes 15 mocked scenarios / 24 assertions. This includes delayed selection/dodge, miss/duplicate presses, cancellation on death/unequip/round change, player and bot branches, and the legacy path. Not verified: physics, actual rendered animation, latency/freeze alignment, R6/mobile feel.

## 2. Follow action: give eliminated players something worth watching
Inside Spectate, an optional **Follow action** control chooses nearby fighters and reuses the current smooth follow, streaming and target-death recovery. It does not open Spectate for anyone or change AFK/lobby behavior. The new button calls the real shared ShopStyle.cardFace with gold/grey palettes, plus ShopStyle.FONT/WHITE/INK verified against the current ShopView source; the Shop is not edited. OFF by default; manual arrows/Q/E/controller selection disable it. At most one automatic switch per 8 seconds (12 with Reduced Motion), with hysteresis to avoid hopping back and forth. Proximity is only a signal: an idle nearby pair can be selected.

Use **2-follow-action-v1007-r2.zip** in this proposals/player-feel-v1007 folder; it supersedes the earlier root ZIP. Contains the full replacement SpectateController Source and one new sibling ModuleScript Source, ActionDirector, plus patch, manifest, preparation script and tests. `proposals/player-feel-v1007/FollowAction.patch` is readable on GitHub. No new camera owner, data save, remote or reward.

Verified: full controller/module compile; actual pure choice module passes 8 selection cases. Preparation refuses source drift before writing a new output folder. Not verified: Roblox input/camera/streaming interactions, phone layout/overlap, real players' interest or retention.

## Owner visual/behavior review before adoption
**3-player-facing-proposals-mock-r2.png** is a labeled design/layout sketch, not a Roblox screenshot or evidence either feature works. The game code uses the existing glove assets and FredokaOne; the sketch uses an abstract glove and fallback font. Visual and behavior acceptance are still open.

Tab's next step after owner acceptance: review the focused diffs against the current publish, use each package's `prepare.py` on a fresh extracted tree (it refuses drift), then test in a separate private Studio copy. Review one candidate at a time. Do not publish from mocked test results. Required checks and exact rollback are inside each package.

Base evidence: pinned place 124238640493920 version 1007, md5 d89d526062f387f7fd0aba99b97e1a9f, pulled Nov 10 ~9:28 PM ET. The source hashes protect the actual edited scripts, not the whole place. Newer builds must be checked again before anyone installs.
