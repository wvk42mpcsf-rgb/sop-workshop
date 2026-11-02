# Runtime scenarios (check.sh stage "runtime (lune)")

The unit tests in `tests/*.spec.luau` cover the pure `Logic/` modules. These scenarios run the **real server
code** (CombatService, Hitboxes, Projectiles, the hero behaviors in `src/server/Heroes`, DataService,
HeroService, MonetizationService) on a fake Roblox inside Lune, so the wiring between them is tested too.

```bash
rojo sourcemap default.project.json --output sourcemap.json   # check.sh does this
lune run tests/runtime/run.luau            # all scenarios
lune run tests/runtime/run.luau Skipstep   # only cases whose name contains "Skipstep"
```

## What is real and what is fake
- **Real:** every module under `src/` (loaded by its DataModel path from the Rojo sourcemap, with Roblox-style
  `script` and `require`), the Signal package, and Lune's `@lune/roblox` datatypes (Vector3, CFrame, Enum...).
- **Fake (`harness/World.luau`, `harness/Instance.luau`):**
  - a fake clock: `os.clock`, `tick`, `time`, `workspace:GetServerTimeNow()` and `task.spawn/defer/delay/wait/
    cancel` all run on `world.now`; `world.advance(seconds)` steps 60 Hz frames (due tasks, then `Stepped` and
    `Heartbeat`).
  - Instances (parenting, attributes, signals, Model pivots, Humanoid health/Died) and an R15-shaped rig from
    `Players:CreateHumanoidModelFromDescription`. No physics: velocities are recorded but nothing moves unless
    the server pivots it or a scenario does.
  - `workspace:Raycast` / `Spherecast` (ray vs oriented box over queryable parts, honouring Exclude/Include
    filters) and `GetPartBoundsInBox` / `GetPartBoundsInRadius`.
  - Players (`world.addPlayer(name, userId, ping)` joins through PlayerAdded, `LoadCharacterAsync` builds a rig),
    `MarketplaceService` (`world.market.owned`, `.prompts`, `.failChecks`; `world.processReceipt(receipt)` calls
    the ProcessReceipt callback the server set).
  - Two stubs only: the Blink transport (`Net.<Event>.Fire*` are recorded in `world.sent`; `world.client(event,
    player, data)` delivers a client intent to the server handler) and ProfileStore (in-memory sessions;
    `world.profiles.failKeys[key]` makes a load fail).
- `harness/Motion.luau` plays the owning client for server-sent movement (Net.Lunge): no collision while a
  lunge lasts (the worst case for a max-force mover), then momentum and gravity with collision. Every frame a
  commanded motion puts the feet, waist or head inside or through map geometry is recorded in `clips`.
- Any error thrown in a server thread (signal handler, task) is collected and fails the case.
- **Write guard (R133):** like Studio, the fake refuses script writes to properties a game Script can't set
  (Write security, ReadOnly/NotScriptable, or a capability such as PluginOrOpenCloud: e.g.
  `Workspace.FallenPartsDestroyHeight`, `StreamingEnabled`, `Lighting.Technology`, `MeshPart.MeshId`,
  `Humanoid.FloorMaterial`). The list is `harness/Capabilities.luau`, generated from Roblox's API dump by
  `lune run scripts/gen-capabilities.luau` (rerun it when src/ starts using a new class). Harness code that fakes
  engine state uses `Inst.rawSet` / `Inst.trusted`. Attributes follow Studio's name and type rules too.
- The services also get the place file's `$properties` from `default.project.json`, as Studio loads them.
- `boot.scenario.luau` runs the real `Main.server.luau` (full map, DummyService) and asserts every service
  started; `studio.scenario.luau` runs M1s on the real Standing Dummy through that boot.

## Writing a scenario
`tests/runtime/<name>.scenario.luau` returns `{ [caseName] = function(world) ... end }`; each case gets a fresh
world. `harness/Boot.luau` boots the services in `Main.server.luau` order and has `player`, `dummy`, `useMove`,
`hitsOn` helpers. For a test-only data variant, build your own world:
`World.new({ patch = { ["src/shared/Data/Monetization.luau"] = function(real) ... end } })`.
