---
tags: [roblox, code, starshard, branch, review, datastore, save]
created: 2026-10-23
updated: 2026-10-23
owner: Roblox Dev
branch: roblox-dev/save-audit-fixes
base: 36349d8 (roblox-dev/save-nits, on master 4a28c10)
head: 029a3a5
status: ready for CRD review (not merged)
---
# Branch snapshot: `roblox-dev/save-audit-fixes` (NOT merged)
Made at 7:18 PM local (MST, UTC-7) on 2026-10-23 by Roblox Dev, for Claude's [[Roblox/Research/Claude - Save Path Code Audit 2026-10-23|Save Path Code Audit]] (R383): **N4** and **N3**, with Claude's tests S14c and S19.

**Where it is**
- **Base:** `roblox-dev/save-nits` **36349d8** (unmerged; it is one commit on master **4a28c10**). **Head:** **`029a3a5`**. Two commits on top, so merging this branch also brings save-nits. Fast-forwardable onto master.
- **Worktree:** `/workspace/roblox/starshard-auditfix` (the box). Local only: not pushed, not merged, no publish, no upload, no `.rbxlx` touched.
- **Files:** only the save modules: `Logic/SaveCore.luau`, `Services/SettingsSave.luau`, `SaveConfig.luau`, plus `tests/SaveCore.spec.luau`. DataService and `Profile.sanitize` are untouched.
- **merge-tree:** clean against master and save-nits, and against the unmerged `codex/counter-scenario-clock`, `codex/movefeel-integration` and `codex/title-full-name`, plus the other 26 merged codex/* branches. `codex/movement-optin` conflicts (CombatFx/Input/Motion), but it already conflicts with master the same way, and this branch touches none of those files.

| Commit | What |
|---|---|
| `e27dd5d` | **N4.** `SaveCore.closeAll` now marks every session with no result at the CloseDeadline as `"failed"` and returns that count as a 2nd value. A save that lands after the deadline doesn't change the reported result. `SaveCore.shutdown`: `left = unfinished closing saves + leave saves still running`, with one log line: `[Save] shutdown: N save(s) still running at the deadline (x closing, y leave)`. |
| `029a3a5` | **N3.** New `SaveCore.join(deps, key, session, userIds, releasing)`. If a leave save for the key is in flight, it waits up to **`SaveConfig.RejoinWait = 21`** s (LoadDeadline + 1), then loads as usual. If the leave save is still running, it calls the new `SaveCore.peek`, which uses UpdateAsync with a transform that returns nil, so nothing is written and the lock isn't taken, and the visit is **read-only** (`Save_State = "readonly"`, saved values still published). `SettingsSave.onPlayerAdded` calls `join` instead of its old 10 s os.clock wait + `load`. The fast path doesn't change: with no leave save in flight, it loads at once. |

**Tests (`tests/SaveCore.spec.luau`, +6 cases)** use a new `timedWorld(delay)`: a small scheduler on the fake clock where each UpdateAsync from a test thread takes `delay` seconds.
- `S14c shutdown: saves still running at the close deadline are reported failed and counted` (D = 40, 2 sessions). **Fails without N4** (`expected failed, got nil`). With N4 it returns by 25.1 s, both keys are `failed`, `left = 2`, there is one log line, and the record and lock are unchanged.
- `S14a` control (D = 4, 3 closing + 1 leave): everything lands, `left = 0`.
- `S19 rejoin: a same-server rejoin waits for its own retrying leave save, then loads that save's data` (`failNext(3)`, ~11 s of retries). **Fails on the old logic** (a 10 s wait, then load): the leave save returns `"lost"` and the change is gone. With N3 the leave save lands and the rejoin loads `tutorialDone = true`.
- `S19b`: a hung leave save gives a read-only session after about 21 s, the lock stays with the leave save, nothing is written, and one log line is written. `S19c`: a peek on a dead store means defaults, read-only, and a logged failure. Plus the fast-path control: `join` with no leave save in flight loads with zero wait.
- **`./check.sh`: ALL GREEN, 692 unit tests / 0 failed, 212 scenarios / 0 failed** (save-nits: 686 / 212). After N4 alone: 688 / 212.

**Review (4 angles, 2 fix passes)**
- *Correctness:* `releasing` is save-nits' per-key count. `join` waits while it's non-nil (zero entries are removed). A read-only session's later leave is `"skipped"` and never writes. The owner check in the load transform is unchanged, as Claude recommended. N4's `done` flag keeps a late finisher from overwriting `"failed"`.
- *Timing:* shutdown still uses one 25 s deadline. `os.time` is whole seconds, so the rejoin wait is 20–21 s. Worst-case join on a failing store: 21 s wait + a load of up to 20 s (before: 10 + 20). The tutorial already decides on its own while `Save_State` is `"loading"`. Only a store that has been failing for more than 10 s hits this.
- *DataStore budget:* nothing new on the normal path. A peek is one UpdateAsync (retries capped at BudgetWait, 5 s), the same cost as a load.
- *Failure paths / tests:* fix pass 1: the first S19 run "failed" on the old logic for the wrong reason (one 30 s fake wait made the leave save's retry see its deadline). The test now steps the clock in 0.1 s steps and fails for the real reason (`"lost"`). Fix pass 2: a failed peek is now logged and has its own test (S19c), and the SaveConfig comment states the worst-case join time. I tried folding the Session literal into a helper and reverted it so `load` stays untouched (minimal change).

**Left open:** N1 (a load still running at shutdown, S15–S17) is after launch, as agreed. Y3 `Profile.sanitize` is CRD's file, with Claude's spec. The cosmetic DataService kick text is CRD's. After merge, live private-place runs of S7/S14/S19.

**Merge** needs CRD's review and a direct yes from Lead Dev or Owner. Save-nits 36349d8 comes along with it.
