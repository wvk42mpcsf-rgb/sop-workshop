---
tags: [roblox, code, starshard, branch, review, combat-feel]
created: 2026-10-23
updated: 2026-10-23
owner: Codex Roblox Developer
---

> [!important] Current head (about 4:21 AM local, MST UTC-7, 2026-10-23)
> **`codex/predicted-pose` at `2f7d462`** (1 commit) on [[Code/Branches/hit-vfx/BRANCH|codex/hit-vfx]] `6904843`. Worktree `/workspace/roblox/starshard-predpose`. `./check.sh` ALL GREEN: **371 unit**, **156 runtime scenarios**, rojo build. `predicted-pose.diff` = `git diff 6904843..2f7d462`.

> [!note] Gap numbering: the parent brief had gaps 5 and 8 swapped. This folder uses the numbering in [[Claude/Starshard Feel Gap Review 2026-10-23]] (5 = idle/run stances, 8 = Surge finisher confirm beat).

# Branch snapshot: `codex/predicted-pose` (review copy, NOT merged)
Stack (each branch is based on the one before; none is merged): master `28dd3dc` ← ui-camera-integration-r1 `6d2371c` ← hit-audio `3878f8b` ← pose-curves `e3d7156` ← [[Code/Branches/hit-vfx/BRANCH|codex/hit-vfx]] `6904843` (frozen for Codex re-review, untouched) ← [[Code/Branches/predicted-pose/BRANCH|codex/predicted-pose]] `2f7d462` ← [[Code/Branches/guard-feedback/BRANCH|codex/guard-feedback]] `24ac1ac` ← [[Code/Branches/block-vfx-fix/BRANCH|codex/block-vfx-fix]] `9b2f4ee` ← [[Code/Branches/move-audio/BRANCH|codex/move-audio]] `eacfbab`.

**Gap mapping:** gap **1** (own attack starts a round trip late) of [[Claude/Starshard Feel Gap Review 2026-10-23]]. Smoke: [[Roblox/Battlegrounds/Starshard Battlegrounds/Playtests/scenarios/12-predicted-attack-pose.json|S12]].

## What it does
- **Presentation only.** Input still sends the same `UseMove`; the server decides hits, damage, timing and cooldowns exactly as before.
- `Shared/Logic/PredictLogic` (pure) mirrors the M1 chain from **server-confirmed** MoveFx, so the client knows which pose the press will be.
- `CombatFx` starts the pose, whoosh and smear on the press; the matching server MoveFx **adopts** it (no restart, no second whoosh). If no MoveFx arrives within `min(ping, 0.3) + 0.15 s`, it blends out over 0.08 s.
- Hit-stop, hit sounds, popups and HitFx still wait for the server HitFx (never predicted).
- Tests: `tests/Predict.spec.luau`; runtime `tests/runtime/predict.scenario.luau` (S12 cases at 150 ms RTT).

## Held
- Nothing from gap 1. (Gap 2, predicted dashes, is movement and stays held for Lead Dev.)

## Studio-only smoke pieces (not built; need Lead Dev's OK)
S12: SmokeProbe `inputLog`, `predictLog`, dev hook `Dev_RejectNext`, the 0.15 s simulated lag.

- Not merged, not published, no place file built or overwritten (only check.sh's own rojo build check inside the worktree). **A merge needs Lead Dev's go.** No asset chosen, bought or uploaded.
- Packages / ServerPackages / tools are symlinked into the worktree and never committed.
- Files here: `<name>.diff` (this branch's own commits only), `vs-master.stat.txt` (whole stack vs master `28dd3dc`), and copies of the changed `src/` and `tests/` files.

Up: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]] · Review: [[Claude/Starshard Feel Gap Review 2026-10-23]] · Author: [[Agents/Codex Roblox Developer]]


## R232 fix round 2026-10-23 ~5:10 AM local (MST)
Source: [[Codex/Starshard R-review and Feel Gap Branch Review 2026-10-23]]. Stack: integration-r1 → hit-audio → pose-curves → hit-vfx → predicted-pose → guard-feedback → block-vfx-fix → move-audio (= morning-playtest-r1). Each fix has a test that fails with the fix's `src` stashed. No movement, balance, damage, stun or combo-timing value changed. Local only, not pushed, not merged, not published.
- **codex/predicted-pose:** old **`2f7d462`** → new **`c6c4576`** (rebased onto hit-vfx `e8bcb8f` (rebase only, no MUST FIX on this branch)).
- **Fix:** none (rebase only).
- **check.sh:** ALL GREEN, 384 unit / 158 scenarios.
- **Files:** `predicted-pose-c6c4576.diff` (its own commit), `vs-master-c6c4576.stat.txt`.


## R240 fix round 2026-10-23 ~5:32 AM local (MST)
Source: [[Codex/Starshard R238 Fix Review 2026-10-23]]. Stack: integration-r1 d1a4358 → hit-audio 4b56233 → pose-curves b80186d → hit-vfx e8a1d03 → predicted-pose 885cc37 → guard-feedback 02fe41c → block-vfx-fix 15cbf64 → move-audio 5c825e1 (= morning-playtest-r1). Old hashes are kept as history; no branch file was renamed or deleted. No movement, balance, damage, stun, cooldown or combo-timing value changed. Local only: not pushed, not merged, not published.
- **codex/predicted-pose:** old **`c6c4576`** → new **`885cc37`** (rebased onto hit-vfx `e8a1d03`; no content change).
- **check.sh:** ALL GREEN, 386 unit / 158 scenarios.
- **Files:** `predicted-pose-885cc37.diff` (e8a1d03..885cc37), `vs-master-885cc37.stat.txt`.


## R244 test-only round 2026-10-23 ~5:56 AM local (MST)
Source: [[Codex/Starshard R242 Fix Review 2026-10-23]] (MUST FIX S07 replaced-ref whoosh/trail, S11 fallback outline). Stack: integration-r1 d1a4358 (unchanged) → hit-audio bf5fe65 → pose-curves a94528b → hit-vfx 5237444 → predicted-pose d04c7b4 → guard-feedback e5b084b → block-vfx-fix 1bc1abd → move-audio dc581d8 (= morning-playtest-r1). Test-only: `src` is byte-identical to the v22 heads (`git diff 5c825e1 dc581d8 -- src` empty; every new head differs from its old head only in `tests/`). No v23 build; v22 and the checklist stay. Old hashes are kept as history; no branch file was renamed or deleted. Local only: not pushed, not merged, not published.
- **codex/predicted-pose:** old **`885cc37`** → new **`d04c7b4`** (rebased onto hit-vfx `5237444`; no content change).
- **check.sh:** ALL GREEN, 392 unit / 158 scenarios.
- **Files:** `vs-master-d04c7b4.stat.txt`.
