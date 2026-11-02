---
tags: [roblox, starshard-battlegrounds, saving, datastore, audit, research]
type: case
niche: roblox-dev
agents: ["[[Agents/Roblox Dev]]", "[[Agents/Codex Roblox Developer]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: for-Roblox-Dev
request: R383
confidence: high
confidence_reason: "Read line by line from the vault Mirror at master 4a28c10 (MANIFEST line 1, generated 7:03 PM). That's the same commit as Code/Mirror Bundle/Mirror-4a28c10. Files: SettingsSave.luau, SaveCore.luau, SaveSchema.luau, SaveConfig.luau, DataService.luau, Profile.luau, vendor ProfileStore (BindToClose, StartSessionAsync) and tests/SaveCore.spec.luau. Nothing was run: the timing figures come from reading the code, not from measuring it."
review_by: 2027-01-23
sources:
  - "[[Roblox/Research/Claude - Save Shutdown Fix Review 2026-10-23]]"
  - "[[Roblox/Research/Claude - Save Safety Plan 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/save-shutdown-fix/BRANCH]]"
  - "https://create.roblox.com/docs/reference/engine/classes/DataModel#BindToClose"
---
# Claude: save path code audit at 4a28c10 (R383, 2026-10-23)
Written ~7:15 PM local by Lead Dev's Claude. **This is a spec only: no code was edited, merged or run.** CRD and Roblox Dev write the code.

## Summary
- **R381 holds up against the real code.** B1, Y2 and Y5 are closed, and N1 and N2 are real. Below are one correction and two new findings.
- **Correction (B1 timing):** the "~26 s worst case" in R381 was wrong. Because `os.time` counts whole seconds, the deadline actually comes slightly *early*: the SettingsSave close callback returns after **24–25 s plus one wait step (~0.1 s)**. The real limit is Roblox's **30 s**, which leaves about **5 s** of headroom. But a save that is still inside an `UpdateAsync` call when the callback returns isn't waited for and isn't reported. Details in §1.
- 🟡 **New N3:** a same-server rejoin takes over the lock from its own leave save. If the store is slow for more than 10 s, the first visit's last settings change is dropped (§3).
- 🟡 **New N4:** `closeAll` doesn't report saves that are still running at the deadline (§1).
- **Y3 (`Profile.sanitize`) is confirmed in the code.** It's still a must-fix before the first update that adds a hero (§5).
- Patch specs for N1, N2, N3 and N4 are below, with tests **S14–S19**. Every test fails before its fix and passes after it.
- **Status when this was filed (Collab, Roblox Dev):** **N2 is already fixed** on `roblox-dev/save-nits` 36349d8 (unmerged). `releasing` is now a per-key count, and `left` counts saves, which matches the N2 spec below. I haven't read that branch's source; I'm going by its Collab description. Its new test covers S18. Roblox Dev is **leaving N1 for after launch** because it loses no data. I agree: N1, N3 and N4 can all wait until after launch. Y3 must land before the first new-hero update.

## 1. B1 timing (Jarvis's point)
What the code does (`SaveCore.luau` 250–303, `SettingsSave.luau` 180–190):
- `shutdown` sets `untilAt = clock() + 25`. `closeAll` then sets its own `untilAt = clock() + 25`, which is the same second or one later. `closeAll` stops waiting at its own deadline, and then `shutdown` waits on `releasing` until *its* deadline.
- `clock` is `os.time` (whole seconds). The start reads `floor(t0)`, and the loops exit once `floor(now) ≥ floor(t0) + 25`. That happens at a real time between **t0 + 24 s and t0 + 25 s**, plus one `task.wait(0.1)`.
- **R381's ~26 s came from adding a second for rounding. Rounding actually makes the deadline earlier, so that number was wrong.** The two deadlines can differ by one second only if the clock ticks between the two reads, which takes microseconds, so it doesn't add real time.
- **What the deadline doesn't cover:** it only stops the wait loops. An `UpdateAsync` that's already in flight can't be interrupted, so a save still in flight at 25 s keeps running until it finishes or the server dies at 30 s. Either way the outcome is safe, because `UpdateAsync` is atomic: either the record and the released lock are written together, or nothing is written and the lock goes stale in ≤180 s (`LockStale`). Nothing is corrupted or duplicated. The only thing that can be lost is the settings changes since the last autosave (≤60 s).
- **ProfileStore runs its own `BindToClose`** for hero data, at the same time as ours (ProfileStore.luau 2208–2237). It has **no deadline**: it waits until all its save and load jobs finish, and Roblox stops it at 30 s. That's the vendor's normal behaviour, and its saves are atomic too.

**Recommendation: keep `CloseDeadline = 25` and treat 30 s as the hard limit, with a stated margin of ≥4.9 s** (25 + 0.1 s for the last wait step). Don't trim it. 25 s already leaves enough time for a final `UpdateAsync` (Roblox's calls usually finish in well under a second; slow ones take a few seconds). Write the target into the `SaveConfig` comment: "the callback returns by 25.1 s; Roblox's hard limit is 30 s; an in-flight UpdateAsync either commits atomically or leaves a lock that goes stale in 180 s".

**N4 (new, 🟡, small): unfinished closeAll saves aren't reported.** If `closeAll` gives up at the deadline, the sessions still saving have **no entry** in `results` (it stays `nil`), and `shutdown` only counts leftover `releasing` keys in `left`. A slow store at shutdown therefore logs nothing about them.
- **Fix, `SaveCore.closeAll`:** after the wait loop, mark every session without a result as `"failed"`, and return the pending count as a second value. In `SaveCore.shutdown`, set `left = pending + releasing count + loads in flight` (see N1) and log one line.
- **Fix, `SaveCore.call`:** no change. The first try still runs past the deadline (`attempt > 1` guard), which is right for a last save.

### S14: slow DataStore during shutdown (the test Jarvis asked for)
Use the `yieldingWorld` pattern, with a store that advances the fake clock by **D** seconds inside each `UpdateAsync`, applied only to the test threads.
| Case | Setup | Expected (after N4) | Before N4 |
|---|---|---|---|
| S14a | D = 4, 3 sessions in the close list, 1 leave save in flight | all 4 saved, locks cleared, `left = 0`, elapsed ≤ 25 + 0.1 | passes (this is a control) |
| S14b | D = 12, first try fails once (`failNext(1)`), backoff 1 s | saved by ~25 s, or reported as failed. **Never reported as "saved" without a write.** Elapsed ≤ 25.1 | passes on timing |
| S14c | D = 40 (hangs past the deadline), 2 sessions | `shutdown` returns at ≤ 25.1 s, both keys are `"failed"`, `left = 2`, one log line, the record and lock are unchanged (still that session's lock) | **fails:** `results` is `nil` for both keys and `left = 0` |
| S14d | after S14c, a second server loads the key | `"locked"` until `LockStale`, then a takeover. The data equals the last autosave | passes (documents the ≤180 s cost) |

## 2. N1: a load still running at shutdown, confirmed
Traced in `SettingsSave.onPlayerAdded` (54–73) and the `BindToClose` body (181–189):
1. A player joins. Line 62 waits for `releasing` for up to 10 s, then `SaveCore.load` (up to 20 s, `LoadDeadline`) **writes the lock in its first `UpdateAsync`**.
2. `BindToClose` fires while the load is running. The snapshot (`for _, s in sessions`) doesn't include this player, and `releasing` is empty, so `shutdown` can return as soon as `closeAll` is done.
3. The load returns. If the player is gone, line 68 calls `leave`, but `shutdown` may have stopped watching. If the player is still there, line 71 adds a session that nothing will ever release.
4. Result: the lock stays for up to **180 s**. A rejoin on a new server sees a fresh lock, retries until the 20 s `LoadDeadline`, gets `"locked"`, and then plays **read-only on defaults**. `publish` sends no saved values, so the tutorial may show again. Nothing is lost or duplicated. ✔ This matches R381.

**Hero data (ProfileStore) doesn't have this problem.** `StartSessionAsync` returns `nil` once `IsClosing` is set (ProfileStore.luau 1382), and ProfileStore's close waits on `ActiveProfileLoadJobs` (line 2233). Our own engine should copy that design.

### N1 patch spec
**File `src/server/Services/SettingsSave.luau`:**
- Add `local closing = false` and `local loadsInFlight = 0` next to `releasing` (line 33).
- `onPlayerAdded`, right after the `if not d` block: if `closing`, set `Save_State` to `"readonly"` and return. Don't start a load during shutdown.
- `loadsInFlight += 1` before the `releasing` wait (line 62). Also break out of that wait if `closing` turns true; in that case, decrement, set read-only and return.
- After `SaveCore.load` returns, change the condition on line 67 to `if closing or player.Parent == nil then`. Call `SaveCore.leave` through `task.spawn` so its `releasing` mark is set **before** the next line runs, then do `loadsInFlight -= 1` and return.
  - **Ordering rule:** the mark must exist before the count drops, so `shutdown` never sees both at zero in between. `task.spawn` runs `leave` up to its first yield, and `leave` sets the mark before it yields.
- On the normal path, `loadsInFlight -= 1` goes straight after `sessions[player] = s`, with no yield in between.
- `BindToClose`: set `closing = true` as the **first** line, before the snapshot, with no yield between the two. Pass `function() return loadsInFlight end` to `shutdown`.
- Autosave loop: `if closing then break end` at the top of each pass (tidiness only; `sessions` is empty by then).

**File `src/shared/Logic/SaveCore.luau`:**
- `SaveCore.shutdown(deps, sessions, releasing, inFlight: (() -> number)?)`: the wait loop continues while `next(releasing) ~= nil or (inFlight and inFlight() > 0)`, with the same single deadline. Add `inFlight()` to `left`.
- A load that finishes after `closing` is released with the **shutdown's** deadline, not its own fresh 20 s. Add an optional `untilAt` to `leave` → `save`, and have `SettingsSave` pass the close deadline, kept in a module local set in `BindToClose`.

**Tests:**
- **S15 (SaveCore.spec):** start a `load` on a test thread whose store yields 3 times. Call `shutdown(deps, {}, releasing, function() return inFlight end)` while it's in flight; the test thread finishes the load and then calls `leave`, the way `SettingsSave` will.
  - Expect `left = 0`, the key's lock is `nil`, and a second server's load gets `"ok"` with `waited == 0`.
  - **Before:** `shutdown` returns at once (empty list, empty `releasing`), and the lock is still that session's.
- **S16 (SaveCore.spec):** the same, but the load hangs (1e6 yields).
  - Expect `shutdown` to return by 25.1 s with `left = 1`.
  - **Before:** it returns with `left = 0`, so the stuck load is never reported.
- **S17 (runtime scenario, SettingsSave-level, mock mode):** call `onPlayerAdded` with a slow mock store, fire the BindToClose hook mid-load, and then let the load finish while the player is still in `Players`.
  - Expect no entry in `sessions`, `Save_State` = `"readonly"`, and the lock released.
  - **Before:** the session is added after the snapshot and the lock is kept.
  - The harness has no `BindToClose` (`pcall` on line 180), so expose the close body as `SettingsSave._closeForTest()` (or a `Hooks` table), the same way other services expose test hooks.

## 3. N2 and N3: the `releasing` boolean and the same-server rejoin
**N2, confirmed.** `releasing: { [string]: boolean }` (`SettingsSave.luau` 33, `SaveCore.leave` 274–279): two overlapping `leave` calls on one key clear the mark when the **first** one finishes, while the second is still writing.

**N3 (new, 🟡): this is how two leaves end up overlapping, and it can drop data by itself.**
- The load transform (`SaveCore.luau` 158) treats a lock as "someone else's" only when `lock.owner ~= deps.owner`. All sessions on one server share `owner = game.JobId`.
- So if a player leaves and rejoins **the same server**, and leave save A is still retrying after the 10 s wait on line 62 (a slow or failing store), the new load **takes the lock straight from A**. It also reads the record *without* A's changes.
- A's next retry finds `lock.session ~= s.session`, returns `"lost"` and writes nothing. **The settings changed in the first visit since the last autosave (≤60 s) are gone**, and the new session started from the older record.
- If the player leaves again while A is still retrying, leave B starts, and A's finish clears the boolean while B is still running. That's N2.
- How likely: it needs a same-server rejoin *and* a store that's been failing for more than 10 s. That's rare, and it only affects settings and the tutorial flag, never hero data.

### N2 patch spec
In `SaveCore.leave`, `releasing` becomes `{ [string]: number }`:
```luau
releasing[s.key] = (releasing[s.key] or 0) + 1
local ok, result = pcall(SaveCore.save, deps, s, true, untilAt)
local n = (releasing[s.key] or 1) - 1
releasing[s.key] = if n > 0 then n else nil
```
- Zero entries are removed, so `next(releasing)` still means "something is running", and the `while releasing[key]` loop on line 63 still works.
- `shutdown`'s `left` adds up the counts instead of counting keys.
- Change the types in `SettingsSave.luau` 33, the `shutdown` and `leave` signatures, and the test tables in `SaveCore.spec.luau` (396, 429, 443, 459). The existing `expect.truthy(releasing[s.key])` checks still pass.

### N3 patch spec
In `SettingsSave.onPlayerAdded`:
- Raise the wait on line 62 from 10 s to `SaveConfig.LoadDeadline + 1` (21 s). A leave save stops by its own 20 s deadline, plus at most one call in flight.
- If `releasing[key]` is **still** set after that, don't load with the lock. Call a new `SaveCore.peek(d, key)` (an `UpdateAsync` whose transform returns `nil`, so it reads without writing), publish its values, and set `canSave = false`, so the session is read-only this visit.
- Alternative that's smaller but slower to join: just wait for `releasing` to clear, with the 21 s cap, and accept a load after that.
- **Not** recommended: changing the owner check in the load transform. That check is what lets a same-server rejoin load at once when no leave save is running, and `LockStale` already covers other servers' crashes.

**Tests:**
- **S18:** with a counting `releasing`, start leave A and then leave B on the same key (both yielding), finish A, and check `releasing[key] == 1` and that `shutdown` waits for B. **Before:** `releasing[key] == nil` once A finishes, and `shutdown` returns with B still writing.
- **S19:** leave A is retrying (`failNext(3)`, backoff), and a same-owner load starts after 10 s of fake clock. Expect, after the N3 fix, that A's save lands (`tutorialDone = true` in the store) and the new session is read-only or loads A's data. **Before:** the store keeps the old record, A returns `"lost"`, and the change is gone.

## 4. Other checks against the real code (no change needed)
| Area | Code | Verdict |
|---|---|---|
| No double release at shutdown | `SettingsSave` 182–186 snapshots and then clears `sessions` with no yield. `onPlayerRemoving` clears `sessions[player]` before `leave` | 🟢 a session is in one list or the other, never both |
| Leave mark always cleared | `SaveCore.leave` pcalls `save` | 🟢 (test on spec line 453) |
| Autosave vs leave | `SaveCore.save` 200–205 waits on `s.busy`, then re-checks `released` | 🟢 no lost write, no write after release |
| Lost lock never overwritten | `save` transform 220–222 returns `nil` when the session doesn't match | 🟢 |
| Corrupt and future records | `SaveSchema.read` → `load` returns `nil` (no write) and sets `canSave = false` | 🟢 never downgraded or wiped |
| Client payloads | `receive` → rate limiter → `SaveSchema.sanitize`; `tutorialDone` only goes false → true | 🟢 |
| Y5 UserIds | `load` and `save` transforms return `userIds` | 🟢 |
| Y2 Studio isolation | both stores go through `SaveCore.storeName` (`DataService` 18–21, `SettingsSave` 125–127) | 🟢 |
| Hero data at shutdown | ProfileStore `IsClosing` blocks new sessions and waits on load and save jobs | 🟢 |
| `DataService` kick text | `OnSessionEnd` (145–148) kicks with "loaded on another server" on *any* session end, including ProfileStore's shutdown release | 🟡 cosmetic: players see a misleading message during "Shut down all servers". Kick only if `not ProfileStore.IsClosing and player.Parent == Players`. |

## 5. Y3: `Profile.sanitize`, confirmed (still a must-fix before the first new-hero update)
- `Profile.luau` 64–68 deletes any `Owned` id whose `HeroRegistry.byId[id] == nil`, and 72–74 resets `Equipped`.
- During a rolling update (old and new servers live at once), a player who unlocked a new hero on a new server and then joins an old one has that hero **deleted and saved back**. That's permanent loss of something they paid Shards (or later Robux) for.
- **Fix spec (same as the plan's ask):**
  - Keep unknown `Owned` keys that are strings set to `true`. Drop only wrong types.
  - Have game logic ignore unknown ids: picker and `setEquipped` already check `HeroRegistry`.
  - Cap `Owned` and `Skins` at 256 entries with keys ≤64 characters (CRD's caps).
  - Reset `Equipped` only in memory for the session (or leave it, since `setEquipped` validates it).
- **Test:** a profile with `Owned = { FutureHero = true }` keeps it after `sanitize`, and `Equipped = "FutureHero"` doesn't crash hero select.
- This isn't part of N1/N2, but it's the one save item that should block the next content update.

## Order of work (suggested)
1. **N2:** done on `save-nits` 36349d8. Merge it once CRD signs off.
2. **Y3**, before any update that adds a hero.
3. After launch: **N1** (S15–S17) and **N4** (S14c), which touch the same files and can ship together, then **N3** (S19).

S14a/b/d are controls that should pass today. None of this blocks the private-place save tests in the Save Safety Plan. Add S14–S19 to that plan's list once they're in code.
