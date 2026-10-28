---
tags: [roblox, code, starshard, branch, review, vfx, camera, combat-feel]
created: 2026-10-23
updated: 2026-10-23
owner: Codex Roblox Developer
---

> [!important] Current head (R-review, about 1:27 AM local, MST UTC-7, 2026-10-23)
> **`codex/hit-vfx` at `6904843`** (4 commits): restacked onto [[Code/Branches/pose-curves/BRANCH|codex/pose-curves]] `e3d7156` → hit-audio `3878f8b` → integration-r1 `6d2371c`. New hashes: step 4 `92f2bae` (was `d2dddca`), R214 flash gate `13a4f96` (was `b381006`), picker Names `18fac6a` (was `0675332`), R-review `6904843`. Old hashes in the reflog. check.sh ALL GREEN: **362 unit**, **151 scenarios**, rojo. `hit-vfx.diff` is now `git diff e3d7156..6904843`. Older lines below are history.
# Branch snapshot: `codex/hit-vfx` (review copy, NOT merged)

Read-only review copy, made at about 1:01 AM local time (MST, UTC-7) on 2026-10-23.
- **Branch:** `codex/hit-vfx` at **`0675332`** (3 commits: step 4 `d2dddca`, the R214 flash gate `b381006`, the picker Names `0675332`), **stacked on** [[Code/Branches/pose-curves/BRANCH|codex/pose-curves]] `95c0de7` → [[Code/Branches/hit-audio/BRANCH|codex/hit-audio]] `9d454fc` → `codex/ui-camera-integration` `4d7b2e0`. This is step 4 of the [[Combat Feel Plan 2026-10-23]].
- **Restacked at about 1:07 AM local** onto hit-audio's R213 commit `9d454fc` with `git rebase --onto`. There were no conflicts and the change is the same; only the hash moved from `47bf503` to `d2dddca`. The old hash is still in the reflog.
- Built in its own worktree (`/workspace/roblox/starshard-hitvfx`). The main checkout and the other worktrees were not touched.
- Not merged and not published, and no place file was built for review (check.sh's rojo build check only). **A merge needs Lead Dev's go.**
- `./check.sh` on `0675332`: **ALL GREEN**. Format, lint, strict typecheck, **337 unit cases** (325 on pose-curves, +12), **151 runtime scenarios**, rojo build. (On `d2dddca` it was 336.)
- `hit-vfx.diff` is `git diff 95c0de7..0675332` (this branch's 3 commits). `vs-master.stat.txt` is the file list against master `28dd3dc`. The changed files are copied under `src/`, `tests/`.
- **Client-side only.** No server file, move data, remote, hit-stop or balance number changed. No asset ids.

## What it does
**FOV punch (`SurgeCameraLogic` punch channel; `SurgeCamera.punch(kind)`):**
- Only for **your own** server-confirmed hits and dashes:
  - Heavy hit: +2° (50 ms in, 150 ms back).
  - Ender hit: +4° (50/200).
  - Dash: +3° over `Config.Dash.Duration` 0.22 s, then 180 ms back.
- Hits count on kinds 0, 3 and 4 (hit, guard break, counter). It never punches on blocked, parried or immune hits, or for someone else's hit.
- **Clamp:** overlapping punches sum and clamp to **+6 / −12**. The punch plus a playing Surge cinematic is clamped to the same range; the Surge's own −10..+2 is unchanged. At most 4 live punches (the oldest drops).
- **Gates:**
  - Zero while the picker or **CameraFollow holds the camera** (`CameraFollow.held()` or `State.selectOpen`), under **Reduced Motion**, under Reduced Effects, or at **Camera Motion 0**.
  - **Low ×0.5.** Otherwise ×Camera Motion (0–1).
  - These are checked again every frame. If one turns on mid-punch, the punches drop and the base is written back.
- **SurgeCamera stays the only FOV writer.** The same render step and release path are used, and every end ends on exactly `BaseFov` 70. Death, respawn, a camera change and the picker opening cancel the punches too.

**Hit flash (`Vfx/HitVfx`, via `VfxBudget.flash`, a Highlight slot):**
- The victim flashes on landed contact (kinds 0, 3, 4) for 80/100/120 ms (Light/Heavy/Ender).
- **White fill only with Flashing Lights on AND Reduced Effects off AND Reduced Motion off** (R214, `b381006`: Reduced Motion or Reduced Effects falls back to the outline even with Flashing Lights on, the same rule as the FOV punch). A white flash also takes a place in the **ImpactFrames rolling counter**, so white flashes and impact frames together stay at 2 per second (`ImpactFrameLogic.recordFlash`).
- Otherwise it's an **outline-only tint in the attacker hero's glow**. Flashing Lights defaults off, so the outline is the default.
- `VfxBudget.flash` **never replaces** an existing highlight (the local target or an enemy Surge cue). It's capped and ordered like every other highlight, at priority 1, under the Surge cue's 5.

**Sparks:**
- One `VfxBudget.claim` slot each. The bursts are in the attacker's glow plus a white core of 35%, authored at 8/11/14 per weight.
- The sizes are `VfxBudget.burst` (Low half, Reduced Effects 10%). **Reduced Motion halves** the authored count.
- They use the built-in sparkle texture.

**Smear Trail:**
- One pooled Trail (`VfxBudget.acquire`) on the striking hand: right on odd chain steps, left on even.
- It starts at SmearOn, the same whoosh lead before first contact that hit-audio uses, and lasts **0.10 s** (in the 0.08–0.12 range), using a `claim` slot.
- **Off on Low, under Reduced Effects and under Reduced Motion. On a phone, only your own swings get one.**
- It's dropped if a newer MoveFx replaced the swing.

## Tests (+11, `tests/HitVfx.spec.luau`)
- The kicks and clamp values, including Dash rise = `Config.Dash.Duration`.
- Every gate: held, Reduced Motion, Reduced Effects, Camera Motion 0, Low ×0.5 and the clamp.
- The envelope: exactly 0 at the ends.
- 3 enders clamp to +6.
- The MaxActive cap.
- Surge + punch frame by frame stays within 58..76 and ends on exactly 70.
- Triggers: only your own Heavy/Ender on kinds 0/3/4, and `Dash.*`.
- The flash mode table.
- The shared rate counter blocks a third flash and then an impact frame.
- Spark counts and the smear gates, hand and window.
- **A source audit:**
  - SurgeCamera is the only `FieldOfView` writer in Controllers, Vfx and shared code.
  - HitVfx creates no Highlight itself and uses `VfxBudget.flash/claim/burst/acquire` and `ImpactFrames.claimFlash`, with no asset ids.
  - `VfxBudget.flash` never replaces a highlight.
  - The SurgeCamera gates are present.
  - CombatFx wires all four calls.
- I mutation-checked it by dropping the held/Reduced Motion gate, and the spec fails.

## Proposals (Lead Dev's OK needed)
All the numbers in `Config.Camera.Punch` and `Config.Feel.HitVfx`: the kick sizes and timings, flash lives, spark counts, core share, the Reduced Motion spark scale, the smear life and width, and the flash priority. Every hero gets these, not only the pose-curve A/B pair; a per-hero flag can be added if Lead Dev wants the A/B to cover vfx too.

## Studio check (after the lead builds a place file)
1. Hit the dummy with an M1 chain. Hit 4 should give a small FOV kick (+2°) and an ender a bigger one (+4°). Dash and you get a short +3° widen, and the FOV settles back to 70 every time.
2. Turn on Reduced Motion, or set `Set_CameraMotion` to 0: no kick at all. On Low you get half-size kicks.
3. Open the hero picker mid-combo: no kick while it holds the camera, and the picker's 50° view is untouched.
4. With `FlashingLights` off (the default), the dummy gets a hero-coloured outline blink on each landed hit. Set the LocalPlayer attribute `FlashingLights` true and it gets a soft white blink, at most 2 per second together with impact frames.
5. Sparks appear in your hero's colour. On Low or Reduced Effects there are visibly fewer.
6. A short hand smear shows on swings on Medium/High. None on Low or with Reduced Motion on.
Fail = any FOV drift away from 70 after the action, a kick under Reduced Motion, a white flash with Flashing Lights off or with Reduced Motion on, or a lost target or Surge outline after a hit.

Up: [[Combat Feel Plan 2026-10-23]]

## Follow-ups (about 1:12–1:16 AM local, 2026-10-23)
- **`b381006`, R214 flash gate.**
  - `HitVfxLogic.flashMode(flashingLights, reducedEffects, underRate, reducedMotion?)` returns "white" only when none of the reductions is on. `HitVfx.flash` passes `VfxBudget.reducedMotion()` and doesn't spend a rate-counter slot when white isn't allowed.
  - New test: "R214: Reduced Motion or Reduced Effects forces the outline even with Flashing Lights on and rate room".
  - Mutation check: dropping the Reduced Motion term fails that test (336 passed, 1 failed). Reverted.
- **`0675332`, picker Names (UI naming only).**
  - The `StarshardSelect` buttons are now `PickerPlay`, `PickerBack` and, under `Cards`, `HeroCard_<heroId>` (for example `HeroCard_Stone`, `HeroCard_Shield`).
  - No behaviour or layout change, and no test change. Nothing looked them up by the default name.
  - This is for the [[Roblox/Battlegrounds/Starshard Battlegrounds/Playtests/Studio MCP Smoke Plan 2026-10-23|Studio MCP smoke suite]].
- **Studio check (adds to step 4 above):** set `FlashingLights` true, then turn Reduced Motion on. The dummy should get only the hero-colour outline, never the white blink.

## R-review response 2026-10-23
Response to [[Codex/Starshard Hit VFX Review 2026-10-23]], commit `6904843` (about 1:27 AM local). The flash gates and picker Names had already passed (as `b381006`/`0675332`).
- **Live amplitude (must-fix):** a punch stores its unscaled peak plus the scale it was admitted at, and `punchOffset` applies `liveScale(admitted, current)` = min of the two, clamped 0..1 (NaN → 0). Dropping a setting (High→Low, Camera Motion 1→0.25) takes effect on the next frame; raising it never jumps a playing punch up; the next punch uses the new scale. Peaks are never rewritten, so repeated changes can't drift toward 0, and every end is exactly `BaseFov` 70. A real 0 setting still clears punches. The Surge channel uses the same `liveScale`. Tests: live High→Low / motion 0.25 on a +4 Ender (clamped, back to 70, 50 back-and-forth changes with no drift); Low→High no-jump.
- **Ownership (must-fix):** `ownership(held, yielded)` → write / yield / wait / restore. While CameraFollow or the picker holds the view, SurgeCamera cancels its Surge and punches and writes **nothing**; when the view comes back it restores 70 once. `release()` skips its write while held; opening the picker yields without writing (so the picker's 50 snap isn't overwritten); `play()`/`punch()` are refused while held. Tests: a frame-loop sim (zero writes during the hold, exactly one 70 after) and a source audit of step/release/selectOpen.
- **Global Surge gates (must-fix):** the Surge cinematic and its reveal shake are 0 under Reduced Motion or Camera Motion 0 and scale with Camera Motion; a live change cancels a playing Surge. Test: amplitude/revealShake matrix + wiring audit.
- **Cancellation (must-fix):** the delayed smear uses hit-audio's `swingLive` seam (and the alive check), like the whoosh. Test: source audit.
- Known, bounded: an already-spawned smear or white flash finishes its 0.1–0.12 s life after a setting change rather than popping off.


## R232 fix round 2026-10-23 ~5:10 AM local (MST)
Source: [[Codex/Starshard R-review and Feel Gap Branch Review 2026-10-23]]. Stack: integration-r1 → hit-audio → pose-curves → hit-vfx → predicted-pose → guard-feedback → block-vfx-fix → move-audio (= morning-playtest-r1). Each fix has a test that fails with the fix's `src` stashed. No movement, balance, damage, stun or combo-timing value changed. Local only, not pushed, not merged, not published.
- **codex/hit-vfx:** old **`6904843`** → new **`e8bcb8f`** (rebased onto pose-curves `fd0d833`).
- **Fix:** `e8bcb8f`: SurgeCamera lifecycle no longer depends on a live envelope. cancel() and CurrentCamera replacement release / retarget the binding even with both channels empty (no wedge after a yield), never write the old camera or into another holder's view, restore exactly 70 on the new camera when the hold ends, and admit fresh effects afterwards (SurgeCameraLogic.Life, driven through the review's sequences).
- **check.sh:** ALL GREEN, 375 unit / 153 scenarios.
- **Files:** `hit-vfx-fix-e8bcb8f.diff`, `vs-master-e8bcb8f.stat.txt`.


## R240 fix round 2026-10-23 ~5:32 AM local (MST)
Source: [[Codex/Starshard R238 Fix Review 2026-10-23]]. Stack: integration-r1 d1a4358 → hit-audio 4b56233 → pose-curves b80186d → hit-vfx e8a1d03 → predicted-pose 885cc37 → guard-feedback 02fe41c → block-vfx-fix 15cbf64 → move-audio 5c825e1 (= morning-playtest-r1). Old hashes are kept as history; no branch file was renamed or deleted. No movement, balance, damage, stun, cooldown or combo-timing value changed. Local only: not pushed, not merged, not published.
- **codex/hit-vfx:** old **`e8bcb8f`** → new **`e8a1d03`** (rebased onto pose-curves `b80186d`; no content change).
- **check.sh:** ALL GREEN, 377 unit / 153 scenarios.
- **Files:** `vs-master-e8a1d03.stat.txt`.


## R244 test-only round 2026-10-23 ~5:56 AM local (MST)
Source: [[Codex/Starshard R242 Fix Review 2026-10-23]] (MUST FIX S07 replaced-ref whoosh/trail, S11 fallback outline). Stack: integration-r1 d1a4358 (unchanged) → hit-audio bf5fe65 → pose-curves a94528b → hit-vfx 5237444 → predicted-pose d04c7b4 → guard-feedback e5b084b → block-vfx-fix 1bc1abd → move-audio dc581d8 (= morning-playtest-r1). Test-only: `src` is byte-identical to the v22 heads (`git diff 5c825e1 dc581d8 -- src` empty; every new head differs from its old head only in `tests/`). No v23 build; v22 and the checklist stay. Old hashes are kept as history; no branch file was renamed or deleted. Local only: not pushed, not merged, not published.
- **codex/hit-vfx:** old **`e8a1d03`** → new **`5237444`** (rebased onto pose-curves `a94528b`, then one test-only commit on top).
- **Test commit `5237444`:** tests/HitVfx.spec.luau +145. S07: the replaced ref's delayed smear enables 0 Trails after canceledAt and the newer ref's 1 (real seam + real HitVfxLogic.smearWindow delay, positive + mutant-gate sensitivity controls); audit that HitVfx.smear's delayed callback checks stillCurrent() before VfxBudget.acquire. S11: the 8-cell FL×RM×RE matrix gives the fallback outline in all 7 forbidden-white cells and white only in FL on/RM off/RE off (control), rate-full gives outline, FlashLife 0.08/0.1/0.12; audit that flash() builds the glow outline with no fill and always reaches VfxBudget.flash(…, flashLife) (no early out), onHit flashes every landed hit, and VfxBudget.flash admits an unoccupied model then ends it after `seconds` while refusing an occupied one. Mutation-proved (outline early-out, smear gate removed, onHit flash removed: each fails its R244 test; src restored).
- **check.sh:** ALL GREEN, 383 unit / 153 scenarios.
- **Files:** `hit-vfx-r244-5237444.diff`, `vs-master-5237444.stat.txt`.
