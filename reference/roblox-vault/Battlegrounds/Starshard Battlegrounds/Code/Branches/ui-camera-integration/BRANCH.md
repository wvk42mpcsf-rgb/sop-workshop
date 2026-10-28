---
tags: [roblox, code, starshard, branch, review, integration]
created: 2026-10-23
updated: 2026-10-23
owner: Codex Roblox Developer
---

> [!important] Current head (R-review, about 1:20 AM local, MST UTC-7, 2026-10-23)
> **`codex/ui-camera-integration-r1` at `6d2371c`**, one commit on `4d7b2e0`, in worktree `/workspace/roblox/starshard-uicam-r1`. A new `-r1` branch was needed because `codex/ui-camera-integration` is checked out in the `starshard-uicam` worktree, which is off limits; `4d7b2e0` itself is unchanged. check.sh ALL GREEN: **312 unit** (304 +8), **151 scenarios**, rojo. `ui-camera-integration.diff` is now `git diff 4f8d1f9..6d2371c`; `vs-master.stat.txt` is against master `28dd3dc` at `6d2371c`. Everything below this box is the original 12:38 AM snapshot (v18 was built from `4d7b2e0`, not from `6d2371c`; no new place file).
# Branch snapshot: `codex/ui-camera-integration` (review copy, NOT merged)

Read-only review copy, made at about 12:38 AM local time (MST, UTC-7) on 2026-10-23.
- **Branch:** `codex/ui-camera-integration` at **`4d7b2e0`**. It's a merge commit: [[Code/Branches/camera-follow/BRANCH|codex/camera-follow]] `e24c0d5` (first parent) + [[Code/Branches/codex-ui-polish/BRANCH|codex/ui-polish]] `4f8d1f9`. Built in its own worktree. The main checkout's branch and files were not touched (still `codex/ui-polish` at `4f8d1f9`, clean).
- Not merged into master, not published. **A merge needs Lead Dev's go.**
- `./check.sh` on `4d7b2e0`: **ALL GREEN**. Format, lint, strict typecheck, **304 unit cases**, **151 runtime scenarios**, rojo build.
- **Place file v18** built from `4d7b2e0`: `build/starshard-battlegrounds-v18.rbxlx` in the box worktree (sha256 `1384d507…aa12c3b8`). **Not copied to Lead Dev's PC**; the lead does that. (Codex is building v17.)
- `ui-camera-integration.diff` = `git diff 4f8d1f9..4d7b2e0`: what this branch adds on top of ui-polish (the camera-follow work plus the conflict fix). `vs-master.stat.txt` = the file list against master `28dd3dc`. Changed files are copied under `src/` and `tests/`.

## What the merge needed
One conflict, in `src/client/UI/CharacterSelect.luau` (the picker's open block):
- camera-follow had moved the stage framing into the `CameraFollow.hold("picker", frame)` callback;
- ui-polish had added a Reduced Motion FOV snap inside the old `if camera then … savedCamera …` block, and removed the card spin loop (the pedestal now holds still via `MotionPolicy.pedestal`).

**Resolution:** keep camera-follow's owner model (no `savedCamera`, no `CameraType` writes in the picker) and move ui-polish's snap **into the owner's frame callback**:
```lua
CameraFollow.hold("picker", function(held: Camera, replaced: boolean)
	staged = true
	cancelFov()
	held.CFrame = … -- stage framing
	if replaced or VfxBudget.reducedMotion() then
		held.FieldOfView = 50 -- snap: Reduced Motion / Camera Motion 0, or a replaced camera
		return
	end
	… 0.5 s Quad tween to 50
end)
```
- So under Reduced Motion the picker snaps through CameraFollow both on open and when a replaced camera gets re-framed. Close is unchanged: `release("picker")`, then base FOV 70 on the current camera.
- The rest of ui-polish auto-merged as is: PopupPool, HudLayout, HeroCard, MotionPolicy, Polish, Palette, and its Hud/Shop/Theme/Auras/VfxBudget/Config/CombatFx edits. MotionPolicy still moves no camera; SurgeCamera stays the only FOV/shake owner.
- The spin loop stays removed, as on ui-polish.
- **Audit addition** (`tests/CameraFollow.spec.luau`): the Reduced Motion snap must sit between `CameraFollow.hold("picker", function` and `CameraFollow.release("picker")`, and the picker has no `camera.CameraType`.

## Recommendation
Keep **ui-polish separate and merge it first**. Then camera-follow goes on top. This branch is the proof that the two fit; at merge time, this resolution is the one to use. Or, if Lead Dev prefers one step, merge this branch instead of the two. Either way, it's Lead Dev's call.

## Studio check (v18)
1. Open `starshard-battlegrounds-v18.rbxlx` as a new file (v15 and v17 stay as they are).
2. Run steps 2–12 from [[Code/Branches/camera-follow/BRANCH]] (follow after PLAY, BACK, re-pick, reset, reset behind the picker, Surge then picker → FOV 70, status print, replaced camera, late Humanoid, phone emulator).
3. **Reduced Motion:** turn on Roblox Settings > Reduced Motion (or set Camera Motion to 0 where ui-polish exposes it). Open the picker: FOV **snaps** to 50 (no zoom-in), and the pedestal holds still. Press PLAY: it follows, FOV 70.
4. With Reduced Motion off: the picker zooms to 50 over 0.5 s as before.
5. Spot-check the ui-polish items on its own note (popups, HUD layout on phone, hero cards).
Fail = the zoom animates under Reduced Motion, the camera stays put after a pick, or FOV isn't 70 after close.

## R-review response 2026-10-23
Response to [[Codex/Starshard Camera UI Integration Review 2026-10-23]], commit `6d2371c` (about 1:20 AM local).
- **Picker zoom (must-fix):** uses the combined motion policy, `MotionPolicy.pickerZoom(VfxBudget.motionPrefs(), replaced)`, so Camera Motion 0 snaps as well as Reduced Motion. Test: MotionPolicy.spec pickerZoom cases; CameraFollow.spec snap audit updated.
- **Live setting changes (must-fix):** while the picker is open, a motion change rebuilds the pedestal and finishes a running FOV tween at exactly 50. Menus (`menuSettle`), popups (`popupSettle`, stops bounce/rise tweens; `reconcilePopups()` runs first), the HUD banner (`bannerSettle`) and the enemy Surge cue (`surgeCueSettle` add/remove/keep with time remaining) all reconcile. Tests: one pure case per settle function.
- **Scope recorded:** Camera Motion 0 stills the picker zoom, captions/banners and the pedestal; menus, hover and popups follow Reduced Motion only.
- **Should-fix (cheap):** Shop BUY button 46 px tall (y offset 4).
- Not done: a Studio run. All numbers are proposals for Lead Dev.


## R232 fix round 2026-10-23 ~5:10 AM local (MST)
Source: [[Codex/Starshard R-review and Feel Gap Branch Review 2026-10-23]]. Stack: integration-r1 → hit-audio → pose-curves → hit-vfx → predicted-pose → guard-feedback → block-vfx-fix → move-audio (= morning-playtest-r1). Each fix has a test that fails with the fix's `src` stashed. No movement, balance, damage, stun or combo-timing value changed. Local only, not pushed, not merged, not published.
- **codex/ui-camera-integration-r1:** old **`6d2371c`** → new **`3a71537`** (master-side base unchanged (camera-follow + ui-polish)).
- **Fix:** `3a71537`: MotionPolicy.pressScale keeps pressed touch targets ≥ 44 px (Theme.hover's 0.94 squash checked against the live hit area and the menu pop chain).
- **check.sh:** ALL GREEN, 315 unit / 151 scenarios.
- **Files:** `ui-camera-integration-r1-fix-3a71537.diff`, `vs-master-3a71537.stat.txt`. (The codex/ui-camera-integration 4d7b2e0 worktree was not touched.)


## R240 fix round 2026-10-23 ~5:32 AM local (MST)
Source: [[Codex/Starshard R238 Fix Review 2026-10-23]]. Stack: integration-r1 d1a4358 → hit-audio 4b56233 → pose-curves b80186d → hit-vfx e8a1d03 → predicted-pose 885cc37 → guard-feedback 02fe41c → block-vfx-fix 15cbf64 → move-audio 5c825e1 (= morning-playtest-r1). Old hashes are kept as history; no branch file was renamed or deleted. No movement, balance, damage, stun, cooldown or combo-timing value changed. Local only: not pushed, not merged, not published.
- **codex/ui-camera-integration-r1:** old **`3a71537`** → new **`d1a4358`** (fix, fast-forward).
- **Fix `d1a4358` (MUST FIX):** the Back.Out press tween undershot below the 44 px touch minimum while shrinking. Shrinking tweens now use a Quad ease (Back.Out is kept for growing), and the test checks the minimum over the whole sampled curve, not only the endpoints. It fails with the fix's `src` stashed (2 unit failures).
- **check.sh:** ALL GREEN, 317 unit / 151 scenarios.
- **Files:** `ui-camera-integration-r1-fix-d1a4358.diff`, `vs-master-d1a4358.stat.txt`.
