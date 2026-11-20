# Nineteen GUI surfaces and acceptance cases

Dated context: November 14 recovery handoff, curated November 15. Not a current defect census or permission to act. Current v1157 source/state and the latest owner decisions take precedence. Historical completion statements remain dated; no new native gameplay or all-angle avatar clearance was obtained by collecting this material. See the current handoff for v1154-v1157 changes and the 52-item roster for the current saved pool.

# 5. GUI-by-GUI recovery ledger

The latest overall direction is dark non-Shop surfaces, preserved original art and meaningful rarity colors, more intentional spacing, and coherent state ownership. Preserve Shop exactly. A previous protected Roll restriction was later expanded to permit non-Shop visual work, but odds, payment/reward behavior, and the protected reveal/gameplay identity are not opened by that visual scope. For any new edit, resolve the exact current surface permission first.

## 5.1 Blessings collection / selected-blessing detail

**Sources:** `StarterGui/BlessingsGUI/BlessingsView`, its `DarkSkin`, shared preview helpers, relevant setting/morph code.

**Need:** easy visible click-to-select roster plus a satisfying selected presentation, not fullscreen. Preserve original character art, rig identity, and the specifically liked Seraph animation/VFX. Rarity should read in the card design, not repeated labels. Unowned state may be mildly muted; no chains/padlocks or erased art.

**Attempted:** internal previews, focus/showcase layout, visible-roster rollback, cohesive card collection, authored bust study, full-rig poster/source stress experiment. Later options were rejected or parked. None should be treated as the signed-off final layout.

**Next proof:** one selected presentation with roster visible, a normal-speed select/change transition, long names, owned/unowned states, setting toggle, small portrait phone and desktop. Check geometry load, clipping, camera fit, crop, z-order, text, and actual input. Do not replace a physical layered reference with another angled rectangle and call it the same idea.

## 5.2 Use Blessing Avatar setting

**Sources:** `SettingsView`, `SOPSettingsServer`, `KitManager`, affected ability servers including Kangaroo, Berserker, Phoenix, and Web Shooter.

**Candidate:** global default-on setting latched for the next round. OFF uses the player's normal body while preserving the chosen blessing profile. Source fixtures exercised load races and profile preservation.

**Confirmed requirement:** one saved global choice for all blessings, explicitly agreed by the owner on November 13. Do not reopen per-blessing scope.

**Unverified:** real persistence/rejoin behavior, next-round application timing, all 17 ability combinations, accessories/body proportions, morph attachments and mobile controls. Do not present a setting implementation as repaired avatar artwork.

## 5.3 Index previews

**Sources:** `StarterGui/IndexGUI/IndexView`, `ServerScriptService/SOPItemIconLib`.

**Candidate:** server mirror of actual Tool visuals, render-time refetch, preloading/retry/fallback, and camera fit. Offline fit coverage recorded 198 cases.

**Need:** native permissions and actual mesh/texture rendering, not only camera math. Test missing assets, initial slow load, reopen after load, respawn, narrow/wide aspect ratios and repeated selection. If a fallback is shown, make it intentional and useful rather than a blank panel. Do not confuse Index with the Blessings selection menu.

## 5.4 Items / Inventory

**Sources:** `StarterGui/InventoryGUI/ItemsView` and `DarkSkin`; actual Tools and icon source.

**Need:** item names, preview silhouettes, uses and descriptions legible without excessive framing. Verify long names, collection scrolling, empty/full states, 3D preview alignment and current roster definition. Match the real ItemId rather than a display-name guess. Dark styling does not establish correct inventory data or icon fetching.

## 5.5 Battle Pass

**Sources:** active `StarterPlayerScripts/PassTrackView`, `StarterGui/BattlePassUI/DarkSkin` and actual reward authority.

**Candidate:** active view restructured to reduce crowding; portrait/desktop source-layout fixtures inspected. This is not proof native automatic text sizing and actual assets fit.

**Need:** clear current progress, tier state, reward identity, free/premium distinctions if present, claim/unavailable/claimed states, scrolling and readable buttons. Test long reward names and small phones. Earlier reward-diversity requests are history, not permission for another economy change. Read the current server configuration and owner decision before touching rewards or duplicate conversion.

## 5.6 Daily Spin and world wheel

**Source:** `StarterPlayerScripts/DailySpinClient` plus its live reward authority and world presentation.

**History:** owner complained about crowded icons/text, similar colors, visible black dividers, white icon backgrounds, outer rim color and weak polish. Old requests also discussed XP, spins and prize quality. These need reconciliation with the actual selected configuration, not silent reapplication of every old number.

**Candidate:** reworked active layout and close/reopen lock handling. Source fixtures do not establish native spin motion, platform receipts, or world-wheel alignment.

**Need:** correct label/prize mapping, one clear pointer/result, readable segment hierarchy, real cooldown/free/paid states, close/reopen during animation, repeated taps and interruption. Do not alter probabilities, prices, grants or payment logic under a presentation pass.

## 5.7 Invite / Group rewards

**Sources:** `StarterGui/BrainrotUI/RewardsViewNov12`, its `DarkSkin`, platform prompt integration and server reward checks.

**Candidate:** rebuilt presentation while preserving prompt/reward behavior.

**Need:** unique intentional imagery, clear steps and eligibility, honest success/error/canceled states, claimed/locked state, prompt unavailable behavior and no false promises about rewards. Native platform prompts and receipts were not tested. New custom image production is not new asset-upload approval.

## 5.8 Daily Rewards

**Sources:** `StarterGui/DailyRewardsGUI/DailyView` and `DarkSkin`.

**Need:** day progression, availability/claimed state, honest timer and actual reward data, not just dark rectangles. Check first join, returning join, missing data, multiple panel triggers and small text. The old existence of two daily panels was once an owner decision; do not remove one without reconciling current intent.

## 5.9 Round status and closing warnings

**Sources:** `RoundUISkin`, delayed `SOPRoundPlates`, `SOPRoundStartV2Client`, relevant HUD/layout helpers and `ClosingPillarsClient`.

**Candidate:** both initial and late round-theme owners were corrected in the offline candidate after a source-order conflict was reproduced. Fixing only the first owner had allowed later white surfaces to return.

**Need:** alive/time/status hierarchy that leaves gameplay visible. Warnings must be readable without giant persistent PILLARS CLOSING text dominating the top. Test lobby-to-countdown-to-GO-to-fight, late joining, repeated eliminations, water rise, moving pillars and menu transitions. Do not change round timing/collapse logic in a GUI pass.

## 5.10 Results / placement / podium

**Sources:** `RoundPodium`, `WinScreenV2`, `RoundResults`, old `RoundUI` WinnerModal ownership.

**Candidate:** podium as primary final screen, early-end fallback and duplicate-shown guard. Offline cases recorded five podium, seven fallback and nine RoundResults order cases. That is not all scripts running together in Roblox.

**Need:** one coherent final result, correct placement, top three where appropriate, observer/draw/early end/no winner cases, late join and next-round transition. No duplicate rewards, contradictory rank, stacked overlays or trapped input. Historical late-join '#12 of 12' behavior is a lead to retest, not a fresh observed current bug.

## 5.11 Hotbar / next item / item usage overlays

**Sources:** `StarterCharacterScripts/BackpackUI`, `SOPControlsSkin`, `ItemsV2Client`, `CenterPopupV2`.

**Candidate:** color-only dark slot/toggle/NEXT ITEM surfaces, light keys/timer, equipped/hover fills and small runtime overlay changes. Actual constructor fixtures were inspected; native icon/device behavior was not proven. An inactive ammo-bar path was left unchanged.

**Need:** clear equipped item and uses, correct final-use removal, six-item bag overflow behavior, controller focus, touch spacing away from movement/jump, no repeated 'used up' spam and no stale tool icon after respawn. Check all item cooldown/use models, including Shield's meter rather than treating zero uses as an empty consumable.

## 5.12 Hot Potato HUD and blessing action controls

**Sources:** `HotPotatoHUD` and the actual ability UI/action ownership.

**Candidate:** three sidecard color changes only. Tiny default TextScaled behavior at narrow widths was not claimed repaired.

**Need:** readable heat/timer/state and actionable controls during movement, without covering item actions. Test narrow screens, ability/item overlap, gamepad/touch and normal-avatar mode. Preserve ability behavior and do not assume the black system controls in a screenshot belong to SOP.

## 5.13 Loading screen

**Sources:** active `ReplicatedFirst/SOPLoadingScreenNov12` and the older `SOPLoadingScreen` path. Determine active ownership before editing.

**Need:** cinematic and creative first impression tied to SOP, not a long unskippable film or fake loading progress. Test slow/failed assets, first/repeat joins, camera/audio cleanup, transition to lobby/round and small screens. A still mock cannot prove smooth native loading. Original 3D content should follow the same quality and upload boundaries as other art.

## 5.14 Tutorial / How To Play / starter selection

**Sources:** `SOPTutorialClient`, `HowToPlayView`, `StarterPickClient`, shared layouts.

**Need:** teach the first useful decision, not a wall of controls. Explain item timing, movement, surviving and blessing action clearly. Test skip/back/close, late data, respawn, first versus repeat player, controller focus and collision with countdown. The first round should not start under three overlapping panels.

## 5.15 Spectate

**Sources:** `SpectateSkinV2` and actual target-selection/camera code.

**Need:** clear current target, previous/next/exit actions, empty target list and eliminated-target fallback. Test a target dying, round reset, respawn and opening another menu. Spectate must release camera/input ownership cleanly. Dark presentation alone is not camera correctness.

## 5.16 Profile / player card

**Source:** `StarterGui/PlayerCard/PlayerCardUi_DarkTech.client.lua` and data authority.

**Need:** long usernames, missing/late data, truthful stats and clean close/focus behavior. No invented data and no runtime script rewrites solely to make a screenshot look populated.

## 5.17 Quests

**Sources:** `QuestsGUI/QuestsView`, `DarkSkin`, actual progression and claim server paths.

**Need:** current progress, completed/claimable/claimed distinctions, long labels, scroll behavior and safe repeated taps. A UI pass must not duplicate claims or change rewards. Test rejoin and end-of-round updates without assuming a source fixture covers persistence.

## 5.18 Leaderboards and lobby framing

**Source:** `SOPLeaderboard` plus the actual world board objects.

**History:** owner wanted the leaderboard retained and improved while removing unwanted Survive On Pillars framing behind it.

**Need:** native world readability, correct data, loading/error/empty states and distance/camera scale. Do not delete the leaderboard while removing decoration. Verify exactly which world objects are the unwanted framing before future mutation.

## 5.19 Roll, potions and adjacent overlays

The owner has repeatedly separated protected odds/reveal behavior from presentation. Recent midnight candidate work includes Roll skin/view paths, but that does not permit odds, pity, purchase, data or reveal rewrites. Potions/reward displays should match actual quantities and status. Check shared-style effects so a change elsewhere cannot silently recolor or recenter the protected presentation. Any new change must name the specific surface and preserve the current protected behavior.

## GUI acceptance matrix

For every screen above, record portrait phone, phone landscape, tablet, desktop, ultrawide and console/controller as **tested**, **failed**, or **not tested**. Do not fill the matrix with presumed passes. Open screens, transitions, long names, empty states, slow assets, resize/rotation, stacked notifications, menu conflicts and return-to-game behavior matter as much as the default view.

