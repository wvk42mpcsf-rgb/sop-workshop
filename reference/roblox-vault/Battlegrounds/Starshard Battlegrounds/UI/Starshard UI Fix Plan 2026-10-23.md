# Starshard UI Fix Plan — 2026-10-23

Goes with [[Starshard UI Audit 2026-10-23]]. Branch `codex/ui-overhaul-r1`, head `ae2832b` (not merged; Lead Dev tries the build first). Build: `build/starshard-battlegrounds-v23-ui.rbxlx`, SHA-256 `c3f90352a21b60128aeaa301f7f5e4b77c6a2fd69dc8d410def4fb79e5a7ef97`.

## P0: done on the branch
- [x] Flat dark theme with tokens (UiTheme.luau and the Theme.luau rewrite). Removed gloss and shine.
- [x] HP bar with damage trail, ticks, health tone colour and "hp / 100" text.
- [x] Surge bar shows the key when ready ("SURGE READY · G").
- [x] Hotbar slots with radial sweep, number timer, keycap and dimmed glyph.
- [x] Phone buttons: round, colour-coded by action, motion-free press, all at least 44 px.
- [x] Settings menu: flashing lights (off by default), camera motion, SFX and music.
- [x] KO feed: kid-safe wording, cap of 5, 6 s life, my KOs highlighted.
- [x] Picker pedestal: clean showroom instead of the galaxy stage.

## P1: partly done
- [x] Picker cards (role, blurb, stars, lock) plus details panel and PLAY/BACK.
- [x] Shop touch targets 32 → 46 px; honest-wording test.
- [x] Top-row chip contrast fix.
- [ ] Restyle hit and combo popups (`CombatFx.luau`, `VfxBudget.popup`, `PopupPool.luau`) to the new theme.
- [ ] Full phone layout pass for the Shop (one column under 600 px wide).
- [ ] Save Settings between sessions (they reset every session today). Needs a design decision; no DataStore was added.
- [ ] Hide the HP bar while health is full? JJS does this; we'd need to decide whether we want it.

## P2: later
- [ ] Gamepad focus navigation (`GuiService.SelectedObject`) for Settings, Shop and picker.
- [ ] UI Scaling slider (as JJS has) and movable mobile buttons.
- [ ] Title/main menu screen, if Lead Dev wants one (none exists today).
- [ ] HTML/PNG mockups from real TSB/JJS reference screenshots once Claude pulls them.

## Studio checks before merge
1. The ⚙ glyph renders in the chosen font (fallback "SET" if it shows as a box).
2. The radial sweep drains clockwise and lines up at 12 o'clock.
3. The keycap chip offset on the hotbar slots.
4. Long skill names on touch buttons truncate cleanly.
5. Pedestal floor, wall and lighting look right in the picker.
6. RichText sizes on HP and the KO feed.
7. Each Settings toggle actually takes effect (flashing lights, camera motion, volumes).
8. Safe areas and thumbstick and jump overlap in the Device Emulator (iPhone with a notch, small Android).

## Round 2 (codex/ui-overhaul-r2, 8:12 AM local, 2026-10-23)

Head 5e0018f2f970761d3a47e5e5770111455623afde, 2 commits on ae2832b. ./check.sh ALL GREEN: 486 unit tests, 184 runtime scenarios. Build `build/starshard-battlegrounds-v24-ui.rbxlx` (read-only), SHA-256 28a3c54b6f6357b82675a5896dc296678c32004c7757607376f0ebbbdcf3988e, built 8:11 AM local. Not merged, not copied to Lead Dev's PC yet.

**R264 fix, separate commit 308f95d60dba244be4df8ffaa4cc82673aa961fd** (for Codex recheck; diff `Code/Branches/ui-overhaul-r2/r264-fix-308f95d.diff`):
- MUST FIX 1: `HudLayout.settingsPanel(w, h, rows)`: width min(520, safe − 20), centred; narrower than 440 → each row stacks (label, then controls on their own line, full 46 px); rows in a ScrollingFrame; close (46 px) in the header, inside the panel; reflows on every AbsoluteSize change (rotation). Tapping the dim backdrop also closes. No uniform shrink below the touch floor.
- MUST FIX 2: the top row shrinks the non-interactive Shards chip first (to 56), then HEROES / SHOP, so the gear fits a 320 px safe width with full 44 px targets.
- Tests: 320x640, 320x700, 340, 360, 390x700 top rows; Settings at 390x700, 844x320, 320x568, 568x320, 1280x720, 360x640, 640x360, plus rotation and the 0.96 menu-pop floor.

**Round 2 features (5e0018f):** numbered hotbar boxes, HP over Surge over hotbar stack, tap-the-bar Surge on phone, jump-hugging phone cluster with the thumbstick zone clear, HUD hit counter, slam-in damage numbers, portrait hero tiles. Details and sources in the Audit round-2 section.

Still open: Claude R265 references (re-tune sizes and colours when they land); Shop phone reflow; gamepad focus; HP hide-at-full option (JJS) not done.

### Studio checks for v24
1. Phone emulator (iPhone with notch, small Android, 320 wide): the cluster doesn't cover the Roblox jump button; the thumbstick corner is empty; hotbar boxes and the Surge band tap correctly.
2. Surge bar: "TAP TO SURGE" on phone, "SURGE READY · G" on PC; tapping the bar fires Surge; no flashing.
3. Hotbar: numbers, key chips, names, cooldown dim + sweep + timer for each hero; long names fit.
4. Hit counter on my combos (3+), colour steps at 5 and 10; damage numbers slam and tilt; with Reduced Motion on they are still and level; on Low they are plain.
5. Picker tiles: initials, name band, gold SELECTED frame, lock on unowned; PLAY works; pedestal preview.
6. Settings in portrait 390 and 320 wide and in 320-high landscape, before and after rotation: close reachable, rows scroll, every control >= 44 px, backdrop tap closes.


## Claude addition (2026-10-23)
R265 references are in [[Claude/Starshard UI References 2026-10-23]]. These are JJS facts from the JJS wiki; TSB facts are thinner, and the unverified ones are marked. Changes for r2, in priority order:
1. The evasive bar goes on both platforms, between Surge and the hotbar on the right.
2. HP hides at full after 3 s, with an "Always show HP" toggle.
3. Tag strips (HIT/HOLD/TOGGLE/TARGET) on the skill boxes.
4. A one-time 0.3 s white→gold sweep when Surge fills, instead of a flash.
5. (P2) UI Scaling, Toolbar Offset and a phone Lock/Reset Layout editor.
6. Settings tabs General/Controls/Audio/Performance, plus See FPS.
7. A Hide KO feed toggle.

The build numbers table is in section 3.

- 10:36 AM local: see also [[TSB and JJS UI Study 2026-10-23]] (spec, gap list and prioritised changes).
