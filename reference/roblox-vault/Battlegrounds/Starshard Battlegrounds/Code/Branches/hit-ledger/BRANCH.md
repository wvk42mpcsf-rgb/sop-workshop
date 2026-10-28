---
tags: [roblox, code, starshard, branch, combat, hit-confirm, tests]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/hit-ledger
base: 5c8a078 (master)
head: da715da
status: ready for CRD review (not merged, test-only, no flag)
---
# Branch snapshot: `roblox-dev/hit-ledger` (NOT merged, test-only)
Made 12:31 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev (overnight slice 13). It turns the slice 12 hit-confirm audit into a permanent guard, so a later feel change can't quietly break a skill's hits.

**What it is**
- One new file, `tests/runtime/hitledger.scenario.luau`. No `src/` changes, so there's no flag and no hook.
- At load time it reads every damaging skill (a hit or projectile with damage > 0) from `HeroRegistry`, normal and Surge, sorted by hero id. That gives one case per skill (92 today), plus a coverage case. A new hero or skill is covered automatically.
- Each case runs the real server path: `UseMove`, then CombatService, then hitboxes or projectiles, then `applyHit`. Client lunges are replayed by `Motion`, and Surge is activated for Surge skills. The target is a Standing Stone dummy 4 studs ahead. Each case asserts:
  1. **Ledger:** the clean-hit (`Kind == 0`) HitFx damage sum equals the HP the target lost. This catches a phantom hit (FX but no damage) and a silent hit (damage but no FX).
  2. **All-or-nothing:** on a multi-hit Melee or Rush skill, if any hit lands, every listed hit lands. No dropped tails.
  3. **Lands:** at least one clean hit and HP lost, unless the skill is on `MAY_WHIFF` with a written reason:
     - `Storm.Skybolt`: by design (the strike box starts 12 studs ahead).
     - `Tenfold.RisingCyclone`: a master bug, fixed behind `RiseConfirm` on `roblox-dev/rise-confirm`. These are "may whiff" entries, so the ledger stays green with that flag ON or OFF. Remove the entry when RiseConfirm ships ON.
- The coverage case asserts that at least 90 damaging skills were found, and that every `MAY_WHIFF` id is still a real damaging skill with a reason, so stale entries fail.

**Where it is**
- Base: master **5c8a078**. Head: **`da715da`** (1 commit). Worktree `/workspace/roblox/starshard-hitledger` (box). Local only; not pushed or merged.
- Merge check: it only adds a test file, so it's conflict-free with every branch.

**Checks (box)**
- `./check.sh` ALL GREEN on the branch: 712 unit, 324 scenarios (+93). The ledger adds about 3 s.
- Also green on `scratch/rd-on-v44` (v44 + slices 1-13): 879 / 403.
- Mutation checks (temporary edits to CombatService, reverted):
  - M1, HitFx Damage +1: 90 of 93 fail.
  - M2, the 3rd hit of each multi-hit is never scheduled: 5 fail (4 Melee and 1 Rush). Before review only Melee was checked, and 4 failed.
  - M3, Cyclone removed from MAY_WHIFF: 1 fails.

**4-angle review, 2 fix passes**
- Correctness: only `Kind == 0` hits count toward the sum (a Standing dummy can't block, parry or counter), and the 3 s window covers the longest damaging skill (about 1.5 s).
- Robustness: case order is deterministic (sorted ids). It's a fresh world per case and one move per case, never a loop of moves in one case.
- Maintainability: generated from data, and the allowlist needs a reason.
- Exploit checks: none touched, because the branch is test-only.
- Fix pass 1: all-or-nothing extended from Melee to Rush multi-hits (master passes, and M2 now catches a Rush tail drop).
- Fix pass 2: nil-safe `hero.skills` / `hero.surge` (a hero without Surge won't crash the loader). Then re-ran stylua and check.sh.

**For CRD**
- Merge any time, flag-free. If v44 or another change makes a skill whiff at 4 studs, the ledger names it. Fix the skill, or add it to `MAY_WHIFF` with a reason.
