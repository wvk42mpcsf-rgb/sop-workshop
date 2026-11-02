---
tags: [roblox, code, starshard, branch, review, datastore, save]
created: 2026-10-23
updated: 2026-10-23
owner: Roblox Dev
branch: roblox-dev/save-shutdown-fix
base: 0315007 (master)
head: 4a28c10
status: ready for CRD review (not merged)
---
# Branch snapshot: `roblox-dev/save-shutdown-fix` (NOT merged)
Made at 6:47 PM local (MST, UTC-7) on 2026-10-23 by Roblox Dev, for Claude's [[Roblox/Research/Claude - Save Safety Plan 2026-10-23|Save Safety Plan]] (R368/R370): blocker **B1**, plus **Y2** (Studio isolation) and **Y5** (UserIds).

**Where it is**
- **Base:** master **0315007** (checked: master had not moved). **Head:** **`4a28c10`**. Three commits, fast-forwardable onto master.
- **Worktree:** `/workspace/roblox/starshard-savefix` (the box). Local only: not pushed, not merged, no publish, no upload, no `.rbxlx` touched.
- merge-tree: clean against master, `roblox-dev/onboarding-r3` and `codex/ui-polish`.

| Commit | What |
|---|---|
| `7b119a3` | **B1 fix.** New `SaveCore.leave(deps, s, releasing)` marks `releasing[key]` while a leave save runs (pcall, so the mark is always cleared). New `SaveCore.shutdown(deps, list, releasing)` = `closeAll` and then a wait while any `releasing[key]` is set, all inside the same `CloseDeadline` (25 s). It logs how many leave saves were still running at the deadline. `SettingsSave` uses `leave` in PlayerRemoving and in the "left while loading" path, and `shutdown` in BindToClose (still pcall-wrapped). |
| `7efa161` | **Studio isolation (Y2).** `SaveCore.storeName(base, isStudio, suffix)` + `SaveConfig.StudioStoreSuffix = "_studio"`. Studio opens `StarshardSettings_v1_studio` and `StarshardPlayers_v1_studio`, so a playtest with Studio API access on can never read or write real player data. Fixes the stale "Off by default / Studio mock" comments. **CRD-owned file touched (minimal, listed):** `Services/DataService.luau` adds 3 requires (RunService, SaveConfig, SaveCore), wraps the `ProfileStore.New` name in `SaveCore.storeName(...)`, and updates its header comment. Nothing else in DataService changed. |
| `4a28c10` | **UserIds (Y5).** `SaveCore.load(..., userIds?)` keeps them on the session, and every load, autosave and release transform returns `record, userIds` (UpdateAsync's 2nd return), so an erasure request can find `u_<UserId>`. `SettingsSave` passes `{ player.UserId }`. The mock store records the UserIds. |

**Tests (`tests/SaveCore.spec.luau`, +7 cases)**
- `S7 shutdown: PlayerRemoving leave saves in flight land and free their locks before BindToClose returns`: both players' leave saves are waiting inside a yielding UpdateAsync and the closeAll list is empty. **Fails without the fix** (`expected 0, got 2` leave saves still running, locks left) and **passes with it**: both locks are cleared, both changes are saved, and a rejoin on another server loads `ok` with no locked wait.
- `S7 shutdown: one player still in sessions and one leave save in flight both land`.
- `S7 shutdown: a leave save that never finishes still lets BindToClose return by CloseDeadline` (it reports 1 left, never claims saved).
- `leave: the releasing mark is cleared even when the save errors`.
- `studio isolation: ...` (2 cases: the name rule, and a source check that both stores open through `storeName` + `IsStudio`; this fails if the DataService edit is reverted).
- `userIds: load, autosave and release all attach the player's UserId; none given attaches none`.
- **`./check.sh`: ALL GREEN, 685 unit tests / 0 failed, 212 scenarios / 0 failed** (master: 678 / 212).

**Review (4 angles, 2 fix passes)**
- *Correctness:* `sessions` is cleared before closeAll, so a session is either in the close list or in a leave save, never both. A PlayerRemoving that fires after the snapshot finds no session. Fix pass 1: the first S7 draft passed even without the fix (closeAll's wait loop happened to resume the leave thread), so it was rewritten to the empty-list case Claude describes. Now it fails without the fix.
- *Shutdown timing:* one deadline (start + 25 s) for closeAll and the extra wait. A leave save has its own 20 s deadline and started before the close, so it finishes inside the window. `os.time` is whole seconds, so the worst case is about 26 s, still under Roblox's 30 s. ProfileStore's own BindToClose runs alongside it.
- *DataStore budget:* no new requests. The fix only waits, and Y5 rides on the same UpdateAsync. Leave saves still go through `waitBudget`.
- *Failure paths:* fix pass 2: the "left while loading" release now also uses `leave`, so shutdown waits for it too. pcall in `leave` means an erroring save can't leave a stuck mark that would burn the whole 25 s. A save that never returns is bounded by the deadline and logged.

**Not done (write-up only): Y3 `Profile.sanitize`.** It is CRD-owned, needs a test change in `Primitives.spec` and touches the hero list path, so it's not in this branch. Proposal for CRD (land before the first hero-unlock update):
1. In `sanitize`, keep `Owned` entries whose key is a string and value is `true` even if `HeroRegistry` doesn't know them (optionally cap at 64 keys). Only drop non-string keys and non-`true` values.
2. `Equipped` falls back to the default if it isn't owned **or** isn't in `HeroRegistry.byId`.
3. `Version = math.max(saved Version, Config.Data.Version)`, never a downgrade.
4. `HeroService` (Profile push) sends only ids in `HeroRegistry.byId` to the client. Equipping already checks the registry (`Validate.heroId`).
5. Change `Primitives.spec` "profile sanitize repairs bad data" (`Owned.Fake` now stays, `Equipped = "Fake"` still falls back), and add "an unknown hero from a newer build survives sanitize and a save".
ProfileStore's `Reconcile` only adds missing keys and `sanitize` leaves unknown top-level fields alone, so new fields already survive. `Owned` and `Version` are the only lossy spots.

**Merge** needs a direct yes from Lead Dev or Owner, after CRD's review. Afterwards, private-place test S7 (and S8/S12 now that Studio uses `_studio` stores) confirms it live.
