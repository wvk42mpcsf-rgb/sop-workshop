---
tags: [roblox, code, starshard, branch, combat, v49, playtest]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/v49-followups
base: 99b13f9 (master)
head: b0c63e9
status: ready for CRD review (not merged, flags OFF)
---
# Branch snapshot: `roblox-dev/v49-followups` (NOT merged, flags OFF)
Made around 12:45 PM local (MST, UTC-7) on 2026-10-25 by Roblox Dev, from Claude's drop `Code/drops/2026-10-25-v49-followups/` (§1 dummy pulls, §2 Starfall point-blank, §3 Tether on players).

**Where it is**
- Base: master **99b13f9**. Head: **`b0c63e9`** (4 commits: 2 WIP checkpoints + 2 review/test fixes; squash on merge if wanted). Worktree `/workspace/roblox/starshard-v49fu` (box). Local only, not pushed.
- Flags, both OFF, independent:
  - `src/shared/Logic/NpcHold.luau`: `Settings = { Enabled = false, MinHold = 0.15, MaxHold = 0.3, MaxPushHold = 1 }`.
  - `src/shared/Logic/StarfallReach.luau`: `Settings = { Enabled = false }`.
- Changed: `src/server/Services/CombatService.luau` (`clearHold` / `holdVelocity` helpers; NPC branch of `push` and `knock`; `placeFighter` clears a hold) and `src/shared/Data/Heroes/Rift.luau` (one `StarfallReach.apply(hero)` call before the freeze).
- Tests (my own): `tests/NpcHold.spec.luau` (4), `tests/StarfallReach.spec.luau` (4), `tests/runtime/npchold.scenario.luau` (7: pull OFF/ON, players never held, ragdoll/placeFighter clear, dash push replaces a running hold, Starfall OFF/ON through a real Surge + UseMove).
- No client code, no remotes, no `src/client/UI/` edits, no new asset ids.

**What it does (flags ON)**
- §1 NpcHold: after a knock or push sets an NPC's one-frame velocity, the server holds the **horizontal** part with a LinearVelocity (Plane mode, X/Z, MaxForce 1e6, World) for:
  - knock: stun clamped to 0.15-0.3 s (a 45-stud pull is aimed to arrive in 0.3 s); none for a ragdoll knock (it flies free).
  - push (dash, rush, step-in drift): its own duration, capped at 1 s.
  - One hold per root; any newer NPC knock (stop, stun, ragdoll, KO), a newer push, or `placeFighter` replaces/ends it. Players are never held: they keep Net.Lunge / Net.Knockback exactly as master.
- §2 StarfallReach: at Rift load, a Melee Starfall whose box is exactly v49's `{ x = 7, y = 12, z = 7, forward = 14 }` becomes `{ x = 7, y = 12, z = 16, forward = 10 }` (2-18 studs ahead; damage and far reach unchanged). Anything else (master's projectile Starfall, a retuned box) is left alone, so it is a **no-op on master** and needs v49 28ec16b.

**Deviations from the drop (for Lead Dev/Owner)**
- Behind two OFF flags (the drop changed behaviour outright).
- Hold is **Plane** (horizontal only), not the drop's Vector mode: Vector would float a lifted dummy for 0.3 s; Plane lets gravity keep the arc.
- Hold cleared on any newer knock/push/teleport, and push holds capped at 1 s; NaN/inf velocities, stuns, durations and ragdolls rejected (no hold).
- Starfall is a load-time data rule matching only v49's exact box, instead of editing v49's data (keeps this branch off v49 so either can merge first).
- **§3 (Tether on real players) not run: needs Studio (R500 lock).** Compat concern: the client drives a player's non-ragdoll Knockback for only 0.12 s (`Motion.luau` `drive(root, data.Velocity, 0.12, ...)`), while the server's pull speed assumes 0.3 s of travel (`min(pull, (distance - 3) / 0.3)`). So a player pulled from 14 studs may travel only about 36.7 × 0.12 ≈ 4.4 studs (ending about 9-10 studs out, not 3) and hits 2-3 may miss. Not changed here (player movement is client-owned and outside the drop); Lead Dev/CRD to check in Studio.
- Security: server-only, no remote or trust change; velocities come from server move data; `Fighter.allowSpeed` already grants the same speed.

**Checks**
- `./check.sh` ALL GREEN: **820 tests / 259 scenarios**.
- Integration (throwaway merge with v49 28ec16b, not kept): ALL GREEN 822/259. Starfall via real Surge + UseMove at 4/8/12 studs: OFF 0/10/10 damage (the bug), ON 10/10/10. Both flags ON on that merge: only the two "ships OFF" specs fail, all v49 scenarios pass.
- Mutations: 24 of 24 killed (flags ignored ×2, ragdoll allowed, NaN ragdoll/stun/duration/velocity accepted, zero speed held, clamp removed, MaxHold 0.5, push cap removed, any box/kind, wrong TO box ×2, surge list skipped, Vector mode, no push hold, no knock hold, no clear on knock/place, no replace, no delayed release, players held).
- Flag sweep (`rd-flag-sweep.sh d202bac`): NpcHold ON, StarfallReach ON and ALL ON → only their "ships OFF" specs fail. Both added to `tools/rd-flag-sweep.sh`.
- merge-tree clean against `codex/v50-own-avatar` d41df76, `codex/v49-surge-reworks-2` 28ec16b, `roblox-dev/fists-guard`, `free-aim`, `move-variants`, `city-breakables`, `power-cards`, `dash-curve`.
- 4-angle review + 2 fix passes: no code defects found. Pass 1 (tests): the Starfall scenario forced `surgeActive` and so actually fired OrbitSnare; it now does a real `ActivateSurge` and asserts only Starfall hits land. Pass 2 (tests): mutants showed no NPC push was exercised; added the dash scenario. Perf/phone: one Attachment + LinearVelocity per NPC knock, gone in 0.3 s (≤ 1 s for pushes); no client, Low graphics or Reduced Motion effect.

**Still open (needs Studio; R500 lock)**: Standing Dummy pull from 14 studs lands about 3 studs out with hits 2-3 connecting; lifted dummy still arcs; a held dummy against a wall does not jitter or clip; Tether on a real player (see the 0.12 s concern). Merge or flag flip needs Lead Dev's or Owner's typed yes.
