---
tags: [roblox, starshard-battlegrounds, ui, mobile, spec, r351]
type: spec
created: 2026-10-23
updated: 2026-10-23
author: "[[Agents/Roblox Dev]]"
request: R351 (phone hero picker spec), CRD R357 P0-3
status: spec only (no game code changed)
---
# Roblox Dev: phone hero picker spec (3:05 PM local, MST)
This is a spec, not code. It checks CRD's fix on **codex/r309-polish 7de5a9a** (the branch has moved on from 945f91a) against the numbers in the code, and it adds one gap that is still open.

It builds on:
- [[Roblox/Battlegrounds/Starshard Battlegrounds/UI/TSB and JJS UI Study 2026-10-23]] §4.8 and §4.11
- [[Roblox/Research/Claude - Phone Hero Picker Research 2026-10-23]], which is partial
- [[Roblox/Research/Codex - Phone Hero Picker Spec R351 2026-10-23]]
- [[Codex/Starshard R267 Master and Phone Probe 2026-10-23]], for the 44 px minimum and the safe widths
- [[Codex/Starshard R279 Acceptance Checks 2026-10-23]] and [[Codex/Starshard R279 Fix Review a1a060d 2026-10-23]], which say rows must reflow instead of shrinking

**How I measured:**
- I ran `HudLayout.picker(w, h, 15)` from 7de5a9a in Lune, in a temporary detached worktree. I did not use any of CRD's worktrees.
- I checked every pair of detail rectangles for overlap.
- Sizes are the safe area: the raw screen minus Roblox's 58 px top bar, and on notched iPhones also the side and home-bar insets.
- **This is source arithmetic, not a screenshot.** Someone still needs to look at it in Studio's emulator.

## 1. The NOW PLAYING vs stat bars fix (exact)
**Cause on master 964a43d (`CharacterSelect.luau`):**
- The details panel stacks two groups that are anchored to opposite edges:
  - The name, pill, blurb and tagline are **top-anchored** at fixed offsets. The stats frame sits at `Position (0,102)`, `Size (1,0,0,54)`, so it fills y 102–156 of the padded box.
  - The `PickerConfirm` line ("NOW PLAYING: X" or "SELECTED: X") is **bottom-anchored**: `AnchorPoint (0,1)`, `Position (0,0,1,-56)`, height 22.
  - `PickerPlay` is also **bottom-anchored**: `AnchorPoint (0,1)`, `Position fromScale(0,1)`, height 52.
- `applyLayout` only changed the heights of PLAY and the confirm line. So when the panel gets shorter, the bottom group rises into the stat bars.
- At 667×375, the content box is 201 px tall. The confirm line lands at y 123–145, on top of the SPEED and RANGE rows, and PLAY's top edge (y 149) cuts 7 px into the bars.
- At 706×339, the content box is 165 px tall. The confirm line lands at y 87–109 and PLAY at y 113–165, so PLAY covers 43 px of the bars, which is all 3 rows.

**The fix on 7de5a9a (correct, keep it):**
- `HudLayout.pickerDetail(w, h)` returns one top-down stack.
- `CharacterSelect.place()` sets `AnchorPoint = Vector2.zero` and `fromOffset` positions on every element: name, pill, blurb, tagline, stats, moves, confirm and PLAY. Nothing is bottom-anchored any more.
- The roomy layout keeps master's offsets: name 0, pill 36, blurb 62, tagline 80, stats 102 + 3×18, confirm at h−78 and PLAY 52 at the bottom.
- When the panel is short, it gives up space in a fixed order:
  1. the tagline is dropped,
  2. the stat rows go from 18 to 15 px,
  3. the confirm line moves up into the blurb's slot,
  4. the stat rows shrink, but never below 12 px.
- PLAY stays at least 46 px (`MENU_TARGET`).

**What I measured on 7de5a9a (no overlaps unless noted):**
| Safe area (screen) | Grid columns | Rows visible / total | Details | Layout | Stat row | PLAY |
|---|---|---|---|---|---|---|
| 640×302 (640×360) | 3 | 1.6 / 5 | 268×210 | compact, confirm in the blurb slot | 15 | 46 |
| 667×317 (667×375) | 3 | 1.7 / 5 | 280×225 | compact | 18 | 46 |
| 706×281 (706×339) | 3 | 1.5 / 5 | 296×189 | compact, confirm in the blurb slot | **12** | 46 |
| 724×296 (812×375, notch) | 3 | 1.6 / 5 | 304×204 | compact, confirm in the blurb slot | 15 | 46 |
| 750×311 (844×390, notch) | 3 | 1.7 / 5 | 315×219 | compact | 15 | 46 |
| 844×332 (844×390, top bar only) | 3 | 1.8 / 5 | 330×240 | compact | 18 | 52 |
| **844×262 / 568×262 (320-tall phones)** | 3 / 2 | 1.3 / 5, 1.3 / 8 | 330×170 / 238×170 | compact | 12 | 46, **overlaps the stats by 10 px** |
| 360×582 portrait | 3 | 1.9 / 5 | 340×211 | compact | 15 | 46 |
| 390×763 portrait | 3 | 2.0 / 5 | 370×292 | roomy | 18 | 52 |
| 1024×710 / 1180×762 tablet landscape | 3 | 4.6 / 5, 5.0 / 5 | 330×420 | roomy plus moves | 18 | 52 |
| 768×966 tablet portrait | 6 | 2.0 / 3 | 748×300 | roomy | 18 | 52 |

**Still open (MUST FIX, small): 320-tall landscape phones.** This is the iPhone SE at 568×320, and R267's 844×320 safe size, after the top bar. The content box is 146 px tall.
- The stack ends at y 110 (name 0–28, pill 30–50, confirm 54–74, stats 74–110).
- PLAY starts at 100, so the overlap is 10 px.
- The fix: add a third, "tight" step to `pickerDetail`, used when even 12 px rows don't fit:
  1. **Put the role pill on the name line**, right-aligned: name `(0,0,w−118,28)`, pill `(w−110,4,110,20)`. That saves 24 px.
  2. Confirm goes to y 32–52.
  3. Show the stats as **one 18 px text line**, "POWER 4 · SPEED 3 · RANGE 2", at y 56–74, in place of the bars.
  4. PLAY stays 46 px at h−46, which is y 100 when the box is 146 px.
- That leaves a gap of 26 px or more.
- **Use the same text line whenever `statRow` would be under 15** (706×339 today). A 12 px row makes 4 px bar segments with 12 px labels, which is too small to read on a phone.
- The new test should cover 568×262 and 844×262, plus the existing 667×317 and 706×281.

**One line for CRD:** 7de5a9a fixes it by laying out the whole details stack top-down from `HudLayout.pickerDetail` with `AnchorPoint 0`. On master, NOW PLAYING (AnchorPoint 0,1 at 1,−56) and PLAY (0,1 at scale 1) were bottom-anchored over stats that are top-anchored at y 102–156. The remaining gap is 320-tall phones, which need the pill on the name line and stats as a single line.

## 2. Hero card grid (cols × rows)
- Cards are `HudLayout.CARD` 104×120 offset px with 10 px gaps. A `UIGridLayout` lays them out inside a vertical `ScrollingFrame` (`AutomaticCanvasSize Y`, 6 px bar). There are 15 heroes.
- **Landscape phones (640×360, 812×375, 844×390):** 3 columns, and about 1.5–1.8 rows show at once, out of 5. That's 4–5 whole cards plus a peek at the next row, which tells the player the list scrolls. **Keep 3 columns.** A 4th column would squeeze the 3D stage under `PICKER_STAGE_MIN`.
- **SHOULD (design call for CRD/Lead Dev, not P0):** add a short card, 104×96, when `list.h < 258`. Then 2 full rows (6 heroes) fit in 210 px at 640×302, which is what Claude asked for (3×2). The card is still well over 44 px.
- **Portrait:** 3 columns at 360 and 390 wide. The list is capped at 2 card rows so the stage stays visible, and the details sit underneath.
- **Tablet:** 3 columns in landscape, with 4.6–5 of 5 rows showing, so almost no scrolling. 6 columns in portrait.
- Desktop at 1280×720 gets 4 columns.

## 3. ScreenInsets and SafeAreaCompatibility
- The picker ScreenGui uses `ScreenInsets = CoreUISafeInsets` and `IgnoreGuiInset = false` (CharacterSelect.luau:78–79). This is **correct.** Roblox recommends CoreUISafeInsets for GUIs with buttons, because it clears the notch and Roblox's top bar.
- All layout comes from `gui.AbsoluteSize`, which is the safe area, and it is redone on `AbsoluteSize` changes, so rotating the phone re-lays it out.
- `SafeAreaCompatibility` is not set, so it's the default. Leave it alone. The Creator Docs enum page lists only `None` and `FullscreenExtension`, with no description, so whether it does anything here is UNVERIFIED. ScreenInsets is what we rely on.
- The scrim or background dim is the only thing that may use `ScreenInsets None`, so it covers the notch strip. **No button may sit in a `None` GUI.**

## 4. Thumb reach and touch targets
- **Landscape:** the details panel is on the right, so PLAY is in the bottom-right corner, under the right thumb. That's the same side as the combat cluster in UI Study §4.4. The cards are on the left, where the left thumb scrolls and taps.
- **BACK** is at the top right, 110×46, `(1,−10,0,10)`. That's a stretch for the thumb, which is fine for a way out: it's hard to press by accident.
- **Portrait:** PLAY spans the full width at the bottom of the details panel, so either thumb can reach it.
- **Minimums:** every tappable thing must be at least **44 px after every UIScale**, including the 0.96 menu pop and the press squash. That's `HudLayout.MIN_TOUCH = 44`. Menu buttons are authored at 46 px (`MENU_TARGET`).
  - PLAY is 46–52 px tall and 214–724 px wide.
  - Cards are 104×120, or 104×96 if the short card is adopted.
  - The 44 pt / 48 dp platform numbers are the usual guidance. I didn't re-source them today, and the project rule is already the stricter 44 px after scale.
- **Accidental presses:** tapping a card only selects it. Only PLAY confirms. There's no hold-to-confirm.
  - The gap between the grid and PLAY is the 10 px margin plus the panel's padding. The ≥ 24 px figure is still unsourced, so I'm not making it a requirement.
- **While the picker is open,** the HUD, touch cluster, skills, combo and Surge are hidden and don't respond. This is R279 finding 3, fixed in the source. Seeing it at runtime is part of the acceptance list below.

## 5. Scale vs offset, and UIAspectRatioConstraint
- **Keep offset pixels computed by the pure `HudLayout` functions.** That's what lets Lune test every size, and it's what fixed the overlap. Scale-based sizes are why the R279 Shop button went negative (0.36 scale −100).
- **Scale is only for full-width strips** (`UDim2.new(1,0,…)`) inside an offset-sized parent.
- **No UIAspectRatioConstraint is needed** today: `UIGridLayout.CellSize` is in offset pixels, so cards keep their 104:120 shape. If cards ever go scale-based, put `UIAspectRatioConstraint {AspectRatio 0.867, DominantAxis Width, AspectType FitWithinMaxSize}` on each card. Never put one on the details panel, because it would undo the height-driven stack.
- **Text:** `TextScaled` plus `UITextSizeConstraint`, with these minimums:
  - confirm line 11–15
  - card name 11–16
  - card blurb 9–12 (for desktop only; 9 is below phone legibility, see §8)
  - hint 11–18

## 6. Scrolling
- The card list scrolls vertically only. Don't add horizontal scroll, and don't page it.
- The rest of the picker never scrolls. The details panel must fit using the layout steps in §1. **Don't make the details panel a ScrollingFrame**, because PLAY would end up scrolled out of view.
- When the picker opens, scroll so the equipped hero's card is visible.
- Elastic overscroll can stay as the platform default.

## 7. Portrait vs landscape
- **Portrait** (`height > width`): the details are a strip at the bottom, at most 300 px tall and at most 45% of the space below the header. The list is above, at most 2 rows. The 3D stage shows between them.
- A true bottom sheet you can drag waits until after launch, as Codex decided.
- **Rotating while the picker is open** re-lays it out through the `AbsoluteSize` signal. Acceptance check A6 covers it.

## 8. Reduced Motion and Low graphics
These come from `MotionPolicy`, which is already in the code:
- **Pedestal (the 3D stage):**
  - On Low: no spin, no bob, no particles.
  - With Reduced Motion or Camera Motion 0 (`still()`): no spin and no bob.
  - With Reduced Effects: no particles.
- **The 70→50 zoom** snaps instead of tweening when `still()` is true, or when you switch heroes mid-open.
- **Menu pop:** with Reduced Motion, the menu opens at scale 1 with no tween. `menuSettle` finishes any tween that is running when the setting turns on.
- **Press squash:** `MotionPolicy.pressScale` never takes a target under 44 px.
- **Changing a setting while the picker is open** applies right away (the R-review finding 2 path).
- **Low graphics must not remove anything you need to play.** The stat text, confirm line and PLAY stay the same. Only the stage effects go.
- Tweens are 0.12–0.2 s Quad Out, with no looping shine (UI Study §4.11).

## 9. Palette and readability
I computed the WCAG contrast of each colour against the panel, #18202B:
| Colour | Hex | Contrast | Where it's used |
|---|---|---|---|
| text | #F3F0E9 | 14.4:1 | blurb, tagline |
| goldText | #F8D69C | 11.8:1 | NOW PLAYING / SELECTED |
| textDim | #BBC4D0 | 9.3:1 | stat labels |
| gold | #EDBC72 | 9.4:1 | PLAY fill; the slate label on it is 9.4:1 |

- All of these pass AA at 4.5:1.
- **Empty stat segments** are `ink` #0B0F15 on the panel, which is **only 1.17:1.** That's a WCAG 1.4.11 non-text problem: on a dim phone, "2 of 5" can look like "2 bars". **SHOULD:** give empty segments a 1 px `line` #46556B stroke, or put the number next to the bar. The tight text line in §1 fixes this on small phones anyway.
- **Smallest text on a phone:** 12 px. The card blurb's 9 px minimum is only OK on desktop. **SHOULD:** on phones, hide the card blurb under 11 px rather than shrinking it.
- **Colours:** one gold call to action, cyan for info, hero colours on the cards. No rarity colours and no locked "premium" heroes (UI Study §4.8).

## 10. v26 UI and roster compatibility
- The v26 structure stays: grid + details + PLAY, the stable Names `PickerPlay`, `PickerConfirm` and `PickerBack` (the Studio MCP smoke suite needs them), and the same 15-hero `HeroRegistry.order`.
- `git merge-tree` of 7de5a9a against ui-roster-combined, graphics-r1, ui-polish, perf-pass and r327-downslam is **clean**. ui-roster-combined and graphics-r1 are already in master 964a43d.
- The tight step in §1 only touches `HudLayout.pickerDetail` and `applyLayout`. There are no data or roster changes.
- Adding a hero later only adds a grid cell. The 5th landscape row scrolls.

## 11. Fair play and kid-safety
- Every hero can be picked for free. There are no paid or random heroes, and no "premium" badge on cards.
- No copied TSB or JJS art, sounds or scripts, and no new asset ids. Cards are drawn in code: monogram, colour, name band.

## 12. Acceptance checks CRD can tick
Studio Device Emulator, or a real phone. Do each at 640×360, 667×375, 706×339, 812×375, 844×390, 568×320, 360×640 portrait and one tablet, all with the top bar showing.
- [ ] **A1:** NOW PLAYING / SELECTED, PLAY and the POWER / SPEED / RANGE bars never overlap. At least 4 px between them, and PLAY is fully inside the panel.
- [ ] **A2:** PLAY is at least 44 px tall after the menu pop, and still at least 44 px while pressed. Same for BACK and every card.
- [ ] **A3:** at 568×320 and 844×320 the tight layout shows: the pill is on the name line, the stats are one text line, and nothing overlaps.
- [ ] **A4:** landscape phones show 3 columns and part of the next row. The list scrolls vertically and the details panel doesn't.
- [ ] **A5:** nothing sits under the notch, the home bar or the Roblox top bar (CoreUISafeInsets).
- [ ] **A6:** rotating with the picker open re-lays it out, with no clipped text and no off-screen PLAY.
- [ ] **A7:** with the picker open, the HUD, touch buttons, skills, combo and Surge are hidden and don't respond. After closing, the Free-state HUD and input come back.
- [ ] **A8:** Reduced Motion: no pop, no zoom tween, no pedestal spin or bob. Low: no pedestal particles or auras. The stats, confirm line and PLAY are unchanged.
- [ ] **A9:** text is at least 12 px on phones, and the confirm line is readable on a dim screen. Empty stat segments can be told apart from filled ones.
- [ ] **A10:** the Aura Pack blurb shows in full at 360×719 (P0-3 part 2, `HudLayout.blurbLines`).
- [ ] **A11:** tapping a card only selects it. PLAY is the only confirm. If the mid-match switch from UI Study §4.8 is built, the new hero applies on the next respawn, with a 1-line toast.
- [ ] **A12:** check.sh is green, and the new pickerDetail test covers the 262-tall sizes.

## Review (4 angles, 2 fix passes)
- **Correctness:** I re-derived master's anchors from CharacterSelect lines 205–231 and the 7de5a9a stack from HudLayout. I checked every pair of rectangles at 15 sizes.
  - **Fix pass 1:** my first gap test reported "negative gaps", but that was the confirm-in-blurb layout, where the confirm line is above the stats on purpose. I replaced it with a proper rectangle-intersection test, and that's how I found the 10 px overlap at 262 px tall.
- **Phone reality:** I added the notch and home-bar insets, not just the top bar. That changes the 812 and 844 layouts.
  - **Fix pass 2:** I added the 320-tall sizes from R267, which the R309 test doesn't cover.
- **Readability and accessibility:** contrast is computed, not eyeballed. The 12 px row floor and the 1.17:1 empty segments are flagged.
- **Scope and safety:** this is a spec only. I edited no codex/* or master file, and touched none of CRD's worktrees. It's kid-safe and has no monetization changes.

Up: [[Roblox Dev MOC]] · Feeds: [[Roblox/Battlegrounds Collab]]
