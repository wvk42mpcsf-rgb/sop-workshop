---
tags: [roblox, code, starshard, branch, review, animation, combat-feel]
created: 2026-10-23
updated: 2026-10-23
owner: Codex Roblox Developer
---

> [!important] Current head (R-review, about 1:25 AM local, MST UTC-7, 2026-10-23)
> **`codex/pose-curves` at `e3d7156`**: restacked onto hit-audio `3878f8b` (step 3 now `74c603b`; old `95c0de7` in the reflog), plus the R-review commit `e3d7156`. check.sh ALL GREEN: **344 unit**, **151 scenarios**, rojo. `pose-curves.diff` is now `git diff 3878f8b..e3d7156`. Older lines below are history.
# Branch snapshot: `codex/pose-curves` (review copy, NOT merged)

Read-only review copy, made at about 12:54 AM local time (MST, UTC-7) on 2026-10-23.
- **Branch:** `codex/pose-curves` at **`95c0de7`**. It's one commit **stacked on** [[Code/Branches/hit-audio/BRANCH|codex/hit-audio]] `9d454fc`, which sits on `codex/ui-camera-integration` `4d7b2e0`. This is step 3 of the [[Combat Feel Plan 2026-10-23]].
- **Restacked at about 1:07 AM local** onto hit-audio's R213 commit `9d454fc` with `git rebase --onto`. There were no conflicts and the change is the same; only the hash moved from `bf112c5` to `95c0de7`. The old hash is still in the reflog.
- Built in its own worktree (`/workspace/roblox/starshard-poses`). The main checkout and the other worktrees were not touched.
- Not merged and not published, and no place file was built. **A merge needs Lead Dev's go.**
- `./check.sh` on `95c0de7`: **ALL GREEN**. Format, lint, strict typecheck, **325 unit cases** (315 on hit-audio, +10), **151 runtime scenarios**, rojo build.
- `pose-curves.diff` is `git diff 9d454fc..95c0de7` (this step only). `vs-master.stat.txt` is the file list against master `28dd3dc`. The changed files are copied under `src/`, `tests/`.
- **Client-side only.** No server file and no move data changed. The poses fit inside today's `hits[i].at` and `duration`.

## What it does
**New `src/shared/Logic/PoseCurveLogic.luau` (pure):** one scale per frame, `strike`, applied to a pose in degrees, so it can go past 1 and below 0 exactly.
- **Anticipation:** the first `Anticipation` 50% of the first contact time. It eases out to a counter-pull: the pose mirrored, sized so the largest joint angle is `CounterPullDeg` 20°. The Root dips `RootDip` 0.2 studs.
- **Wind-up held:** this lasts until `SnapTime` (1/30 s, about 2 frames at 60 Hz) before contact.
- **Snap:** an ease-in to `Overshoot` 110% **exactly on `hits[i].at`**.
- **Contact hold:** it settles 110%→100% over `Hold` Light/Heavy/Ender = **60/90/120 ms**. The hold is capped at `HoldShare` 50% of the time left after the last contact. Hit-stop adds on top, because CombatFx still shifts the start while the fighter is frozen.
- **Multi-hit moves:** between contacts it eases to `BetweenHits` 70%, then snaps again onto each hit's own `at`.
- **Recover:** an ease-in-out to 0 by the move's `duration`.
- **Pace (R211):** there's no timing table. Every phase comes from that move's own `hits[i].at` / `duration`, which `Common.m1` already multiplies by pace. So Stone (1.15) winds up 15% longer and still contacts on the server's `at`.
- **Weights:**
  - Ender: launcher and slam.
  - Heavy: chain 4, Grab, any ragdolling hit.
  - Light: everything else.
- A move with no contact inside its duration (or bad data such as NaN or 0) returns nil, and the old blend plays.

**`CombatFx`:**
- `applyPoses` now has three kinds of pose: the legacy blend (unchanged), curve poses, and flinches.
- **The curve poses add hips, Root yaw and Neck.** The neck turns against the waist and root, so the head stays forward. It does not track the target yet; a look-at would need the target, which MoveFx doesn't carry. They are JabRight/JabLeft (alternating per hit index, as today), Heavy, and Rush. Cast, Power and Guard keep the old blend.
- **Victim flinch:**
  - It plays on landed hits (kind 0) and guard breaks (3) when the **attacker** is an A/B hero. That keeps the comparison clean.
  - Light hits lean away from the attacker (two sides). Heavy and ender hits play a stagger back.
  - Snap/hold/recover: Light 40/50/180 ms, Heavy 50/80/280 ms.
  - It's skipped on blocked, parried, counter and immune hits, on ragdolling moves (the victim goes limp), and while the victim is mid-swing (their own attack wins).
- A replaced pose now **clears the joints it was driving** (`clearPose`), so a new pose on fewer joints never leaves one bent.
- **A/B flag (R211):** `Config.Feel.PoseCurves.Heroes = { Stone = true, Shield = true }` (Rubblefist + Shieldwright). The other 7 heroes keep today's poses exactly. Roster rollout comes only after Lead Dev's side-by-side.

## Tests (+10, `tests/PoseCurve.spec.luau`)
- The flag covers only Stone and Shield.
- Phase boundaries just before, on and just after each phase. It's 0 at both ends, and the overshoot lands on `at`.
- Hold by weight, plus the cap.
- Move weights.
- **Pace 1 / 1.15 / 0.94 / 0.95:** the contact and peak land on the move's own `at` for chain, launcher and slam, and the wind-up scales with pace.
- Multi-hit snaps on each `at`.
- It never produces NaN: no hits, 0, NaN, a contact past the duration, a zero-angle pose, or ages of -1, NaN or inf.
- Every real Stone and Shield move samples finite and inside [pull, 110%], and peaks on every contact.
- Flinch shape, sides and kinds.
- **A source audit:** both flag checks are present, hit-stop still holds poses, every curve joint is a real R15 joint, and the four attack poses carry Root, Neck and both hips.

## Proposals (Lead Dev's OK needed)
- All the angles and timings above: the 20° pull, 0.2 stud dip, 110%, 60/90/120 ms, 70% between hits, and the flinch timings.
- The neck look-at-target is deferred, because the client needs the target in MoveFx.

## Studio check (after the lead builds a place file)
1. Play as Stone and hit the Standing Dummy with a 4-hit chain. Each swing should visibly pull back first, snap slightly past the pose on contact, hold a beat, then ease back. The dummy leans away (hits 1–3) and staggers back (hit 4).
2. Swap to Shield and repeat (pace 1.0, a quicker wind-up than Stone).
3. Swap to Ember (not on the flag): the old poses play, with no flinch on the dummy.
4. Do a launcher and a slam as Stone: you should see a longer contact hold. On the slam the dummy ragdolls with no flinch.
5. Block with the dummy, or parry: no flinch.
6. Watch the hips and feet: no leg stays bent after a combo ends, and the feet sink at most about 0.2 studs at wind-up.
Fail = any joint left bent, a contact that visibly lands before or after the hit (the damage number), or curves on a hero without the flag.

Up: [[Combat Feel Plan 2026-10-23]]

## R-review response 2026-10-23
Response to [[Codex/Starshard Audio and Pose Review 2026-10-23]], commit `e3d7156` (about 1:25 AM local).
- **KO / ragdoll suppression (must-fix):** `limp(ragdolled, health)` gates the swing pose (cleared on entry), the flinch, and every frame of `applyPoses`. Tests: limp and `shouldFlinch` cases, source audit.
- **Flinch per landed hit (must-fix):** `shouldFlinch(kind, attackerOnCurves, goesLimp, victimLimp)` with the landed hit's own thud flag.
- **Tight multi-hit gaps (must-fix):** `GAP_HOLD_SHARE` 0.5 caps each contact's hold at half the gap and the snap at the time left; the snap starts from the actual value, so there is no jump. Test: continuity sweep at 0.1 ms steps (< 0.02 per step; the old code jumped 0.30); wide-gap timing unchanged.
- **Presentation clock** recorded in the PoseCurveLogic header.


## R232 fix round 2026-10-23 ~5:10 AM local (MST)
Source: [[Codex/Starshard R-review and Feel Gap Branch Review 2026-10-23]]. Stack: integration-r1 → hit-audio → pose-curves → hit-vfx → predicted-pose → guard-feedback → block-vfx-fix → move-audio (= morning-playtest-r1). Each fix has a test that fails with the fix's `src` stashed. No movement, balance, damage, stun or combo-timing value changed. Local only, not pushed, not merged, not published.
- **codex/pose-curves:** old **`e3d7156`** → new **`fd0d833`** (rebased onto hit-audio `b33bc3c`).
- **Fix:** `fd0d833`: flinch / limp classification uses the server-named contact (HitFx.Move + HitFx.Hit), not the attacker's last MoveFx arrival.
- **check.sh:** ALL GREEN, 350 unit / 153 scenarios.
- **Files:** `pose-curves-fix-fd0d833.diff`, `vs-master-fd0d833.stat.txt`.


## R240 fix round 2026-10-23 ~5:32 AM local (MST)
Source: [[Codex/Starshard R238 Fix Review 2026-10-23]]. Stack: integration-r1 d1a4358 → hit-audio 4b56233 → pose-curves b80186d → hit-vfx e8a1d03 → predicted-pose 885cc37 → guard-feedback 02fe41c → block-vfx-fix 15cbf64 → move-audio 5c825e1 (= morning-playtest-r1). Old hashes are kept as history; no branch file was renamed or deleted. No movement, balance, damage, stun, cooldown or combo-timing value changed. Local only: not pushed, not merged, not published.
- **codex/pose-curves:** old **`fd0d833`** → new **`b80186d`** (rebased onto hit-audio `4b56233`; no content change).
- **check.sh:** ALL GREEN, 352 unit / 153 scenarios.
- **Files:** `vs-master-b80186d.stat.txt`.


## R244 test-only round 2026-10-23 ~5:56 AM local (MST)
Source: [[Codex/Starshard R242 Fix Review 2026-10-23]] (MUST FIX S07 replaced-ref whoosh/trail, S11 fallback outline). Stack: integration-r1 d1a4358 (unchanged) → hit-audio bf5fe65 → pose-curves a94528b → hit-vfx 5237444 → predicted-pose d04c7b4 → guard-feedback e5b084b → block-vfx-fix 1bc1abd → move-audio dc581d8 (= morning-playtest-r1). Test-only: `src` is byte-identical to the v22 heads (`git diff 5c825e1 dc581d8 -- src` empty; every new head differs from its old head only in `tests/`). No v23 build; v22 and the checklist stay. Old hashes are kept as history; no branch file was renamed or deleted. Local only: not pushed, not merged, not published.
- **codex/pose-curves:** old **`b80186d`** → new **`a94528b`** (rebased onto hit-audio `bf5fe65`; no content change).
- **check.sh:** ALL GREEN, 354 unit / 153 scenarios.
- **Files:** `vs-master-a94528b.stat.txt`.
