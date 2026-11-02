---
tags: [roblox, code, starshard, branch, combat, block, hit-confirm]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/block-facing
base: 5c8a078 (master)
head: 6fcc4b3
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/block-facing` (NOT merged, flag OFF)
Made 12:47 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev (overnight slice 14). A block probe on master found this bug: **a held block, facing the attacker, fails to stop most projectiles and rushes.**

**The bug (master 5c8a078)**
- `CombatService.applyHit` decides "blocked or not" from `facingDot = flatLook(victim) · flat(source - victim)`, and blocks only if that is > `Config.Block.ArcDot` (0).
- For a projectile, `source` is the projectile's position at contact. A fast shot is detected after it has passed the victim's centre (e.g. at z -4.4 vs a victim at -4), so it reads as coming from **behind** (dot -1).
- For a rush, `source` is the attacker's anchor at the hit, after it has rushed through the victim (e.g. -21.7 vs -4), so it also reads as from behind.
- Probe result: 33 damaging skills land clean through a front block that's been held 0.5 s: 14 Rush and 16 Projectile skills, plus 3 Melee leap/blink behaviours (BlinkChain, DawnSlam, ThunderHop). Even a perfectly timed frontal parry on Ember Shot takes a clean hit. TSB-style blocking stops these from the front.

**The fix (`Shared/Logic/BlockFacing`, `Settings.Enabled = false`)**
- With it ON, only the point the block arc is checked against changes:
  - **Projectile:** where it was launched or last redirected from, which is `traveled` studs back along its current velocity (it retraces the straight segment it's on). With nothing travelled yet (it spawned on contact), it's the position, as on master. This also handles a burst pellet that spawns beside the victim (Prism Burst; a fixed step back along the velocity got that one wrong, which the generated test caught).
  - **Rush:** the server's trusted rush start (`rushFrom`, and `from` in the second sweep; both `Fighter.trustedPosition`).
- Unchanged: damage, knockback direction (still `source`), wall pins, counters, parry window, guard break, chip, unblockable moves, Behaviour `hit` calls and DASH_STRIKE (nil `blockFrom` gives master's behaviour), plus every exploit or sanity check. There's no new client input.
- A projectile or rush that genuinely comes from behind the victim stays unblocked.

**Hooks (`src/server/Services/CombatService.luau`, +10/-5)**
- `local BlockFacing = require(ReplicatedStorage.Shared.Logic.BlockFacing) -- roblox-dev/block-facing (flag OFF)`
- `applyHit(..., projectile: boolean, blockFrom: Vector3?)` (new optional 7th parameter). `facingDot = Fighter.flatLook(victim):Dot(if blockFrom then flat(blockFrom - victimAt) else toSource)`
- scheduleHit victims loop: `local source = anchor(fighter)` then `applyHit(fighter, victim, hit, move, source, false, BlockFacing.rush(source, rushFrom))`
- second rush sweep: the same with `BlockFacing.rush(source, from)`
- projectile onHit: `local blockFrom = BlockFacing.projectile(projectile.position, projectile.velocity, projectile.traveled)` passed as the 7th argument.

**Tests**
- `tests/BlockFacing.spec.luau`: ships OFF; OFF keeps master's sources; ON retraces to the launch point (straight, diagonal and falling shots); nothing travelled or zero speed keeps the position; ON uses the rush start, and nil keeps the anchor; module frozen.
- `tests/runtime/blockfacing.scenario.luau` (real server, Motion replays lunges):
  - OFF (master) pins the bug: Ember Shot and Blaze Dash land clean through a held front block, and so does a frontal parry on Ember Shot.
  - ON, generated from HeroRegistry: every damaging Projectile/Rush skill (normal and Surge; 31 today) vs a Stone dummy 4 studs ahead holding block. No clean hit unless a guard break came first, and the HitFx damage sum equals HP lost.
  - ON controls: from behind still lands clean (projectile and rush). A non-blocker is unchanged. Shield Charge (guardBreak) now **guard-breaks** instead of hitting clean. A timed frontal block parries Ember Shot. An M1 into a block is still blocked. An unblockable grab (Big Hug) still lands.
- `./check.sh` ALL GREEN: units 718, scenarios 290.
- Mutations (all caught; temporary edits, reverted):
  - projectile ignores the flag: 19 fail;
  - rush ignores the flag: 18 fail;
  - always ON: 2 fail (OFF pins);
  - projectile hook dropped: 18 fail;
  - fixed 4-stud step-back instead of the launch point: 1 fail (Prism Burst Surge);
  - applyHit ignores `blockFrom`: 36 fail.

**4-angle review, 2 fix passes**
- Correctness: the first rule (a fixed step back along the velocity) failed Prism Burst (Surge), whose 8-way burst spawns inside contact range. Fix pass 1 switched to the launch point via `traveled` (no Projectiles.luau edit).
- Server authority / exploits: both rush points are `Fighter.trustedPosition`, and the projectile values are server state. No check was removed.
- Edge cases: returning and bounce projectiles don't reset `traveled` on the turn, so the retrace runs past the turn point but stays on the incoming side, which is the right side. A redirect resets it, as intended.
- Tests: fix pass 1 added the parry pair (ON and OFF). Fix pass 2 added the unblockable grab control (no Projectile/Rush skill is unblockable today, so the generated unblockable branch only guards future skills).

**Owner calls (Lead Dev/CRD)**
1. **Melee leap/blink moves** (BlinkChain, DawnSlam, ThunderHop) still land through a front block, because the attacker ends up behind or on top of the victim. That's left as is: a blink behind a blocker may be intended. Say if they should be blockable from their start point too.
2. **Guard-break rushes vs a front block:** with the flag ON they now give GuardBroken (no damage, guard-break stun) instead of a clean damaging hit. That's what `guardBreak` means, but it's a visible change.

**Where it is**
- Base master **5c8a078**. Head **`eb2fa7f`** (2 commits). Worktree `/workspace/roblox/starshard-blockfacing`. Local only.
- Scratch `scratch/rd-on-v44` **d88e307** (v44 + slices 1-14): ALL GREEN 885/462. On merge only the require lines conflicted (BlockedEndlag vs BlockFacing; keep both).
- Also: `roblox-dev/rush-confirm` **9cc4df8** loosened its source pin to the `applyHit(fighter, victim, hit, move,` prefix so it doesn't break when block-facing adds an argument.

**Update 12:56 AM local (MST), head `6fcc4b3` (+1 commit, reshaped hooks, same behaviour)**
- The hooks above describe eb2fa7f. Since 6fcc4b3 the call sites pass the raw origin, and the flag is consulted inside applyHit, so knock-facing (slice 15) can reuse the same origin.
  - `applyHit(..., projectile: boolean, from: Vector3?)`: where the hit came from (projectile launch / rush start; nil for melee).
  - `local toSource = flat(BlockFacing.point(source, from) - victimAt) -- roblox-dev/block-facing (OFF: source)`: facingDot stays master's `Dot(toSource)`.
  - scheduleHit: `applyHit(fighter, victim, hit, move, anchor(fighter), false, rushFrom)`. The second rush passes `from`.
  - Projectile onHit: `local from = BlockFacing.launchPoint(projectile.position, projectile.velocity, projectile.traveled)`. This is pure and unflagged, with the same retrace rule as before.
- API: `BlockFacing.launchPoint(position, velocity, traveled)` and `BlockFacing.point(source, from?)` replace `projectile()` / `rush()`.
- Results: check.sh ALL GREEN 718/290. Mutations caught:

  | Mutation | Failures |
  |---|---|
  | point ignores the flag | 3 |
  | always ON | 3 |
  | launchPoint returns the position | 19 |
  | hook dropped | 37 |
  | `rushFrom` not passed | 16 |
