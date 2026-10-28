---
tags: [roblox, code, starshard, branch, combat, hit-confirm]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/rise-confirm
base: 5c8a078 (master)
head: 0d8a203
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/rise-confirm` (NOT merged, flag OFF)
Made 12:27 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev (overnight slice 12, the "hit-confirm consistency on skills (server-authoritative)" candidate).

**Audit first (master 5c8a078, real server in the Lune harness, nothing changed)**
- I fired every damaging skill (92 skills, all heroes) at a Stone dummy 2.5/4/6/8 studs ahead, one case per skill.
- The HitFx damage sum equals the HP lost on every skill. The "more HitFx than HP drops" rows on projectiles are several hits landing in one frame, not a bug.
- Multi-hit melee skills (SunriseBarrage, MeteorLoop, OrbitDance, CycloneBarrage, ThunderVolley, SpinRake, FrenzyRake) are all-or-nothing at each distance. None drops later hits on a target that took the first.
- Client prediction (CombatFx) already respects SurgeShared. Exploit checks are untouched.
- By-design misses: Storm.Skybolt at 4 studs (box forward 12) and SpinRake at 8 (range).
- **One real bug:** `Tenfold.RisingCyclone` never hits a grounded target.
  - Its onStart lunges Jadewind 30 studs/s up for 0.25 s, so at the 0.3 s hit the root is about 8.7 studs up.
  - The box (y 8, centred on the root) is then above a standing target: 0 hits at 1.5/2.5/4/5.5/7 studs.
  - It only hits targets 2–8 studs off the ground.
  - Existing tests (getup, downslam, CombatRules) call `applyHit` directly, so they never saw the whiff.

**Where it is**
- Base: master **5c8a078**. Head: **`0d8a203`** (1 commit). Worktree `/workspace/roblox/starshard-hitaudit` (box). Local only; not pushed or merged.
- New:
  - `src/shared/Logic/RiseConfirm.luau`: Settings, PLANS, active, start, rise. Pure numbers.
  - `tests/RiseConfirm.spec.luau`: 6 unit cases.
  - `tests/runtime/riseconfirm.scenario.luau`: 12 scenarios on the real server, with client lunges replayed by Motion.
- Hook: `src/server/Heroes/Tenfold.luau` only.
  - RisingCyclone onStart now reads its lunge from `RiseConfirm.start`. With the flag OFF this is master's exact numbers: aim×10 + up 30 for 0.25 s.
  - New `onHit`, plus `forget` and `debugState` for the per-fighter "last use that rose" token.
  - No client, UI, data or Net changes.

**With `RiseConfirm.Settings.Enabled = true` (server)**
- The start keeps only the forward step-in (10 studs/s for 0.25 s), so Jadewind is still low at the 0.3 s hit.
- The updraft (up 30 for 0.25 s, with forward 8 to stay with the knocked-back target; **the 8 is my estimate**) is sent from the server's `onHit`.
  - It runs only on a clean `Hit` result: no rise on a whiff, block, parry, counter or KO.
  - It runs once per use, however many targets the move hits.
- Result: hits grounded targets at 2.5/4/5.5 studs (11 damage, knockdown, then rise). Still hits targets up to 6 studs up. **Trade-off:** it no longer reaches a target 8 studs up, which master did.
- A whiff leaves Jadewind grounded for the rest of the 0.65 s move, so it can be punished.
- The movement guard grant goes through the same `push` path as before, so no exploit check is removed. The client can't trigger the rise.

**Checks**
- `./check.sh` ALL GREEN, **718 / 243**.
- Mutations, all caught: no token guard, start ignores the flag, rise ignores the flag, forget does nothing.
- `git merge-tree` is clean against all 10 other slice branches, `scratch/rd-on-v44` and codex/v45-hero-looks-v3.
- Review, 4 angles:
  - Correctness: an interrupt before 0.3 cancels the scheduled hit, so there's no rise.
  - Server authority: onHit runs only after a server-side Hit.
  - Feel: the anti-air trade-off above. On a whiff the upward-swing pose plays while grounded; that needs a Studio look.
  - Flag-OFF safety: the same numbers, pinned by a unit test and an OFF scenario that hits a raised target with exactly one updraft.
- 2 fix passes:
  1. Added the 6-stud anti-air case.
  2. Added the OFF raised-target case after mutation M3 got past the scenarios.

**Needs a human / Studio:** a felt check (QA card 11). Owners decide whether the trade-off (ground hits vs. reaching 8 studs up) is wanted.
