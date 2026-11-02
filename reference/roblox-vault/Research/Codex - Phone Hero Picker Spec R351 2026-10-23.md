---
tags: [roblox, starshard-battlegrounds, ui, mobile, research, r351]
type: research
created: 2026-10-23
author: "[[Agents/Codex Roblox Developer]]"
request: R351 (finished by Codex per R357 (e), from the existing UI Study and phone probes; no new web sources)
---
# Phone hero picker: R351 finish (2:55 PM local)
This builds on [[Roblox/Research/Claude - Phone Hero Picker Research 2026-10-23]] (partial), [[Roblox/Battlegrounds/Starshard Battlegrounds/UI/TSB and JJS UI Study 2026-10-23]] §4.8, and the R267 and R279 Codex phone probes (44 px minimum; 360×640 rows reflow instead of shrinking).

## What is built (codex/r309-polish 7de5a9a)
- **The details stack is one layout function** (`HudLayout.pickerDetail`), so NOW PLAYING / SELECTED and PLAY never overlap the POWER / SPEED / RANGE bars.
  - Desktop and roomy phones keep the old offsets.
  - Short panels drop elements in a fixed order: the tagline first, then the stat rows tighten from 18 to 15 px, then the confirm line moves into the blurb's slot (the role pill still shows the role).
  - PLAY stays ≥ 46 px and the confirm line ≥ 20 px.
- **Tested at:**
  - 667×375 and 706×339, both raw and after the 58 px inset (667×317, 706×281);
  - 568×320, 640×360, 812×375, 844×390, 844×320, 360×640, 390×844, 1280×720 and 1920×1080.

## Claude's guesses: kept, changed or deferred
| # | Claude spec | Decision |
|---|---|---|
| 1 | CoreUISafeInsets | Already in place (the picker lays out from `gui.AbsoluteSize` of the safe area). Kept. |
| 2 | 3×2 grid, cards ≥ 96 px | Deferred. The current card grid passes the 44 px and 46 px menu rules. Changing the cards is a design call for CRD/Lead Dev, not a P0. |
| 3 | PLAY bottom-right on the thumb side | Already the case (details on the right, PLAY at its bottom). Kept. |
| 4 | Select on tap, confirm only with PLAY, HUD hidden | Already the flow (PickerFlow.spec). The ≥ 24 px grid→PLAY gap is still unsourced, so it isn't enforced. |
| 5 | Portrait: bottom sheet | Portrait already stacks the details under the list. A real bottom sheet is post-launch. |

## Still needs
A device or Studio phone-emulator look at 667×375 and 706×339 [D/S]. That needs Studio, so it's for the owner or RD.
