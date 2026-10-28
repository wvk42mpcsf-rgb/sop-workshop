---
tags: [roblox, code, starshard, branch, aim, security, playtest]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/free-aim
base: 99b13f9 (master)
head: 9336f1d
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/free-aim` (NOT merged, flag OFF)
Made around 11:32 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev, from Claude's drop `Code/drops/2026-10-25-playtest-fixes/` §3 (powers follow the camera pitch).

**Where it is**
- Base: master **99b13f9**. Head: **`9336f1d`** (1 commit). Worktree `/workspace/roblox/starshard-freeaim` (box). Local only, not pushed.
- New: `src/shared/Logic/AimLogic.luau`, `tests/AimLogic.spec.luau` (8 cases), `tests/runtime/freeaim.scenario.luau` (9 scenarios).
- Changed: `src/server/Services/CombatService.luau` (CRD-owned), `src/server/Combat/Projectiles.luau`, `src/server/Combat/Fighter.luau` (2 fields), `src/shared/Data/Types.luau` (`splash: number?`), `src/client/Controllers/Input.luau` (1 helper + the UseMove Aim). No `src/client/UI/`, no Config, no wire (Blink) changes.

**What it does (flag ON)**
- `AimLogic.Settings = { Enabled = false, GroundDown = 12, GroundUp = 35, AirDown = 80, AirUp = 45, GroundSplash = 5, AirStrike = true, RushUp = 0 }`. The drop shipped `Config.Aim.Free = true`; I put it behind a module flag instead, so master is unchanged.
- Client: UseMove's Aim is the aim-helped flat direction tilted by the camera pitch. Facing and attackIntent stay flat.
- Server: re-derives a clamped direction from the client's aim. Ground: 12° down to 35° up. Airborne (FloorMaterial Air or the Hover status): 80° down to 45° up. Projectiles use it for origin, wall check and spread. While airborne, melee boxes and rushes follow it too (dive kicks).
- A projectile that ends on the map splashes `spec.splash` (default 5) studs, so an air shot into the floor still lands near the target.

**Security (deviations from the drop, for Lead Dev/Owner to OK)**
- **A rush never climbs** (`RushUp = 0`). The drop let air rushes follow the aim up to 45°; chained up-rushes would be flight. Rushes may go level or dive. To allow climbing, someone sets RushUp after a yes.
- **NaN/inf aim:** already rejected on the wire by `Validate.aim` (non-finite or length outside 0.5–1.5). AimLogic also falls back to the flat facing for non-finite input. Both are unit-tested.
- **Splash needs line of sight** (`Hitboxes.sphere` has none): ray from 0.5 studs before the impact to each victim's trusted position. It skips victims the shot already hit; Reflect and Fade both dodge it (a burst is not a catchable shot).
- Airborne state comes from FloorMaterial (client-influenced) or Hover (server-granted). Faking "air" gains no more than an honest jump.
- Follow-up presses clear the pitched state (nothing stale carries over). The client keeps at least 0.1 horizontal so a straight-down camera doesn't snap the move to world −Z.

**Checks**
- `./check.sh` ALL GREEN: **820 tests / 261 scenarios**.
- Scenarios through the real server path. OFF: a pitched aim still shoots and rushes flat (master). ON: ground clamps to −12°/+35°; an air shot goes −60° as aimed; an air shot into the floor splashes a dummy 8 studs out; the splash does not go through a wall; an air rush aimed 40° up stays level; an air rush aimed 50° down dives at 50°.
- Mutations, all killed: no LOS; no splash call; no rush cap; rush along the flat aim; ground limit = air limit; client vertical-look floor removed.
- Flag ON run: only "off by default" fails, as expected. AimLogic is added to `tools/rd-flag-sweep.sh`.
- merge-tree clean against `codex/v50-own-avatar` d41df76 and `codex/v49-surge-reworks-2` 28ec16b.
- Low graphics and Reduced Motion: gameplay only, no new effects. Phone: touch buttons use the same `sendSlot` → UseMove path, and the phone camera pitch feeds the same helper.

**For CRD (the drop's README checks, not done box-side):** ComboSim/ComboCap with the splash (set a hero's `splash = 0` if it goes over the cap); MovementGuard with downward air rushes (Ember Blaze Dash, Tenfold); check that traversal heroes (Ferrovane, Talonix, Hopscotch) still feel right.

**Still open (needs Studio)**: aim down from a jump on PC and phone (projectile into the floor, dive rush, melee dive), confirm there are no MovementGuard strikes on dives, and check whether the 5-stud splash feels fair. Merge or flag flip needs Lead Dev's or Owner's typed yes.
