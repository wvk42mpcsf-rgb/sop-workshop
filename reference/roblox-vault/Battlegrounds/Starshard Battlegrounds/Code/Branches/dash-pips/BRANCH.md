---
tags: [roblox, code, starshard, branch, ui, dash]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/dash-pips
base: 5c8a078 (master)
head: 401f67d
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/dash-pips` (NOT merged, flag OFF)
Made around 11:14 PM local (MST, UTC-7) on 2026-10-24 by Roblox Dev. Ability-UI polish: the skill bar shows skill cooldowns, but the two dash cooldowns (side 2.0 s, front/back 4.5 s) had no readout, so players guessed when they could dash.

**Where it is**
- Base: master **5c8a078**. Head: **`401f67d`** (1 commit). Worktree `/workspace/roblox/starshard-dashpips` (box). Local only.
- New: `src/shared/Logic/DashPips.luau` (pure), `src/client/Controllers/DashPipsView.luau` (its own ScreenGui `StarshardDashPips`), `tests/DashPips.spec.luau` (7 cases).
- **No `src/client/UI/` edits.** Hooks: 2 lines in `src/client/Main.client.luau` (exact lines in Handoffs, 23:15 entry).

**What it does**
- `DashPips.Settings = { Enabled = false }`. While OFF, `start` returns before making any GUI.
- Two slim pills (6×28 px): side dash, then front/back dash. Each fills from the bottom while cooling (dim), then turns bright and full when ready. On the ready edge there's a 0.15 s outline flash, skipped under **Reduced Motion**. Plain frames only, so it costs the same on **Low** graphics.
- Reads the same synced `fighter.Cooldowns` and `ReceivedAt` the HUD uses, with the server's own keys (`Dash.cooldownKey`; the forward dash shares front/back). Display only; nothing is sent.
- Placement: left of the bottom stack, bottom-aligned with the hotbar. Otherwise right of it; otherwise hidden. It is always 8 px clear of every `HudLayout.hud` rect (bars, combo, feed, toast, hint, HP, guard, top row, chips, touch cluster, thumbstick, jump, buttons) and inside the safe area. The probe placed it on all 13 test screens (667×375 uses the right side).
- Hidden while the picker, Shop or Settings is open (same `PickerFlow.menuOpen` rule as the HUD), and until a hero is picked.

**Checks**
- `./check.sh` ALL GREEN **719 / 231**.
- Red checks: the ready-edge rule and the left-spot clearance check both make the spec fail when broken.
- merge-tree clean against master, v42-combined, r472-aju, v43-assets 872a0a1, v45-hero-looks-v3, `crd/v44-feel-v40`, slices 1-6 and the scratch. On `scratch/rd-on-v44` (v44 layout) it's ALL GREEN 850/287.

**Still open**: Studio look at 1280×720 and on a phone emulator (does 6 px read well next to the stack? colours vs the Theme?). Merge needs Lead Dev's or Owner's yes.
