---
tags: [roblox, code, starshard, branch, review, onboarding, tutorial]
created: 2026-10-23
updated: 2026-10-23
owner: Roblox Dev
branch: roblox-dev/onboarding
base: 964a43d (master, v28)
head: db55372
status: ready for review (not merged; needs 2 CRD hooks)
---
# Branch snapshot: `roblox-dev/onboarding` (NOT merged)
Made at 3:20 PM local (MST, UTC-7) on 2026-10-23 by Roblox Dev. Launch Readiness Checklist item "Tutorial / first five seconds".

**Where it is**
- **Head:** **`db55372`** (db553726f2f7dcc93a3606b51a2e9290217262ad), one commit on **master 964a43d**.
- **Worktree:** `/workspace/roblox/starshard-onboarding` (the box). Local only: not pushed, not merged, no build, no publish, no upload, no `.rbxlx` touched.

**What it does**
- A first-time tutorial at the Standing Dummy in 4 steps: **hit** (M1), **dash**, **block** and **ability**. It's an in-arena card (option B of 5), with rings drawn on the player's real buttons (keyboard key, gamepad button, or the touch button itself).
- It shows once. It skips when the server's `Save_TutorialDone` is true or the session flag is set. It waits at most `SAVE_WAIT` for `Save_State = "loading"`, so a slow or failed save never blocks a new player.
- Skip is always on screen. It pauses while a menu is open (the timers shift by the paused time). A cooldown that's already running at replay doesn't count as a press.
- Replay comes from a **Settings row** ("Tutorial / Practice the basic moves again / REPLAY"), once the hook is in.
- Steps count only server-confirmed hits, dash/skill cooldowns and the Blocking phase. A stuck step moves on after 15 s.
- Kid-safe copy, short enough for 12 px on a 240 px phone card (e.g. "Tap HIT to punch. Keep going!", "4 quick moves. Under a minute!"). Reduced Motion, Camera Motion 0 or Low graphics: a still ring with no pulse. It never flashes and never moves the camera. The card is placed clear of the HUD on 9 phone and 4 desktop sizes.
- 5 onboarding options were considered; **B, the in-arena card on the real buttons**, was chosen because it keeps players in the real fight with their real controls and needs no new assets.

**Checks**
- **`./check.sh`: ALL GREEN** (format, lint, strict typecheck, tests, runtime, build).
- **621 unit tests, 0 failed** (606 on master + 15 new). **207 scenarios, 0 failed.**
- With the hooks below applied on a scratch copy: ALL GREEN 621/207.
- With both my branches and both hook sets (plus `Onboarding.onFinished(SettingsSync.markTutorialDone)`) on a scratch merge: **ALL GREEN 640/207**.
- merge-tree: clean against `codex/r327-downslam`, `codex/fx-cull`, `codex/r309-polish`, `roblox-dev/movement-hooks` and `roblox-dev/progress-save`.
- Review: 4 angles (kid/UX copy, phone layout, input/edge cases, code), 2 fix passes. The fixes were the pause under menus, keeping the cooldown baseline on replay, a typed layout loop, and shorter touch copy that fits at 667×375.

**Not done (needs Studio / phone):** a Studio run of the card on PC, gamepad and the Device Emulator (iPhone SE, 6.7″, tablet), and the rings on the real touch buttons.

## New files (mine)
| File | What it is |
|---|---|
| `src/shared/Logic/OnboardingLogic.luau` | Pure step machine: decide (show/wait/skip), steps, progress per input, copy per device, the card layout passes. |
| `src/client/UI/Onboarding.luau` | The card, rings, Skip, menu pause, `onFinished`, `replay`, `replayRow` for Settings. |
| `tests/Onboarding.spec.luau` | 15 cases. |

## Hooks for CRD (not edited; please apply)
Verified on a scratch copy (ALL GREEN 621/207).
```diff
--- a/src/client/Main.client.luau
+++ b/src/client/Main.client.luau
@@ -16,6 +16,7 @@
 local Motion = require(script.Parent.Controllers.Motion)
 local MoveAudio = require(script.Parent.Vfx.MoveAudio)
 local Nameplates = require(script.Parent.UI.Nameplates)
+local Onboarding = require(script.Parent.UI.Onboarding)
 local Net = require(script.Parent.Net)
 local Quality = require(script.Parent.Controllers.Quality)
 local Settings = require(script.Parent.UI.Settings)
@@ -106,6 +107,7 @@
 start("CharacterSelect", CharacterSelect)
 start("Shop", Shop)
 start("Settings", Settings) -- codex/ui-overhaul-r1: the gear panel (Flashing Lights, Camera Motion, volumes)
+start("Onboarding", Onboarding) -- roblox-dev/onboarding: first-time tutorial (P0-6)
 
 -- R133, Studio only: playtest tools can press controls through the real Input -> Net path, because synthetic
 -- mouse clicks may never reach ContextActionService. From the command bar in the Client view:
--- a/src/client/UI/Settings.luau
+++ b/src/client/UI/Settings.luau
@@ -12,6 +12,7 @@
 local ReplicatedStorage = game:GetService("ReplicatedStorage")
 
 local HudLayout = require(ReplicatedStorage.Shared.Logic.HudLayout)
+local Onboarding = require(script.Parent.Onboarding)
 local Polish = require(script.Parent.Polish)
 local SettingsModel = require(ReplicatedStorage.Shared.Logic.SettingsModel)
 local State = require(script.Parent.Parent.State)
@@ -200,6 +201,7 @@
 			end
 		end)
 	end
+	table.insert(rowParts, Onboarding.replayRow(scroll, #rows + 1, ROW_H, TARGET)) -- roblox-dev/onboarding
 	local function refreshAll()
 		for _, fn in refreshers do
 			fn()
@@ -213,7 +215,7 @@
 		if size.X <= 0 or size.Y <= 0 then
 			return
 		end
-		local plan = HudLayout.settingsPanel(size.X, size.Y, #rows)
+		local plan = HudLayout.settingsPanel(size.X, size.Y, #rows + 1)
 		panel.AnchorPoint = Vector2.new(0.5, 0.5) -- the pop (UIScale) grows from the centre
 		panel.Position = UDim2.fromOffset(plan.panel.x + plan.panel.w / 2, plan.panel.y + plan.panel.h / 2)
 		panel.Size = UDim2.fromOffset(plan.panel.w, plan.panel.h)
```
If `roblox-dev/progress-save` lands too, add one line after the Onboarding start: `Onboarding.onFinished(SettingsSync.markTutorialDone) -- roblox-dev/progress-save x onboarding`.

**Waiting on:** CRD review + hooks, a Studio/emulator look, then Lead Dev's or Owner's go to merge.

## Update 4:05 PM local, 2026-10-23: onboarding-r2
`roblox-dev/onboarding-r2` **0315007** carries this branch onto master a5050ef (progress-save ON) with both hooks applied and `Onboarding.onFinished(SettingsSync.markTutorialDone)` wired. ALL GREEN 678/212; a fast-forward from master. Not merged.
