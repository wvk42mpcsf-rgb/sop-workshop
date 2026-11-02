---
tags: [roblox, code, starshard, branch, combat, hitbox]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/rush-confirm
base: 5c8a078 (master)
head: 9cc4df8
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/rush-confirm` (NOT merged, flag OFF)
Made 11:50 PM local (MST, UTC-7) on 2026-10-24 by Roblox Dev (overnight slice 10). Hit-confirm consistency for skills: a multi-hit rush keeps hitting the target its first hit caught, and stops hitting people near the path it already left. Server-authoritative; it only ever removes hits.

**Where it is**
- Base: master **5c8a078**. Head: **`9cc4df8`** (2 commits; 12:45 AM Sun: the source-pin test now matches the `applyHit(fighter, victim, hit, move,` prefix so block-facing can add an argument. Test-only, ALL GREEN 719). Worktree `/workspace/roblox/starshard-rushconfirm` (box). Local only; not pushed, not merged.
- New: `src/shared/Logic/RushConfirm.luau` (Settings, isFirst, ahead, keep), `src/server/Combat/RushHits.luau` (server adapter), `tests/RushConfirm.spec.luau` (7 cases), `tests/runtime/rushconfirm.scenario.luau` (8 scenarios).
- Hooks in `src/server/Services/CombatService.luau` only:
  - line 36: `local RushHits = require(script.Parent.Parent.Combat.RushHits) -- roblox-dev/rush-confirm (flag OFF)`
  - lines 533–535 (scheduleHit, right after the rush `Hitboxes.sweep` line): `victims = RushHits.filter(fighter, move, hit, token, victims, rushFrom, t, function() return if box then Hitboxes.box(fighter, box, originFor(fighter, fighter.aim), t) else {} end)`

**What was wrong (measured on master in the harness)**
- Every hit of a rush move re-sweeps the whole path from the rush start. The sweep is a round tube of radius box/2 + TargetRadius 2.6, which is 7.1 studs on Tenfold.CycloneBarrage (box x5/z9).
- CycloneBarrage, victim 6 studs ahead, bystander at (3, 0, +3), which is 3 studs **behind** the start: the bystander took **all 3 hits**. Ember.MeteorLoop did the same with both hits.
- A late-comer who stepped onto the old path (3 studs ahead of the start) after hit 1 took hits 2 and 3, while the attacker was 12+ studs further on.
- Not a bug: the victim the attacker passes through keeps taking the barrage. That is kept, because it carries the skill's damage (Cyclone 4+4+5).

**With `RushConfirm.Settings.Enabled = true`**
1. The sweep's end cap no longer reaches behind the start. A swept target must be no more than its body radius (2.6) + `Behind` (0, OUR ESTIMATE) behind the start along the aim. This applies to all 25 rush moves, including single-hit ones; beside-the-start still counts.
2. The first hit of a cast (earliest `at`, ties included) confirms its victims, keyed by the move token.
3. Later hits land only on swept targets that were confirmed, or that the move's own box finds at the attacker's current spot. Those boxed targets become confirmed for the rest of the cast.
4. The result is always a subset of `Hitboxes.sweep`, so R076 (trusted start), the rush + tolerance cap, walls, line of sight, rewind and R085 (vertical) all still apply. It uses the same rewound positions as the sweep.
- Flag OFF: returns the swept list untouched before doing anything, and never calls the box closure.

**Multi-hit rush skills today:** Tenfold.CycloneBarrage (Surge, hits 0.15/0.30/0.50) and Ember.MeteorLoop (Surge, 0.20/0.42). A spec case fails if one is added, so the scenarios get extended.

**Verification**
- `./check.sh` ALL GREEN **719/239**.
- Flag ON (flipped in source): 718/1 (only "off by default") and 239/0 scenarios. Nothing else in the suite changes.
- Red checks (all bite):
  - removing the hook fails 4 scenarios and the source pin;
  - no behind trim fails 3;
  - no confirm fails the late-comer case;
  - no box fails the boxed late-comer.
- Review (4 angles):
  - correctness: tokens, ties, unsorted hits;
  - exploits: subset of the sweep, server aim, trusted start;
  - performance: box only on later hits while ON; weak tables;
  - integration: merge-tree clean vs master, crd/v44-feel-v40, codex/v43-assets, scratch/rd-on-v44 and all 8 roblox-dev slices, including m1-arc's line in the same function.
- Fix passes:
  - 1: confirmed sets are weak-keyed so a leaver isn't kept alive.
  - 2: the spec is flag-proof, plus a strict type fix.
- The traversal-behavior sweep (CombatService ~708) is untouched.

**Studio QA card (for Claude/CRD)**
- Flip `Settings.Enabled` in `ReplicatedStorage.Shared.Logic.RushConfirm` before Play.
- Tenfold in Surge, CycloneBarrage at a dummy 6 studs ahead, with a second dummy just behind and to the side of you: the victim takes 3 hits and the one behind takes none.
- Repeat with Ember's MeteorLoop.
- Then GustDash with a dummy right behind you: no hit.
- Server-only change, so Low graphics and Reduced Motion are unaffected; one pass on each is enough.
