---
created: 2026-10-23
tags: [starshard, ui, playtest]
---
# Starshard UI Feedback 2026-10-23

Up: [[Continuation Handoff]]

- 2026-10-23 7:12 AM local: Lead Dev reports an outside tester said the UI "needs MAJOR improvements." Specifics pending from Lead Dev (which screens: health/ult bars, move hotbar, menus, fonts, mobile layout).

## Specific complaints
- (pending from Lead Dev)
- Known (Jarvis, 7:13 AM): hero picker and menus were never restyled from the old neon-galaxy look; likely first to redo.

- 7:13 AM Lead Dev: "all of them" (every screen).

## Plan (7:13 AM)
- Full UI overhaul: menus, hero picker, HUD, hotbar, phone layout, to TSB/Jujutsu Shenanigans standard.
- Codex Roblox Developer audits every screen and builds a separate UI test file (v22 untouched); Claude pulls UI references; Codex reviews. Lead Dev tries it before any merge.

## Round 1 (7:37 AM)
- Built `starshard-battlegrounds-v23-ui.rbxlx`: flat dark style, damage-trail health bar, keybind hotbar, bigger phone buttons, Settings (flashing lights off by default), cleaner KO feed, restyled hero picker.
- Round 2: hit popups, phone shop, saved settings; Claude R265 references, Codex R264 review.

- 7:53 AM Lead Dev: "make it like the ones from battlegrounds and jjk shenanigans" (UI should match The Strongest Battlegrounds and Jujutsu Shenanigans style; original art only).

- 8:06 AM: Codex R264 MUST FIX: Settings panel and gear button off-screen on phones; fixed in round 2 (v24-ui).

## Round 2 (8:13 AM)
- `v24-ui`: JJS-style skill boxes 1-4, tappable Surge bar, HP on top, phone buttons around jump, punchier damage numbers, N HITS counter, portrait hero tiles; phone Settings overflow fixed. Codex R269 reviewing.

## Next steps
- Collect specifics, then hand to Codex/Claude for a UI pass aimed at TSB/Jujutsu Shenanigans-level HUD polish.
