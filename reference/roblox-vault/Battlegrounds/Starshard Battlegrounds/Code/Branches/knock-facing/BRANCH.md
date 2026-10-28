---
tags: [roblox, code, starshard, branch, combat, knockback, hit-confirm]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/knock-facing
base: roblox-dev/block-facing 6fcc4b3 (stacked; block-facing is on master 5c8a078)
head: 657d4e8
status: ready for CRD review (not merged, flag OFF; merge block-facing first)
---
# Branch snapshot: `roblox-dev/knock-facing` (NOT merged, flag OFF)
Made 12:58 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev (overnight slice 15). A knockback probe on master found this bug: **projectiles and rushes knock the victim back toward the attacker.**

**The bug (master 5c8a078)**
- `CombatService.applyHit` pushes the victim along `away = flat(victimAt - source)`.
- `source` is the same point block-facing fixed for blocking: the projectile after it has passed the victim's centre, or the attacker after rushing through. So `away` points back at the attacker.
- Probe (temporary print, reverted): 27 damaging skills with knockback > 0 push toward the attacker.
  - Every knockback projectile: Rune Glyph Beam and Rune Bolt, Steel Focus Beam and Palm Pulse, Tenfold Gale Lance and Sky Lance.
  - 13 rushes: Wild Lunge, Blaze Dash, Comet Dive, Surf Plate, Surge Surf, Shield Charge, Booster Ram, Rock Roll, Slingshot, Swing Kick, Chain Dash, Surge Chain and Gust Dash.
  - 8 melee leaps: Fang Dive, Final Edict, Dawn Slam, Daybreak Drop, Skyfall Strike, Sky Splitter, Thunder Hop and Skyline Drop.

**The fix (`Shared/Logic/KnockFacing`, `Settings.Enabled = false`)**
- ON: knockback pushes away from where the hit came from, which is the same `from` that block-facing passes to applyHit: the projectile's launch or redirect point, or the trusted rush start.
- With no origin (melee, Behaviour hits, DASH_STRIKE) it's master's `source`.
- Unchanged:
  - Pulls: the three pull moves are melee. The pull distance is still measured to the real attacker.
  - Wall pins, which only apply to M1 finishers (melee).
  - Lift, damage, stun, ragdoll, armour and slam-block rules, and every exploit check.
- No client input: `from` is server state.

**Hooks (`src/server/Services/CombatService.luau`, +2/-1 on top of block-facing)**
- `local KnockFacing = require(ReplicatedStorage.Shared.Logic.KnockFacing) -- roblox-dev/knock-facing (flag OFF)`
- `local away = flat(victimAt - KnockFacing.point(source, from)) -- roblox-dev/knock-facing (OFF: source)`

**Tests**
- `tests/KnockFacing.spec.luau`:
  - ships OFF;
  - OFF keeps the source even when an origin is given;
  - ON uses the origin, and nil keeps the source;
  - a worked example (ON pushes away from the shooter, OFF pushes toward);
  - frozen.
- `tests/runtime/knockfacing.scenario.luau`, on the real server:
  - Setup:
    - The attacker faces +X, with a Standing Stone dummy 4 studs ahead.
    - The dummy's `AssemblyLinearVelocity` (the knockback applyHit sets) is sampled every frame for 3 s.
    - The axis is +X on purpose, because `flat()`'s zero-length fallback is world -Z and could hide a degenerate push.
  - Coverage guard: at least 20 skills.
  - OFF pins: Rune Bolt and Shield Charge push toward the attacker on master.
  - ON, generated from HeroRegistry: every damaging, non-pull Projectile/Rush skill with knockback > 0 (normal and Surge, **24** today) lands, pushes away at least once and never pushes toward the attacker.
  - ON controls: Swing Tether Yank still pulls toward the attacker; a Stone M1 never pushes toward it.
- `./check.sh` ALL GREEN: units 722, scenarios 319.
- Mutations (all caught, all reverted):

  | Mutation | Failures |
  |---|---|
  | point ignores the flag | 4 |
  | flag never ON | 22 |
  | hook dropped | 21 |
  | `rushFrom` not passed | 13 |
  | pull distance broken | 1 |

**4-angle review, 2 fix passes**
- **Correctness:** pulls are all melee, and wall pins only apply to M1 finishers, so neither sees `from`.
  - A point-blank launch (origin on the victim) falls back the same way master does (`flat()` is zero-safe).
  - Redirected, bounced and returning shots retrace along their current leg (see block-facing), so the push follows the incoming direction.
- **Authority/exploits:** `from` is `Fighter.trustedPosition` or projectile server state. Nothing was removed.
- **Feel/accessibility:** server-only direction change. No VFX or camera, so Low graphics and Reduced Motion are untouched.
- **Tests:**
  - Fix pass 1: the scenario first used -Z, which equals the fallback direction. It moved to +X.
  - Fix pass 2: added the pull and M1 controls, plus the pull-distance mutation.

**Owner calls (Lead Dev/CRD)**
1. The **8 melee leaps** above still push toward the attacker's side, because the attacker lands past or on top of the victim. They have no `from` (same as block-facing's blink/leap call). Say if leaps should knock away from their take-off point too.
2. Knock-facing depends on block-facing's `from` parameter. If you want knock-facing without block-facing, the two call-site lines and the parameter come along, but BlockFacing's flag can stay OFF.

**Where it is**
- Head **`657d4e8`**, one commit on block-facing 6fcc4b3. Worktree `/workspace/roblox/starshard-knockfacing`. Local only.
- Scratch `scratch/rd-on-v44` **5c27a38** (v44 + slices 1-15): ALL GREEN 889/491. Clean auto-merge.
- Patch `/workspace/roblox/handoff-patches/2026-10-25-roblox-dev-slices1-15-on-crd-v44.patch`: 53 files, +4421/-23. It applies on crd/v44-feel-v40 8ee0e70.
