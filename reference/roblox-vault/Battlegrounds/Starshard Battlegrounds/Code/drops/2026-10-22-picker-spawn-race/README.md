# Picker delayed-rig race regression case

This test responds to the R178 `picker-confirm` review finding: `HeroService.spawn` releases `spawning[player]` after `LoadCharacterAsync` but before `WaitForChild` and fighter registration.

## Add to source repo

Copy `tests/runtime/picker-spawn-race.scenario.luau` into the repo at the same path. The runtime runner discovers `*.scenario.luau` files automatically. Run the picker scenarios after CRD ports the test and fixes the spawn-generation/gate lifetime.

The scenario uses real harness character loading and temporarily removes each loaded rig's Humanoid. It delays the first wait longer than a hypothetical overlapping second wait, sends a second owned pick during initialization, and checks:

- the second request starts no second character load and is refused;
- only the first accepted pick succeeds;
- profile, final ack, equipped hero and registered fighter agree;
- exactly one fighter exists for the player, and it is the current character.

This is a regression test only; it does not edit the branch snapshot or implement the service fix. Against the reviewed R178 snapshot, the test is expected to fail because the gate is released too early. It was not run here.
