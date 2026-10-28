---
tags: [roblox, code, starshard, branch, ui, hud, surge]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/surge-lock
base: 5c8a078 (master)
head: a953c58
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/surge-lock` (NOT merged, flag OFF)
Made 11:59 PM local (MST, UTC-7) on 2026-10-24 by Roblox Dev (overnight slice 11, the "cooldown readout for skill keys" candidate). Master already has a skill-key readout (a drain sweep, seconds and a ready ping per box), so this slice fixes the one place it is wrong instead of duplicating it.

**Where it is**
- Base: master **5c8a078**. Head: **`a953c58`** (1 commit). Worktree `/workspace/roblox/starshard-surgelock` (box). Local only; not pushed, not merged.
- New:
  - `src/shared/Logic/SurgeLock.luau`: Settings, active, left, boxes, unlockEdges, slotRect. Pure.
  - `src/client/Controllers/SurgeLockView.luau`: its own ScreenGui `StarshardSurgeLock`, DisplayOrder 1.
  - `tests/SurgeLock.spec.luau`: 10 cases.
  - `tests/runtime/surgelock.scenario.luau`: 3 scenarios.
- Hooks: 2 lines in `src/client/Main.client.luau`, both tagged `-- roblox-dev/surge-lock (flag OFF)`:
  - `local SurgeLockView = require(script.Parent.Controllers.SurgeLockView)`, right after `local State = ...`.
  - `start("SurgeLockView", SurgeLockView)`, right after `start("HeroIntro", HeroIntro)`. This line deliberately sits away from dash-pips' line after `start("Hud", Hud)`, so the two merge cleanly.
- No `src/client/UI/` edits. No server changes.

**What was wrong (master)**
- During Surge, using any Surge skill starts `SurgeShared`. For `Config.Surge.SharedLockout` (**2.5 s**), `FighterState.tryMove` refuses every Surge skill.
- The hotbar (`UI/Hud` cooldownLeft) shows only each box's own key (`U1`–`U4`). So the other three boxes look ready (no drain, no seconds) while every press is refused.
- The unit parity case drives the real `FighterState` for all 15 heroes and finds this on every hero.
- `SurgeShared` is already in the synced `FighterState.Cooldowns`, so no network change is needed. CombatFx already uses the same key for its press-refused intent.

**With `SurgeLock.Settings.Enabled = true` (client only)**
- A box gets the overlay only while it is held by the lockout: Surge is on, and the lockout outlasts the box's own cooldown by more than the hotbar's 0.05 s threshold.
- The overlay:
  - An ink plate over the box's timer area (top 60%). The skill name stays visible below it.
  - A Surge-coloured bar that drains from the top.
  - The lockout seconds, in the hotbar's own format (`HudMeters.cooldownText`).
  - A Surge outline.
- When the lock lifts, a single gold outline flashes for 0.15 s. There is no flash under Reduced Motion, and there are no tweens.
- Plain frames plus one label per box, so Low graphics costs the same. It is non-interactive (never `Active`), so phone taps still reach the boxes. It hides while a menu is open, outside Surge, and with no hero.
- Box rects come from the same `HudLayout.hud` + `barsBlock` plan that UI/Hud lays out (bars rect = design × barsScale, centred). A spec checks this on 12 screens, desktop and touch.
- Display only: nothing is sent. The server still decides every press.

**Known trade-offs / for CRD**
- On gamepad, the box's key-glyph chip sits under the plate while that box is locked (≤ 2.5 s, when the skill can't be used anyway). Hud's KEY_HINTS isn't exported, and a copy would drift, so this was left as is.
- Follow-up presses skip the lockout on the server and aren't synced. A data guard pins that every Surge follow-up (today Hexcharge.SurgeSticky cd 9 ≥ chip life 6 + 2.5; Hopscotch.SkySkip cd 12 ≥ 1.2 + 2.5) ends before its box could ever show locked. The guard fails if that changes.

**Verification**
- `./check.sh` ALL GREEN **722/234**.
- Flag ON (flipped in source): 720/1 (only "off by default") and 234/0 scenarios.
- Scenarios run the real server for Shield (flag OFF), Ember and Tenfold (flag ON). The overlay is built from the actual FighterState packet:
  - box 2 is shown locked and the server refuses it (Ava idle, so only the lockout can refuse);
  - after the lock the overlay clears and the server accepts.
  - Negative control: with the server lockout removed, all 3 fail.
- 5 mutations bite: ignore Surge, S keys, no scale, lock even when own is longer, wrong key.
- Review (4 angles):
  - correctness: server parity for all heroes, follow-ups, Surge ending mid-lock;
  - UX/accessibility: number + bar + outline, not colour alone; RM; key chip trade-off;
  - performance: 4 small tables a frame only during Surge; writes only on change;
  - integration: merge-tree clean vs master, crd/v44-feel-v40, codex/v43-assets, scratch/rd-on-v44 and all 9 roblox-dev slices.
- Fix passes:
  - 1: Surge follow-up data guard.
  - 2: the "sends nothing" pin now checks real network use (Net require, FireServer, Remote*).

**Studio QA card (for Claude/CRD)**
- Flip `Settings.Enabled` in `ReplicatedStorage.Shared.Logic.SurgeLock` before Play.
- Fill Surge, activate it, use skill 1. Boxes 2–4 should show a Surge-tinted plate counting down from 2.5 while box 1 shows its own cooldown. Pressing 2 during the countdown does nothing; it works right after the plate clears with a gold blink.
- Check on desktop and on a phone emulator (overlay sits exactly on the boxes; taps still work). Check Reduced Motion (no blink) and Low graphics.
