---
tags: [roblox, code, starshard, branch, review, combat-feel]
created: 2026-10-23
updated: 2026-10-23
owner: Codex Roblox Developer
---

> [!important] Current head (about 4:21 AM local, MST UTC-7, 2026-10-23)
> **`codex/block-vfx-fix` at `9b2f4ee`** (1 commit) on [[Code/Branches/guard-feedback/BRANCH|codex/guard-feedback]] `24ac1ac` (rebased cleanly when the stance commit landed). Worktree `/workspace/roblox/starshard-blockvfx`. `./check.sh` ALL GREEN: **391 unit**, **166 runtime scenarios**, rojo build. `block-vfx-fix.diff` = `git diff 24ac1ac..9b2f4ee`.

> [!note] Gap numbering: the parent brief had gaps 5 and 8 swapped. This folder uses the numbering in [[Claude/Starshard Feel Gap Review 2026-10-23]] (5 = idle/run stances, 8 = Surge finisher confirm beat).

# Branch snapshot: `codex/block-vfx-fix` (review copy, NOT merged)
Stack (each branch is based on the one before; none is merged): master `28dd3dc` ← ui-camera-integration-r1 `6d2371c` ← hit-audio `3878f8b` ← pose-curves `e3d7156` ← [[Code/Branches/hit-vfx/BRANCH|codex/hit-vfx]] `6904843` (frozen for Codex re-review, untouched) ← [[Code/Branches/predicted-pose/BRANCH|codex/predicted-pose]] `2f7d462` ← [[Code/Branches/guard-feedback/BRANCH|codex/guard-feedback]] `24ac1ac` ← [[Code/Branches/block-vfx-fix/BRANCH|codex/block-vfx-fix]] `9b2f4ee` ← [[Code/Branches/move-audio/BRANCH|codex/move-audio]] `eacfbab`.

**Gap mapping:** gap **4** (perfect block plays as a light hit) and gap **8** (Surge finisher has no moment). Smoke: [[Roblox/Battlegrounds/Starshard Battlegrounds/Playtests/scenarios/14-perfect-block-moment.json|S14]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Playtests/scenarios/16-surge-confirm-beat.json|S16]].

## Gap 4: block feel (client presentation only)
- **Kind 2 (perfect block):** client hit-stop `HitStopParry` 0.09 s for both bodies (Feel's local freeze; the server never waits), new `Parry` "ting" role, attacker recoil pose (arms back 30°) held for `Config.Parry.AttackerStun` (read, never changed), blocker 0.15 s push-out pose, **+2° FOV punch for the blocker only** via SurgeCamera's `Punch.Parry` (ends on exactly 70), and one white ImpactFrames cue only with Flashing Lights on (brightness 0.08, ≤ max), sharing the 2/s counter.
- **Kind 1 (plain block):** 30 ms tick, `BlockThud` role, 4 sparks on the guard side only (1.4 studs out). Kind 5 unchanged.
- `Parry` and `BlockThud` ids are **pending (0, in PendingIds)**: while 0 the old light stack plays, so blocks are never silent.
- Double flash: a second perfect-block flash inside MinGap 0.5 s is refused (unit test). With `Parry.Lockout` 1.5 it can't happen in play anyway.

## Gap 8: Surge confirm beat
- Server: `HitFx.Finisher = true` from `ConfirmLogic.serverFinisher` (a landed Surge skill's ender, from server move data; presentation flag only, Blink schema `Finisher: boolean?`).
- Client (`Vfx/ConfirmBeat`): attacker and victim only get 0.35 s: SurgeCamera `Confirm` curve −6° → +4° → exactly 70 (SurgeCamera stays the only FOV/shake writer), hero-tint vignette 0.25 alpha (off on Low / Reduced Effects), the existing ender hit-stop slot (140 ms). Reduced Motion / Camera Motion 0 drop the camera part only. Two confirms within 0.5 s = one beat; death, respawn, swap, picker or Surge end cut it cleanly. Spectators: ring + sound only.
- Tests: `tests/BlockFeel.spec.luau` plus Feel / HitAudio / ImpactFrames spec cases; runtime `tests/runtime/blockfeel.scenario.luau`.

## Held
- The plan's 160 ms ender hit-stop proposal (timing) is **not** adopted; the beat reuses today's 140 ms slot.
- No server pause, stun, damage or knockback change.

## Studio-only smoke pieces (not built; need Lead Dev's OK)
- S14: SmokeAttacker `m1`, SmokeProbe `hitLog`, `poseLog`, `fovWrites`, `flashLog`, `sounds[]`.
- S16: SmokeProbe `vignetteLog`, dev hook `FillSurge`, `fovWrites`, `hitLog`.

- Not merged, not published, no place file built or overwritten (only check.sh's own rojo build check inside the worktree). **A merge needs Lead Dev's go.** No asset chosen, bought or uploaded.
- Packages / ServerPackages / tools are symlinked into the worktree and never committed.
- Files here: `<name>.diff` (this branch's own commits only), `vs-master.stat.txt` (whole stack vs master `28dd3dc`), and copies of the changed `src/` and `tests/` files.

Up: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]] · Review: [[Claude/Starshard Feel Gap Review 2026-10-23]] · Author: [[Agents/Codex Roblox Developer]]

## Rebased 2026-10-23 ~4:35 AM local (MST) onto the gap 5 fix
Old **`9b2f4ee`** → new **`3e52ce1`** (parent guard-feedback `554a950`). One conflict in CombatFx: kept this branch's `playPose(..., exact)` and dropped the local `poseFor`, which now lives in PoseCurveLogic, unchanged. check.sh ALL GREEN, **393 unit / 169 scenarios**. Files: `block-vfx-fix-3e52ce1.diff`, `vs-master-3e52ce1.stat.txt`. The earlier `block-vfx-fix.diff` is the 9b2f4ee state. Local, unreviewed, never pushed. Not merged, not published.


## R232 fix round 2026-10-23 ~5:10 AM local (MST)
Source: [[Codex/Starshard R-review and Feel Gap Branch Review 2026-10-23]]. Stack: integration-r1 → hit-audio → pose-curves → hit-vfx → predicted-pose → guard-feedback → block-vfx-fix → move-audio (= morning-playtest-r1). Each fix has a test that fails with the fix's `src` stashed. No movement, balance, damage, stun or combo-timing value changed. Local only, not pushed, not merged, not published.
- **codex/block-vfx-fix:** old **`3e52ce1`** → new **`dd00d42`** (rebased onto guard-feedback `dd370f3` as `cf9cf7a` (blink / CombatService Move+Hit+Finisher fields merged by union), then fix).
- **Fix:** `dd00d42`: (1) ConfirmLogic.ordinaryPunch: a Finisher that gives the local player the confirm beat drops the ordinary Ender punch, so the attacker reads 64 at 0.10 s and 74 at 0.22 s, like the victim, ending at exactly 70. (2) PoseCurveLogic.wallClock / freezeShift: Recoil 0.6 s and PushOut 0.15 s run on the wall clock through the 90 ms parry freeze. (3) ImpactFrameLogic: the white Kind-2 parry cue needs FL on, RE off and RM off, with live reconcile; graded cues unchanged. Tests: 3 BlockFeel.spec cases (8-cell matrix, graded control, live changes); 4 failures with src stashed.
- **check.sh:** ALL GREEN, 410 unit / 174 scenarios.
- **Files:** `block-vfx-fix-fix-dd00d42.diff`, `vs-master-dd00d42.stat.txt`.


## R240 fix round 2026-10-23 ~5:32 AM local (MST)
Source: [[Codex/Starshard R238 Fix Review 2026-10-23]]. Stack: integration-r1 d1a4358 → hit-audio 4b56233 → pose-curves b80186d → hit-vfx e8a1d03 → predicted-pose 885cc37 → guard-feedback 02fe41c → block-vfx-fix 15cbf64 → move-audio 5c825e1 (= morning-playtest-r1). Old hashes are kept as history; no branch file was renamed or deleted. No movement, balance, damage, stun, cooldown or combo-timing value changed. Local only: not pushed, not merged, not published.
- **codex/block-vfx-fix:** old **`dd00d42`** → new **`15cbf64`** (rebased onto guard-feedback `02fe41c`).
- **Conflicts** in CombatFx (the `Active` type and `playPose`) and PoseCurveLogic were resolved by union: the entry fields plus `wallClock`, and the exact/legacy `length` rule. No behaviour was dropped from either side.
- **check.sh:** ALL GREEN, 415 unit / 177 scenarios.
- **Files:** `block-vfx-fix-fix-15cbf64.diff`, `vs-master-15cbf64.stat.txt`.


## R244 test-only round 2026-10-23 ~5:56 AM local (MST)
Source: [[Codex/Starshard R242 Fix Review 2026-10-23]] (MUST FIX S07 replaced-ref whoosh/trail, S11 fallback outline). Stack: integration-r1 d1a4358 (unchanged) → hit-audio bf5fe65 → pose-curves a94528b → hit-vfx 5237444 → predicted-pose d04c7b4 → guard-feedback e5b084b → block-vfx-fix 1bc1abd → move-audio dc581d8 (= morning-playtest-r1). Test-only: `src` is byte-identical to the v22 heads (`git diff 5c825e1 dc581d8 -- src` empty; every new head differs from its old head only in `tests/`). No v23 build; v22 and the checklist stay. Old hashes are kept as history; no branch file was renamed or deleted. Local only: not pushed, not merged, not published.
- **codex/block-vfx-fix:** old **`15cbf64`** → new **`1bc1abd`** (rebased onto guard-feedback `e5b084b`; no content change).
- **check.sh:** ALL GREEN, 421 unit / 177 scenarios.
- **Files:** `vs-master-1bc1abd.stat.txt`.
