---
tags: [roblox, code, starshard, branch, review, movement, combat-feel]
created: 2026-10-23
updated: 2026-10-23
owner: Roblox Dev
branch: roblox-dev/movement-hooks
base: 75aae45 (roblox-dev/movement-feel 58f3de3 + master 964a43d)
head: 4248174
status: ready for review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/movement-hooks` (NOT merged)
Made at 3:07 PM local (MST, UTC-7) on 2026-10-23.

**Where it is**
- **Head:** **`4248174`** (42481740823fa79604998814007d1efc4d5c20df).
- **Base:** `75aae45`, a merge of `roblox-dev/movement-feel` **58f3de3** and **master 964a43d**.
- **Worktree:** `/workspace/roblox/starshard-movehooks`.
- Local only. Not pushed, not merged.

**What it does**
- All 10 hooks from [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/movement-feel/BRANCH]] are wired. Every one is gated on `MovementConfig.Enabled`, and **the committed value is still `false`**.
- With the flag off, every path returns master's value or behaviour.

**Checks**
- **`./check.sh`: ALL GREEN.** format, lint, strict typecheck, tests, runtime and build.
- **653 unit tests, 0 failed.** That's the 645 on the base plus 8 new cases.
- **210 runtime scenarios, 0 failed.** 59,149 simulated frames, 11,088 raycasts.
- The new `tests/MoveFeelHooks.spec.luau` has 8 cases:
  - 2 with the flag **off**: legacy values, hero data, the Settings rows and the M1 chain all match master.
  - 6 with the flag **on**, through a flag-on config: M1 timings, the 0.15 cap, 65 knockback, i-frames, dash specs, the gate sharing `fighter.state.cooldowns`, `applyFeelDash`, the startup cancel rules, hit feel (block stops, combo decay), trauma shake and the client buffer policy.

**Not done:** no Studio run and no phone run. Nothing was published, uploaded or spent. No TSB/JJS scripts, animations, sounds or art were copied, and no asset ids were added.

## New files (mine)
| File | What it is |
|---|---|
| `src/shared/Logic/MoveFeelHooks.luau` | A pure bridge. `active`, `dashSpec`, `dashIFrames`, `chainResetTime`, `setDowntime`, `finisherKnockback`, `hitStopMax`, `dashRequest` (builds the server's DashRequest from phase and move window), `newTrauma`/`hitFeel` (block stops, combo decay, trauma shake), `pressPolicy` (client send vs buffer). It returns the legacy value whenever the flag is off. |
| `src/server/Services/MoveFeelService.luau` | Per-fighter gate (which shares `fighter.state.cooldowns`, so there is one dash authority), move windows and the server buffer. `noteMove`, `tryDash`, `walkSpeed`, `requestRun`, `buffer`, `noteBlock`, `step`, `forget`. |
| `src/client/Controllers/MoveFeelInput.luau` | Client run state machine (double-tap, or Auto Run hold), fires `Net.Run`, and runs the client input buffer. A no-op when off. |
| `tests/MoveFeelHooks.spec.luau` | 8 cases (2 flag-off parity, 6 flag-on). |

## CRD-owned files edited (minimal one-line seams; please review each one)
1. **`src/shared/Data/Heroes/Common.luau`:**
   - The last M1's cooldown is now `MoveFeelHooks.setDowntime(0.9)`.
   - The finisher knockback is now `MoveFeelHooks.finisherKnockback(Config.Stun.M1FinisherKnockback)`.
   - This is read at data load, which is safe because the flag is a frozen constant.
2. **`src/shared/Logic/FighterState.luau`:**
   - `tryMove` uses `MoveFeelHooks.chainResetTime(Config.M1.ChainResetTime)`.
   - New `FighterState.applyFeelDash(s, duration, iframes, now)`, placed just before Break Free.
3. **`src/server/Services/CombatService.luau`:**
   - `startMove` calls `MoveFeelService.noteMove`.
   - `dash` calls `MoveFeelService.tryDash`, and push and `task.delay` use the returned duration.
   - `unregister` calls `forget`.
   - `step` routes the speed through `MoveFeelService.walkSpeed` and then calls `MoveFeelService.step`.
   - UseMove buffers a refused M1 (slot 0). SetBlock calls `noteBlock`.
   - New `Net.Run.On` handler, and `MoveFeelService.start({m1, dash, block})`.
4. **`net/game.blink`:** new `event Run { From: Client, Type: Reliable, Call: SingleAsync, Data: struct { Want: boolean } }`, placed after Dash. **This is a new remote**, and the Net modules regenerate from it.
5. **`src/shared/Logic/SettingsModel.luau`:** the `Set_AutoRun` "Auto Run" toggle row (default false) is added only when the flag is on. `ROWS` stays frozen.
6. **`src/client/Controllers/Motion.luau`:** `predictDash` uses the flag-on spec's distance, duration and cooldown key.
7. **`src/client/Controllers/Input.luau`:** M1 and Dash presses go through `MoveFeelInput.hold`, there's `noteAttack`, and `MoveFeelInput.start` is called from `Input.start`.
8. **`src/client/Vfx/Feel.luau`:**
   - The hit-stop clamp is `MoveFeelHooks.hitStopMax(tune.HitStopMax)`.
   - `onHit` uses `hitFeel` (block stops, combo decay, trauma shake) when the flag is on. Otherwise it's the legacy stop and shake.

## Not wired (on purpose; each one needs a design call or a schema change)
- **Front-loaded dash curve:** this needs a Lunge schema change (per-frame speed). The push stays constant-velocity.
- **`BlockedEndlagMultiplier` (2×)** and **`RagdollInfluenceStuds` (5):** the values are there, but they change gameplay, so that's for Lead Dev to decide.
- **Poses, flinch and VFX budget from AttackFeelLogic:** master already has its own poses and VfxBudget, so I didn't add a second set.
- **Client-side block buffer:** the server buffer (0.15 s) covers it.
- **Client prediction for cancel dashes:** the server decides; the client waits for the Lunge.

## Merge-tree conflict check (`git merge-tree --write-tree`, about 3:00 PM local)
| Branch | Head | Result |
|---|---|---|
| codex/graphics-r1 | 6ca9d12 | clean |
| codex/ui-roster-combined | 98a73dd | clean |
| codex/perf-pass | 7fbac9d | clean |
| codex/r309-polish | **7de5a9a** (moved from 945f91a) | clean |
| codex/r327-downslam | e40de8e (rechecked 3:09 PM; was 06d3b32) | clean |
| codex/movefeel-integration | 8c6209f | clean |
| codex/ui-polish | 4f8d1f9 | clean |

- I also ran it against all 18 other codex/* branches. All are clean except **codex/movement-optin 77b254b**.
- movement-optin conflicts in Input, Motion, Fighter, CombatService, MovementFeel and its spec. **But it conflicts with master itself too.** It's the stale pre-rebase copy: `movement-optin-rebased` f26e1bf is clean.

## Turning it on (needs a yes)
1. Lead Dev or CRD reviews the 8 seams above.
2. Studio checks from the movement-feel BRANCH.md list, on a TEMP copy, with `Enabled = true` set locally.
3. A go from Lead Dev or Owner, then a one-line `Enabled = true` commit.
