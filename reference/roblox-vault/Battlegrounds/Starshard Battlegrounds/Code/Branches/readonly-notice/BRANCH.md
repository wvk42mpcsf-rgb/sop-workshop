---
tags: [roblox, code, starshard, branch, review, ui, save, accessibility]
created: 2026-10-23
updated: 2026-10-23
owner: Roblox Dev
branch: roblox-dev/readonly-notice
base: 029a3a5 (master)
head: aec120f
status: ready for CRD review (not merged)
---
# Branch snapshot: `roblox-dev/readonly-notice` (NOT merged)
Made at 7:34 PM local (MST, UTC-7) on 2026-10-23 by Roblox Dev, for CRD's SHOULD in its save-audit-fixes merge note: the client gave no warning when `Save_State = "readonly"`, so settings changed that visit were dropped silently.

**Where it is**
- **Base:** master **029a3a5**. **Head:** **`aec120f`**, one commit, fast-forwardable.
- **Worktree:** `/workspace/roblox/starshard-notice` (the box). Local only: not pushed, not merged, no publish, no upload, no `.rbxlx` touched.
- **Files:** new `src/client/SaveNotice.luau`, new `src/shared/Logic/SaveNoticeLogic.luau`, new `tests/SaveNotice.spec.luau`, and 2 lines in `src/client/Main.client.luau`. Nothing in `src/client/UI/` or `src/shared/Visual/` is edited (SaveNotice only *reads* `UI/Theme` colours and font).

**Wiring for CRD (Main.client.luau, the only edit outside new files)**
```lua
local SaveNotice = require(script.Parent.SaveNotice)  -- with the other requires
start("SaveNotice", SaveNotice) -- right after start("Settings", Settings)
```
(The ask was "at most a one-line start"; it needs the one require line too.)

**What it does**
- Watches the LocalPlayer's `Save_State` attribute (initial value + `GetAttributeChangedSignal`). The first time it reads `"readonly"` it shows **"Settings won't save this visit."** once per visit; never for `"loading"`, `"ready"`, `"off"`, nil or anything else.
- Own ScreenGui `StarshardSaveNotice`: `ScreenInsets = CoreUISafeInsets`, `ResetOnSpawn = false`, DisplayOrder 11 (same as the Hud toasts, so it shows over the picker at 10).
- One flat TextButton: Theme `panel` background (0.06 transparency), Theme `text`, 1 px Theme `stroke`, Theme body font at 14 px, 8 px corners. No images, no asset ids, no gradients, no CanvasGroup.
- 44 px tall; the whole notice is the tap/click target that hides it. Otherwise it hides itself after 6 s (`SaveNoticeLogic.HOLD`) and destroys its gui. Not gamepad-selectable, so it never steals the picker's selection (gamepad players get the 6 s auto-hide).
- **Motion:** one 0.25 s fade in and one out, no blink or pulse. Under Roblox **Reduced Motion** (`VfxBudget.reducedMotion()`, read at each fade) both are instant. **Low graphics:** nothing tier-dependent; it is one static frame with two tiny tweens, no per-frame work.
- **Placement** (`SaveNoticeLogic.place`, pure): top-down scan for a 220–300 × 44 px spot inside the safe area that never covers the HUD hard blockers (top row, HP, bottom stack, touch cluster / thumbstick / jump), the **tutorial card** (`OnboardingLogic.card`), or the picker's **PLAY**, SELECTED line and BACK. Pass 1 also keeps out of the Hud toast lane. Two sizes (750×369 and 320×568 touch) have no 44 px gap outside the lane, so there it may sit in the lane.

**Tests (`tests/SaveNotice.spec.luau`, 7 cases):** shows for readonly; never for ok / ready / loading / off / nil / junk (and those don't use up the one showing); shows once even if readonly fires again or flips back; a ready visit never shows; fade is 0 under Reduced Motion and ≤ 0.3 s otherwise; text, ≥ MIN_TEXT size and ≥ 44 px target; placement on 12 phone/desktop sizes × touch/non-touch stays inside the safe area and clear of the card, PLAY, BACK, HUD and (except the 2 sizes above) the toast lane.
- **`./check.sh`: ALL GREEN, 699 unit tests / 0 failed, 212 scenarios / 0 failed** (master: 692 / 212).

**Review (4 angles, 2 fix passes)**
- *Correctness / lifecycle:* initial value checked so a readonly set before the client starts still shows; `started` guard; hide is idempotent; cancelled fade tweens never run the destroy callback.
- *Layout / safe areas:* same ScreenInsets and `State.device == "Touch"` rule as Onboarding, so its rects line up with the card's. First probe found no spot on 750×369 / 320×568 touch and fell back over the thumbstick, so placement became two-pass (toast lane allowed only as pass 2) and the fallback moved to top centre.
- *Low graphics / Reduced Motion:* instant under Reduced Motion both ways; no tier path, no CanvasGroup (render-texture cost), no RenderStepped.
- *Kid-friendly / accessibility:* plain calm wording, no red/alarm colour, readable 14 px on panel (UiTheme contrast tokens), 44 px target.
- Fix pass 1: the `State.device` observer is now unsubscribed when the notice goes away (was a leaked listener). Fix pass 2: `Selectable = false` so gamepad selection can't land on a notice that then destroys itself.

**Merge checks:** `git merge-tree` clean vs master 029a3a5 and vs `roblox-dev/onboarding-r3` 4258b1f (not in master); the full lune suite on the r3-merged tree passes the SaveNotice specs (only the R300Lighting built-place tests fail there, because a scratch tree has no built place).

**Left open (for CRD)**
- Not Studio-checked yet: needs a look on a phone emulator in a readonly visit (e.g. force `Save_State = "readonly"` on the player in Studio).
- At DisplayOrder 11 it draws over Settings/Shop (9). If a player opens Settings within the 6 s it may sit over a row; a tap hides it. Could hide on menu open instead; left as is because the notice matters most in Settings.
- In pass 2 sizes it shares the toast lane; draw order with a Hud toast at the same DisplayOrder is undefined (both are short-lived).
- `"off"` (store couldn't open at all) shows nothing, per the ask; CRD may want it to show too.

**Merge** needs CRD's review and a direct yes from Lead Dev or Owner.
