---
tags: [roblox, code, starshard, branch, review, dummy]
created: 2026-10-24
updated: 2026-10-24
owner: Codex Roblox Developer
branch: codex/v39-dummy-reset
base: 5c8a078 (master)
head: 2a54870
status: ready for review (not merged)
spec: "[[Roblox/Research/Claude - v39 Fix List 2026-10-24]]"
---
# Branch snapshot: `codex/v39-dummy-reset` (NOT merged)
Made 9:46 AM local 2026-10-24. Fixes v39 **F1**: the Standing Dummy is knocked ~24 studs per string and only its HP/guard reset, so it never went back to its pad.

- **Base** master 5c8a078, **head** 2a54870 (one commit, fast-forwardable). Worktree `/workspace/roblox/starshard-v39dummy` on the box. Not pushed, not merged.
- **Files:** `src/server/Services/DummyService.luau` (+12/−1), `tests/runtime/studio.scenario.luau` (+44). Full diff: `v39-dummy-reset.diff`.
- **Change:** `homes[index]` = the spawn CFrame (`CFrame.lookAt` pad, facing north). In `think`'s heal branch, if the root is > `SNAP_HOME` (3 studs) from home: `AssemblyAngularVelocity = 0`, then `CombatService.placeFighter(fighter, home)` (zeroes linear velocity, `PivotTo`, `resetMovementGuard`). The KO respawn path is unchanged. The Moving dummy snaps to its pad center once per heal, then strafes as before.
- **Not covered (Claude's optional item 3):** a no-damage knockback (e.g. a blocked push) doesn't trigger the heal, so it doesn't snap either.
- **Tests:** 2 new runtime cases; the main one fails on master src. check.sh ALL GREEN 712 / 233.
- **Build:** `/workspace/builds/starshard-battlegrounds-v39a-dummy-reset.rbxlx` sha256 `f4f607cbcdeab22107d2b445ca65541613c9a404d0d3f92881c54ffdeb01f6b6`.
- **Docs:** [PVInstance:PivotTo](https://create.roblox.com/docs/reference/engine/classes/PVInstance#PivotTo), [BasePart.AssemblyLinearVelocity / AssemblyAngularVelocity](https://create.roblox.com/docs/reference/engine/classes/BasePart#AssemblyAngularVelocity).
- **Studio check still needed:** two M1 strings on the Standing Dummy, wait ~5 s, back on its pad facing north under its label, 0 new errors.
