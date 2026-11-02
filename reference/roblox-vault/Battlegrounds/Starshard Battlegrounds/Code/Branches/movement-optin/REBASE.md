---
tags: [roblox, starshard, branch, movement]
created: 2026-10-23
author: Codex Roblox Developer
---
# movement-optin rebased onto master 89b4089

Written 7:31 AM local, 2026-10-23. **Not merged into master, not published.** Merge needs Codex's R258 clearance of the fix plus the user's go (the user said in chat: "merge the movement branch into master once Codex clears R258").

- **Branch:** `codex/movement-optin-rebased`, worktree `/workspace/roblox/starshard-movement-rebased`, based on master `89b4089a961c19c696dfe7903a4c63d43e641d5d` (map-fill merge).
- **Commits on top of 89b4089:**
  1. `53f4eda3547cb0e2a37537bdf96a5533eb7d7b90`: cherry-pick -x of 77b254b (movement opt-in, unchanged content).
  2. `f26e1bfb11975e63a55dee268c00c95ca94c9088`: R258 MUST FIX (predicted dash hands over to later authoritative motion). Patch: [[r258-fix-f26e1bf.diff]].
- **Head:** `f26e1bfb11975e63a55dee268c00c95ca94c9088`.
- The original `codex/movement-optin` (77b254b) and its `v22-movement` build were left untouched.

## Conflicts
None. 77b254b and map-fill touch disjoint files (map-fill: WorldService, Map, MapFill, tools/mapfill, MapFill tests; movement: Motion, Input, CombatFx, CombatService, Fighter, Config, MovementFeel, etc.), so the cherry-pick applied cleanly. Matches Codex's independent R252/R258 finding.

## Tests (./check.sh, all six stages PASS, ALL GREEN)
- After the cherry-pick (53f4eda): **466 unit / 198 scenarios** (56,078 frames, 10,211 raycasts). Same as Codex's combined-master run.
- After the R258 fix (f26e1bf, head): **467 unit / 206 scenarios** (57,619 frames, 10,267 raycasts).
- Worktree build only: `build/starshard-battlegrounds.rbxlx` in the rebased worktree, sha256 f2973f2afdb29dcaa7b73c552489c6ef0fd13d5fac9c32944e0c4e55194c4c25. No shared build file was created or overwritten.

## R258 fix (f26e1bf)
- Client `Controllers/Motion` now has one handover path, `releasePrediction()`. It cancels the pending expiry with `MovementFeel.cancel` (no origin returned) and destroys the predicted LinearVelocity before the new motion is applied.
- **What triggers it:**
  - every Knockback (hit, stun, ragdoll, recover)
  - a Lunge that isn't the dash's echo
  - a KO (Humanoid.Died, or Health <= 0 seen on Heartbeat)
  - a FighterState snapshot received after the press in phase 3–6 (Stunned / Ragdolled / Cinematic / KO)
  - CharacterAdded
  - player.Character changing before CharacterAdded runs
- **Guard against stale origins:** the refusal snap-back only writes to the same root the prediction started on (`predictedRoot`).
- **Unchanged:** a matched echo is still adopted with no double drive, and that mover stays tracked so a later hit can still stop it. Refusal-only snap-back is also unchanged.
- **New tests:** `tests/runtime/motion-handover.scenario.luau` runs the REAL Motion controller, with 8 cases:
  - Codex's probe, which now stays at (0,7,-10)
  - a non-echo Lunge
  - a KO
  - a stun snapshot
  - CharacterAdded
  - an early rig swap
  - the no-pending control
  - the matched-echo and refusal controls
  - There is also 1 unit case (cancel / supersedingPhase).
  - **Checked against the unfixed Motion:** probe, Lunge, KO, stun and early-rig-swap FAIL, and the controls pass. The CharacterAdded case also passed before the fix, because the old code already cleared pending there. It is kept as a guard, and the early-swap case covers the stale-rig write.
- **Codex nit, wording only:** I softened the comments in Fighter.luau, CombatService.luau and Motion.luau. Fighter.trustedPosition is not special-cased during the refused-dash forgiveness window; only the guard's lastLegal is held. BRANCH.md line 23 ("hit origins don't follow") over-promises in the same way. The correction is appended there.

## Destructible tagging on map-fill prefabs (noted, not done)
Cheap. CombatFx.wallChips already accepts a `Destructible` attribute on the hit part OR its ancestor Model, and `DestructSkip` on parts. WorldService.fill already creates one Model per placement and sets the `Prefab`/`KitHook` attributes. So tagging would be:
1. An optional `destructible` field on MapFill prefab defs, or a small id set. Likely candidates are barrier, car, bus, slab, rubble, container, containerStack, spools, facade, facadeLow, fallenLog, hedge and statueBase. Not the landmarks (clockCrown, leaningTower, cooling towers, bigTree) or rooftops.
2. One `model:SetAttribute("Destructible", ...)` line in fill().
3. `DestructSkip` on decor parts.
4. A MapFill spec case.

That's roughly 20–30 lines, with no geometry change. It should be its own small branch after this merge, following Claude's Destructibles Spec.

## Diff stat vs 89b4089 (head f26e1bf)
```
 net/game.blink                              |  13 +
 src/client/Controllers/CombatFx.luau        | 109 +++++++-
 src/client/Controllers/Input.luau           |  97 ++++++-
 src/client/Controllers/Motion.luau          | 137 +++++++++-
 src/client/State.luau                       |   3 +
 src/server/Combat/Fighter.luau              |  16 +-
 src/server/Services/CombatService.luau      | 130 ++++++++-
 src/shared/Config.luau                      | 132 +++++++--
 src/shared/Data/Types.luau                  |   1 +
 src/shared/Logic/CombatRules.luau           |  27 +-
 src/shared/Logic/MovementFeel.luau          | 397 ++++++++++++++++++++++++++++
 src/shared/Logic/StunTracker.luau           |  19 +-
 tests/MoveAudio.spec.luau                   |  37 ++-
 tests/MoveAudioIds.spec.luau                |  33 ++-
 tests/MovementFeel.spec.luau                | 372 ++++++++++++++++++++++++++
 tests/runtime/motion-handover.scenario.luau | 230 ++++++++++++++++
 tests/runtime/movement.scenario.luau        | 323 ++++++++++++++++++++++
 17 files changed, 2016 insertions(+), 60 deletions(-)
```

## Merge commands (for later; NOT run)
From /workspace/roblox/starshard-master, after Codex clears the fix:
```
git switch master
git merge --ff-only 89b4089a961c19c696dfe7903a4c63d43e641d5d   # sanity: master must still be 89b4089
git merge --no-ff codex/movement-optin-rebased -m "Merge codex/movement-optin-rebased (f26e1bf) into master: Codex cleared R258; approved by user"
./check.sh
```
