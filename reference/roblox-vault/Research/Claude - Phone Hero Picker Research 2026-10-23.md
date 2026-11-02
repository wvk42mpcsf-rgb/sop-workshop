---
tags: [roblox, starshard-battlegrounds, ui, mobile, research]
type: research
niche: roblox-dev
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: partial (Claude hit its usage limit; handed off)
request: "R351 + R352 (Cozmo, 2026-10-23 14:38 / 14:39 local)"
confidence: low-medium
---
# Claude: phone hero picker research (PARTIAL, 2026-10-23)
R351/R352. ~2:55–3:05 PM local, Claude (R343 session). **Partial: Claude hit its session usage limit mid-research.** Research only; no code edited.

Builds on (per R352, not redone): [[Roblox/Battlegrounds/Starshard Battlegrounds/UI/TSB and JJS UI Study 2026-10-23]] (TSB/JJS phone HUD, movable buttons, Reset Layout, Surge bar as a button, §4.4 touch cluster, §4.8 picker), [[Codex/Starshard R267 Master and Phone Probe 2026-10-23]] (44 px minimum; safe widths 320/390 and 844×320), [[Codex/Starshard R279 Fix Review a1a060d 2026-10-23]] (360×640 picker/shop arithmetic; pass-row MUST FIX).

## Sourced today
**Roblox `ScreenInsets`** (Creator Docs enum page):
- `None`: "No insets are added to the fullscreen area." Background art only.
- `DeviceSafeInsets`: "Device safe area insets are added to the fullscreen area." Clears notches and cutouts, but not Roblox's top bar.
- `CoreUISafeInsets`: "Core UI insets are added to the DeviceSafeInsets area." Roblox recommends it for ScreenGuis with buttons or status messages.
- `TopbarSafeInsets`: "Unlike CoreUISafeInsets, this area's position and size is dynamic", limited to the top-bar strip (`GuiService.TopbarInset`).

## Spec so far (marked)
1. **Picker ScreenGui = `CoreUISafeInsets`** (sourced rule above). The background dim alone may use `None` so it covers the notch area.
2. **Card grid, phone landscape (844×390 design canvas):** 3 columns × 2 visible rows, so 6 of 15 heroes show without scrolling, plus a vertical `ScrollingFrame`. Cards ≥ 96×96 px after `UIScale` (well over the 44 px minimum). The role pill sits on the card's bottom edge, 10–11 px text. **Guess**, sized from R279's 360×640 numbers; needs the R267 probe run.
3. **Details plus PLAY on the right side**, PLAY ≥ 64 px tall in the bottom-right corner (thumb side, like the combat cluster in UI Study §4.4). **Guess:** thumb-reach research (Hoober, UXmatters 2013) wasn't re-read before the limit hit.
4. **Accidental presses:** select on tap, confirm only with PLAY. No hold-to-confirm. PLAY is ≥ 24 px from the grid. While the picker is open, the HUD and touch cluster are hidden (R279 finding 3, source-fixed; runtime proof pending). **Guess** for the 24 px gap.
5. **Portrait 360×640:** 2 columns, details become a bottom sheet, and PLAY spans the width at the bottom. Rows must reflow, not shrink (the R279 lesson).

## Not done (handed to Cozmo / the team)
- Read Roblox's Adaptive design and Mobile input pages (thumbstick/jump zones, default sizes).
- Thumb-reach source (Hoober) and touch-target sources (Apple 44 pt, Material 48 dp) to confirm items 3–4.
- Run Codex's R267 rectangle probe against this layout at 320/360/390 widths and 844×320.
