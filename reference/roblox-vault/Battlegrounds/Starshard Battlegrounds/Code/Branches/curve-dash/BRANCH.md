---
tags: [roblox, code, starshard, branch, movement, security, playtest]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/curve-dash
base: 99b13f9 (master)
head: f6a38a7
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/curve-dash` (NOT merged, flag OFF)
Made around 1:03 PM local (MST, UTC-7) on 2026-10-25 by Roblox Dev, from the drop `Code/drops/2026-10-25-curve-dash/` (TSB-style loop dash: side and back dashes steer with the camera).

**Where it is**
- Base: master **99b13f9**. Head: **`f6a38a7`** (4 commits: WIP code, tests, 2 test fixes; squash on merge if wanted). Worktree `/workspace/roblox/starshard-steer` (box). Local only, not pushed.
- Flag OFF: new `src/shared/Logic/DashSteer.luau`, `Settings = { Enabled = false, TurnRate = 360, TurnMax = 80, Margin = 12 }`, with `spread(direction, settings)` (radians or nil) and `turn(...)` (one frame's capped turn).
- Changed: `MoveGuard.luau` (grant `spread`, `MAX_GRANT_SPREAD` 60°, `bend()`, used in `fitHorizontal`), `Fighter.allowSpeed` (last param `spread`, never for knocks), `CombatService` (`push(..., spread)`; `dash` passes `DashSteer.spread`), `Motion.luau` (`drive(..., steer)`, `predictDash(direction, aim, look?)`, defaults to the camera).
- Tests (my own): `tests/DashSteer.spec.luau` (11), `tests/runtime/dashsteer.scenario.luau` (16), DashSteer added to the `MotionHandover.spec` module mock. No `Input.luau` or `src/client/UI/` edits, no remotes, no asset ids.

**What it does (flag ON)**
- Client: a predicted side or back dash turns toward the camera's flat look each Heartbeat, at most 360°/s and 80° in all. Distance stays exactly the dash's (travel summed along each frame's push direction). The forward dash, lunges and knocks never steer. With no camera or a NaN look, it goes straight.
- Server: the side/back dash grant carries `spread = rad(TurnMax/2 + Margin)` = 52°. The guard may spend that grant up to 52° off its axis (capped 60°), and **never for more distance** (take ≤ unused × tolerance, same as before).

**Security review of drop §1 (MoveGuard)**: every server check kept.
- The bend changes direction only. The distance cap, tolerance, strikes, snaps, Slack and walk disc are untouched. NaN/inf spread drops the grant (fails closed). A negative spread means straight. `bend()` re-caps at 60° even for a hand-built grant. Knocks, lunges and the forward dash get no spread.
- Net cheat gain is about zero: the dash `aim` is already client-chosen (`validAim` + `.Unit` only), so a straight spoofed-aim dash already reaches every endpoint a bent one can.
- In the harness the server spread is a defensive margin, not a requirement. A hard client steer with server spread OFF still takes 0 strikes, and hit-origin drift (`trustedPosition`) is 0 ON or OFF, because the walk disc + Slack (~11.4 studs per 0.25 s sample) absorbs it.
- A 2.5× speed hack bent inside the cone still strikes (scenario, ON and OFF).
- **Drop Studio check 4 is wrong as written:** a dash spoofed 60° off does **not** strike. Its excess past the 52° edge is about 12·sin 8° ≈ 1.7 studs, inside Slack, and master gives 0 strikes too (12·sin 60° ≈ 10.4 < 11.4). The spoof is clamped in the fit, but it isn't a strike. Suggested wording: "a speed hack (existing MoveGuard scenario) still strikes, with Steer ON and OFF".

**Deviations from the drop (for Lead Dev/Owner)**
- Separate OFF flag module `DashSteer` instead of `Config.Feel.Movement.Dash.Steer` shipped `Enabled = true`. No Config or MovementFeel type edits.
- Travel is measured along each frame's pre-turn direction (keeps the distance cap exact; the drop's chord measure undercounts by up to ~0.5%).
- `predictDash` takes an optional `look` function (tests); Input passes nothing, so the camera is the default.
- Hardening: `spread` optional everywhere; `bend()` re-caps.
- Balance (Lead Dev's call): a side dash bent 52° ends ~9.5 studs off its axis, so a 2 s side dash can approximate a diagonal chase next to the 4.5 s forward dash.

**Checks**
- `./check.sh` ALL GREEN: **823 tests / 268 scenarios** (master 812 tests).
- Scenarios: ON side dash bends ~36° with path ≤ 13.2 studs; back dash curves; OFF, nil and NaN look go straight; forward Lunge never bends; grant spread 52° only for side/back while ON; steered dashes take 0 strikes, 0 snaps at 0/150 ms, standing or running; 2.5× speed hack still strikes.
- Mutations: 23 of 23 killed.
- Flag sweep (`rd-flag-sweep.sh HEAD`): DashSteer ON and ALL ON → only its "ships OFF" spec fails. `DashSteer` added to `tools/rd-flag-sweep.sh`.
- merge-tree clean against `codex/v50-own-avatar` d41df76, `codex/v49-surge-reworks-2` 28ec16b, `roblox-dev/fists-guard`, `free-aim`, `move-variants`, `city-breakables`, `power-cards`. **Conflicts:**
  - `roblox-dev/dash-curve`: `Motion.luau` drive cap block (both edit it; resolve by hand).
  - `roblox-dev/v49-followups`: `CombatService.luau` `push` header only (keep v49's `clearHold`/`holdVelocity` helpers and this branch's `push(..., lead, spread)` signature).
- 4-angle review + 2 fix passes:
  - Correctness: the Net.Lunge echo is adopted, not re-driven, so steering keeps running; wall look-ahead uses the turned direction.
  - Security: as above.
  - Perf/phone: one closure + one Vector3 per Heartbeat for 0.22 s; works with touch camera; no visuals, so Low graphics / Reduced Motion are unaffected.
  - Fixes (tests only): table-literal nil cases never iterated (sentinel; killed a survivor mutant); ships-OFF pin split into its own case for the flag sweep.

**Still open (needs Studio; R500 lock)**: drop checks 1-3 (arc around the Standing dummy, no rubber-band or strike; back dash curves; forward dash straight and still hits), corrected check 4, and feel on phone. Merge or flag flip needs Lead Dev's or Owner's typed yes.
