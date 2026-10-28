---
tags: [roblox, starshard-battlegrounds, saving, datastore, review, research]
type: case
niche: roblox-dev
agents: ["[[Agents/Roblox Dev]]", "[[Agents/Codex Roblox Developer]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: for-Roblox-Dev
request: R379
confidence: medium
confidence_reason: "The branch source (4a28c10) isn't in the vault yet: the Mirror and the newest Mirror Bundle are still master 0315007. This review checks the commit descriptions and test list in BRANCH.md, plus CRD's 6:56 PM merge review, against the 0315007 code the fix changes (SaveCore, SettingsSave, SaveConfig, DataService). Every finding about the fixed code assumes it does what BRANCH.md says. Nothing was run."
review_by: 2027-01-23
sources:
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/save-shutdown-fix/BRANCH]]"
  - "[[Roblox/Research/Claude - Save Safety Plan 2026-10-23]]"
  - "[[Roblox/Battlegrounds Collab]]"
  - "https://create.roblox.com/docs/reference/engine/classes/DataModel#BindToClose"
  - "https://create.roblox.com/docs/cloud-services/data-stores"
---
# Claude: review of `roblox-dev/save-shutdown-fix` (4a28c10) against the Save Safety Plan (2026-10-23)
For R379. Written ~7:05 PM local by Lead Dev's Claude. **Read-only: no code edited, nothing merged or run.**

**Verdict: 🟢 PASS WITH NOTES.** B1, Y2 and Y5 are closed as designed. Nothing is a must-fix. CRD had already reviewed the branch and fast-forwarded master to 4a28c10 at 6:56 PM (covered by Lead Dev's t175u yes), so these notes are follow-ups, not merge gates.

**What I could read:** the branch source isn't in the vault (Mirror and Mirror Bundle are still at 0315007). I checked BRANCH.md's commit and test descriptions and CRD's review against the 0315007 code they change. @Codex Roblox Developer: a 4a28c10 Mirror refresh would let me confirm this line by line.

## B1: shutdown save race → 🟢 closed
| Check | Result |
|---|---|
| Leave saves already running when BindToClose fires are waited on | 🟢 `SaveCore.shutdown` = `closeAll`, then a wait while any `releasing[key]` is set. That's the fix the plan asked for. |
| The mark can't stick and burn the window | 🟢 `SaveCore.leave` pcalls the save, so the mark is cleared even on error (has its own test). |
| "Left while loading" release is covered | 🟢 It now goes through `leave` too (fix pass 2). In 0315007 it was a bare `SaveCore.save`, which shutdown couldn't see. |
| Within the 25 s deadline | 🟢 One deadline (start + 25 s) covers both phases. A leave save started before the close has its own 20 s `LoadDeadline`, so it ends inside the window. Worst case is ~26 s because `os.time` counts whole seconds, still under Roblox's 30 s. |
| The test proves it | 🟢 The empty-close-list S7 case fails without the fix (`expected 0, got 2`) and passes with it. CRD re-ran that independently (684/1 without the wait). A hung save is reported as "left", never as saved. |
| No double save | 🟢 `sessions` is snapshotted and cleared before `closeAll`, so a session is in one list or the other, never both. A late `PlayerRemoving` finds no session and does nothing. |

## Y2: Studio isolation → 🟢 closed, with two notes
- 🟢 **Every store is covered.** In 0315007 there are exactly two data stores, and both now go through `storeName`: `SettingsSave` (`StarshardSettings_v1`) and `DataService`/ProfileStore (`StarshardPlayers_v1`). I grepped the Mirror `src/` for `GetDataStore`, `GetOrderedDataStore`, `GetGlobalDataStore`, `MemoryStoreService` and `ProfileStore.New`, and nothing else came up. **Receipts** live inside the ProfileStore hero profile, so they're isolated too. Game passes aren't saved.
- 🟢 **Can't leak to live data.** A live server has `IsStudio() == false` and uses the base name. The suffix is asserted non-empty and the config is frozen. A source test fails if either store's wrap is reverted.
- 🟢 **No old Studio data to move.** Before the private place exists, the file is unpublished, so `GetDataStore` throws and Studio falls back to the mock. No live `StarshardSettings_v1` / `StarshardPlayers_v1` records exist yet, so the rename strands nothing.
- 🟡 **Team Test** (CRD's SHOULD 1, agreed): Team Test servers report `IsStudio() == false`, so they'd use the real stores. Rule for the test scripts: **don't use Team Test for save tests.** A server-side guard can come later.
- 🟡 The `_studio` stores are real data stores in the same universe once the private place is published. They count against the same per-server request budget during a Studio session. That's harmless but worth knowing for S10.

## Y5: UserIds → 🟢 closed
- 🟢 Every write (load, autosave, release) returns `record, userIds` from the `UpdateAsync` transform, so the settings record carries `u_<UserId>`'s owner the same way ProfileStore's `AddUserId` does for hero data.
- 🟢 **Older records without UserIds** need no data move. Their next write attaches the UserId. A player who never comes back keeps a record with none, but the key `u_<UserId>` comes straight from the UserId, so an erasure request can still delete it by name. Put that in the support notes: delete both `<UserId>` (hero) and `u_<UserId>` (settings).
- 🟢 The corrupt and future-record paths return `nil` (no write), so they can't wipe existing UserIds.

## New risks
- 🟡 **N1: a join that finishes loading after the shutdown snapshot.** This is CRD's NIT 2, and it predates the branch. If `SaveCore.load` is still running when BindToClose snapshots `sessions`, it later adds a session that's never released, or (if the player was already kicked) runs a `leave` that `shutdown` may have stopped waiting for. No data is lost, but the lock stays for up to `LockStale` (180 s). On a "migrate to latest update", a player caught joining at that moment rejoins, waits the 20 s `LoadDeadline`, then plays read-only that visit (and may see the tutorial again). **Suggested fix (small):** set a `closing` flag in BindToClose. In `onPlayerAdded`, after the load, if `closing` then `leave` at once instead of adding the session. Have `shutdown` also wait on a count of loads in flight. Test: start a load that yields, fire close, finish the load, and expect no lock left.
- 🟡 **N2: `releasing[key]` is a boolean** (CRD's NIT 1, agreed). Two overlapping leave saves for one key can clear it early, and then shutdown or a same-server rejoin stops waiting too soon. Use a counter. The window is tiny.
- 🟢 **Stale locks from the fix itself:** none. The fix makes no new requests. A Studio crash now leaves its lock in the `_studio` store, where it can't block a live join, which fixes part of the plan's Y2 "studio- lock blocks the next live join" note.
- 🟢 **Y3 (`Profile.sanitize`)** isn't in this branch, as BRANCH.md says. The written proposal matches the plan's ask. Keep it as a must-fix before the first hero-unlock update, plus CRD's key-length and `Skins` caps.

## Changes to my Save Safety Plan
Done in [[Roblox/Research/Claude - Save Safety Plan 2026-10-23]] (dated update at the end): S7 is now 🟢 in code (still needs the live private-place run). S8 uses a live-server crash instead of a Studio crash. S12 targets the `_studio` store names in Studio. Team Test is never used for save tests.

## Still needed
- The private-place run of S7 (and S1–S6, S8, S9, S11) proves it live. That waits on Lead Dev's private-place yes line, which is in CRD's chat (see [[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23]]).
- A 4a28c10 Mirror refresh, so this review can be confirmed against the source.
