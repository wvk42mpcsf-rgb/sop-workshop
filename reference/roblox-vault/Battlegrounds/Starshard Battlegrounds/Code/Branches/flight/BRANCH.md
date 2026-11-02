---
tags: [roblox, code, starshard, branch, movement, security, playtest]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/flight
base: 99b13f9 (master)
head: 2012ff3
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/flight` (NOT merged, flag OFF)
Made around 1:23 PM local (MST, UTC-7) on 2026-10-25 by Roblox Dev, from the drop `Code/drops/2026-10-25-flight/` (Flight v1: the three Hover moves become short flights).

**Where it is**
- Base: master **99b13f9**. Head: **`2012ff3`** (3 commits: WIP code, tests, anti-ratchet rule; squash on merge if wanted). Worktree `/workspace/roblox/starshard-flight` (box). Local only, not pushed.
- Flag OFF: new `src/shared/Logic/Flight.luau`, `Settings = { Enabled = false, RiseSpeed = 12, DiveSpeed = 30, PitchSpeed = 18 }`, hard caps `MAX_RISE_SPEED = 20`, `MAX_DURATION = 4`. It has `climb(status, settings)` (server grant), `vertical(input, settings)` (client Y speed) and `apply(hero)` (hints).
- Changed: `CombatService.luau` (flight grant per Hover, early end, one climb per trip), `Motion.luau` (hover Heartbeat climb/dive/pitch; `Motion.flightInput`), `Ember`/`Steel`/`Swing` data (`Flight.apply(hero)` before freeze; hints change only when ON).
- Tests (my own): `tests/Flight.spec.luau` (13), `tests/runtime/flight.scenario.luau` (18), Flight added to the `MotionHandover.spec` module mock. No `Input.luau` or `src/client/UI/` edits, no remotes, no asset ids.

**What it does (flag ON)**
- Ember Flare Hover (3 s), Steel Thruster Hover (2.5 s), Swing Zip Up (2 s): hold Jump (Space, or the touch Jump button through `Humanoid.Jump`) to climb at 12/s, hold Left Ctrl to dive at 30/s, or move while looking up or down to swoop (18 × look.Y, never above the climb rate). With no input, the height holds as it does on master. While a server mover (`MotionVelocity`) is active, Flight never overrides it.
- Server: each Hover cast grants a straight-up climb of `min(RiseSpeed, 20)` for `min(duration, 4)` s through the normal `Fighter.allowSpeed` grant (36 studs for Ember). It has no horizontal part, and nothing the client sends sizes it.

**Security review ("server-authoritative, no client-trusted velocity, caps, no chaining abuse")**
- Server-authoritative: the grant uses server numbers only (status kind, duration, Settings, hard caps). The client's climb is cosmetic prediction; the MoveGuard still judges every sample. NaN, inf or ≤0 settings give no grant (fails closed). Players only; NPCs get none.
- Caps: rise ≤ 20/s and ≤ 4 s whatever the Settings say. The client climb equals the server rate (tested), so honest play never outruns it.
- No stacking: a new Hover grant closes the old one first (`endFlight`); a 24/s "two grants" climb is struck.
- Early end: KO or a cleared Hover closes the climb at that step; climbing after it is struck.
- **Chaining (found in review, fixed in 2012ff3):** the guard lets a client hold any granted height (hang time isn't checked), so a hacked client could climb, hang at the top until the cooldown, recast and climb again. That is about 36 studs more per cast, a height ratchet. Rule now: **one climb per trip into the air**. A Hover only earns a fresh climb once the guard has seen ground (`airborneAt` moved past the last grant's start); the record outlives the Hover in a weak-keyed table and is cleared on unregister. Scenarios: hang-and-recast is struck, a recast in the air is struck, an early-cleared Hover still counts as the trip's climb, and landing then recasting climbs fully with 0 strikes.
- Legit cost today: none. No hero refunds a Hover (`ctx.refund` is only Talonix, Hopscotch, Ferrovane), no surge kit adds one, and every Hover cooldown is longer than its flight. **A future Hover refund or a mid-air second Hover would need the client to mirror this rule** (otherwise it climbs and takes strikes).
- Pre-existing, outside this branch: hover hang time is unguarded on master too (master's hop already ratchets about 11 studs per cast the same way). See Handoffs.

**Deviations from the drop (for Lead Dev/Owner)**
- A separate OFF flag module `Flight` instead of `Config.Flight` (no Config or type edits).
- No client `hoverStartY`/`climbed` budget: the client climb rate is capped at the server rate, and the server budget plus one-climb-per-trip does the limiting.
- Gamepad ButtonL2 dive dropped: L2 is Block in `Input.luau`. Gamepad dives by looking down while moving.
- Pitch swoop is clamped to the climb rate (12), not 18 upward, so it always fits the grant.

**Checks**
- `./check.sh` ALL GREEN: **825 tests / 270 scenarios** (master 812).
- Mutations: **23 of 23 killed** (including no trip rule, trip memory lost on early end, trip start never recorded, trip rule blocks forever, no replace on recast, endFlight no-op, no caps, ships ON, override during mover).
- Flag sweep (`rd-flag-sweep.sh 2012ff3`): Flight ON and ALL ON → only its two "ships OFF" pins fail. `Flight` added to `tools/rd-flag-sweep.sh`. (The first sweep, on 9c8f710, found two unit cases that assumed OFF; fixed.)
- merge-tree clean against `codex/v50-own-avatar` d41df76, `codex/v49-surge-reworks-2` 28ec16b, `roblox-dev/fists-guard`, `free-aim`, `move-variants`, `city-breakables`, `power-cards`, `v49-followups`. **Conflicts** (adjacent added lines; keep both):
  - `roblox-dev/dash-curve`: `Motion.luau` require line (Flight vs DashCurve).
  - `roblox-dev/curve-dash`: `Motion.luau` require line (Flight vs DashSteer); `MotionHandover.spec` require/modules/storage lines.
- 4-angle review + 2 fix passes:
  - Correctness: the grant is replaced, never stacked; it ends early when the Hover is cleared; no override while a server mover runs.
  - Security: as above (ratchet fix).
  - Perf/phone: one small input table per Heartbeat while hovering; one table lookup per fighter step on the server; phone climbs with the Jump button. No visuals, so Low graphics and Reduced Motion are unaffected.
  - Balance/compat: hints change only when ON; OFF is byte-for-byte master behaviour (scenarios).

**Studio checks, corrected (need Studio; R500 lock)**
1. Ember Flare Hover, hold Space: steady climb that stops about 36 studs above where the hover began (plus the hop). Ember Shot downward and GroundSplash need `roblox-dev/free-aim` (§3) as well.
2. Look down and walk: swoop down. Hold Ctrl: fast dive.
3. Comet Dive in the air (Meteor Drop) needs `roblox-dev/move-variants` (§5) as well.
4. No MoveGuard strikes during 1-3. A scripted climb past the budget, a second climb without landing, and a doubled climb rate must each strike.
5. Phone: holding the touch Jump button keeps climbing (check that `Humanoid.Jump` stays true while held during a hover).

Merge or flag flip needs Lead Dev's or Owner's typed yes.
