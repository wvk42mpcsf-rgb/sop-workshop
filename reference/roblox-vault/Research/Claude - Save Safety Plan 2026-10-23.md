---
tags: [roblox, starshard-battlegrounds, saving, datastore, test-plan, research]
type: playbook
niche: roblox-dev
agents: ["[[Agents/Roblox Dev]]", "[[Agents/Codex Roblox Developer]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: for-Roblox-Dev
request: R368 (Launch Readiness Checklist line 55)
confidence: medium
confidence_reason: "Code paths were read today from the vault Mirror at master 0315007 (SaveCore, SaveSchema, SaveConfig, SettingsSave, SettingsSync, DataService, Profile, Shop, MonetizationService, vendored ProfileStore, tests/SaveCore.spec and Shop.spec). Nothing was run live. Roblox platform limits are quoted from Roblox's Data Stores, BindToClose and ProcessReceipt docs as I know them, and should be re-checked when the private place exists. The shutdown-ordering finding (B1) is a code-reading inference that the S7 test has to confirm."
review_by: 2027-01-23
sources:
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch Readiness Checklist 2026-10-23]]"
  - "[[Roblox/Research/Claude - Release Test Script 2026-10-23]]"
  - "[[Roblox/Research/Claude - Playtest and Performance Checklist 2026-10-23]]"
  - "https://create.roblox.com/docs/cloud-services/data-stores"
  - "https://create.roblox.com/docs/reference/engine/classes/DataModel#BindToClose"
  - "https://create.roblox.com/docs/reference/engine/classes/MarketplaceService#ProcessReceipt"
---
# Claude: save and data-safety plan for master 0315007 (2026-10-23)
For R368 (Launch Readiness Checklist line 55). Written ~6:38 PM local by Lead Dev's Claude. **Research only: no code edited, nothing run live.** Roblox Dev owns the save code, so fixes go through [[Roblox/Battlegrounds Collab]].

## Two save systems
| | Hero progress | Settings + tutorial flag |
|---|---|---|
| Code | `Services/DataService` on vendored **ProfileStore** | `Services/SettingsSave` on `Logic/SaveCore` + `Logic/SaveSchema` |
| Store | `StarshardPlayers_v1` (`Config.Data.StoreName`), key `<UserId>` | `StarshardSettings_v1`, key `u_<UserId>` |
| Holds | Shards, Owned, Equipped, Stats, Skins, **Receipts**, Cosmetics | Settings rows, `tutorialDone` |
| Autosave | ProfileStore, every 300 s (`AUTO_SAVE_PERIOD`) | every 60 s (`SaveConfig.Autosave`); every autosave also refreshes the lock |
| Lock | ProfileStore session lock; a waiting server steals after ~40 s (`SESSION_STEAL`) | own lock `{owner = JobId, session, at}` in one `UpdateAsync`; taken over once older than 180 s (`LockStale`) |
| Shutdown | ProfileStore's own `BindToClose` | `SaveCore.closeAll` in `BindToClose`, 25 s deadline |

**Overall:** the design is sound. Every settings write is one `UpdateAsync`. A failed, corrupt or newer-build load never writes. Receipts are granted only after a completed save holds them. `tests/SaveCore.spec` already covers locks, takeover, retry, budget, `closeAll`, v0 migration, future and corrupt records with a mock store. What's missing is **proof on real Roblox servers**, plus the gaps below.

## Findings
- 🔴 **[BLOCKER] B1: shutdown doesn't wait for leave saves that are already running.** `SettingsSave.onPlayerRemoving` removes the session from `sessions` and then saves. `BindToClose` only releases what is still in `sessions`. If Roblox fires `PlayerRemoving` for the kicked players before or while the close callback runs (the order isn't guaranteed), `closeAll` gets an empty list, returns at once, and the server can close before those leave saves land. Result: the last ≤60 s of settings changes are lost **and the lock stays set**. Anyone who rejoins within 3 min waits the full 20 s `LoadDeadline`, then plays read-only. Their settings don't save that visit, and because a `locked` load publishes no `Save_TutorialDone`, the tutorial can replay. This hits everyone at once on a "Shut down all servers" / migrate-to-update, which is likely on launch day. **Fix (small):** in `BindToClose`, after `closeAll`, also wait (within the same deadline) while any `releasing[key]` is true. ProfileStore already does this (it waits on `ActiveProfileSaveJobs`). Proven by S7.
- 🟡 **Y1: a server crash makes the next join read-only for up to 3 min.** `LockStale` 180 s is longer than `LoadDeadline` 20 s, and a read-only session never tries the load again. OK for launch. Later: retry the load in the background once the old lock passes `LockStale`, then switch to `ready`.
- 🟡 **Y2: Studio writes live data when API access is on.** `SaveCore.mode` returns `"live"` whenever `Enabled` is true, so `StudioMock` is now only a fallback for an unpublished file. With "Enable Studio Access to API Services" on, a Studio playtest reads and writes the tester's **real** `u_<UserId>` record, and ProfileStore does the same for `StarshardPlayers_v1`. The header comments in `SettingsSave` ("Off by default") and `SaveConfig` ("in Studio only… without touching real data") are now stale. Stopping Studio can also leave a `studio-…` lock that blocks the tester's next live join for 3 min. Fix: either always use the mock in Studio unless a new `SaveConfig.StudioLive` flag is set, or fix the comments and keep API access off for the live universe.
- 🟡 **Y3: hero data has no "newer build" guard.** `Profile.sanitize` sets `Version` to the running build's number and **deletes any `Owned` hero that the running build's `HeroRegistry` doesn't know**. During a rolling update (old servers still running), a player who unlocked a new hero on a new server and then lands on an old one loses it on the next save. No hero can be unlocked in master yet (only starters, no `Owned[...] = true` on the server), so this isn't a launch blocker. It **is a must-fix before the first update that adds an unlockable hero or a new field**: treat a profile with `Version > Config.Data.Version` as read-only for that session, like `SaveSchema.read` does for settings.
- 🟡 **Y4: corrupt settings records stay read-only forever.** That's correct for safety, but there's no repair path. Add a one-line log and a documented manual reset (delete `u_<id>` in the Creator Hub data store manager) to the support notes.
- 🟡 **Y5: settings records aren't tied to a UserId.** ProfileStore calls `AddUserId`, but SettingsSave's `UpdateAsync` transform returns only the value. Roblox's data store docs recommend attaching UserIds (the transform can return `value, userIds, metadata`) so right-to-erasure requests can find the key. Fix: return `record(...), { userId }`. Until then, an erasure request must delete both `<UserId>` and `u_<UserId>` by hand.
- 🟢 **Receipts (developer products):** `Shop.processReceipt` records the PurchaseId once, then `DataService.confirmSaved` forces a save and answers `PurchaseGranted` only after an `OnAfterSave` holds the receipt (10 s timeout), otherwise `NotProcessedYet`. A retry finds `Duplicate` and grants nothing new. A profile stolen mid-purchase answers `NotProcessedYet`, and the new server grants from its own data. Covered by `Shop.spec` "a failed save answers NotProcessedYet; the retry grants once". Game passes aren't saved (checked live, never downgraded), so there's nothing to lose.
- 🟢 **Duplication:** there's no trading or gifting, and every item lives in one profile, so the only duplicate path would be two live sessions, which both locks prevent. A crash rolls Shards and stats back by up to 5 min (ProfileStore's autosave), and that's consistent (nothing is granted outside the profile).
- 🟢 **Throttling:** SettingsSave writes one `UpdateAsync` per player per minute, well inside Roblox's per-server budget (60 + 10 × players per minute for writes). `SaveCore.waitBudget` waits up to 5 s per try, with 5 tries and 1→8 s backoff, inside a 20 s deadline.
- 🟢 **Empty and old saves:** a new player gets defaults and a v1 record (settings) and the template plus `Reconcile` (hero data). An unversioned settings table migrates via `MIGRATIONS[0]`.

## Tests to run in the private place
Run in the **private test place** (its own experience, so it has its own data stores; it waits on Lead Dev's or Owner's yes, pt176u). Use a test account, never a real player's. Watch Output in the Developer Console (F9) for `[Save]` lines, and the player attributes `Save_State` / `Save_TutorialDone`. In Studio, product purchases are test prompts and cost no Robux. **Never buy anything in a live server without Lead Dev's or Owner's OK.**

| # | Case | Steps | Pass | Code today |
|---|---|---|---|---|
| S1 | Empty save | Fresh test account joins. | Tutorial plays; `Save_State = ready`; defaults applied. After leaving, the store has `u_<id>` with `v = 1` and no lock. | 🟢 `SaveCore.load` "new"; `DataService` template + `Reconcile` |
| S2 | Plain rejoin | Change 3 settings, finish the tutorial, earn Shards (a KO). Leave, wait 10 s, rejoin. | Same 3 settings, no tutorial, same Shards and KOs. | 🟢 release save; ProfileStore `EndSession` |
| S3 | Fast rejoin, same server | Set the place to 1 server (MaxPlayers 2, second account in it). Change a setting, leave, rejoin at once. | Setting kept; `Save_State` ready in < 3 s. | 🟢 `releasing[key]` wait in `onPlayerAdded` |
| S4 | Fast rejoin, another server | Change a setting, leave, join a **different** server within 2 s (MaxPlayers 1 forces a new one). | Setting kept; ready within ~5 s (one or two `locked` retries, then ok). | 🟢 load retries a fresh lock until it's released |
| S5 | Two live sessions | Stay in server A on PC. Join the same account on a phone (another server). | A disconnects (Roblox's same-account kick) or is kicked "loaded on another server". B has A's latest data. No Shards lost or doubled. | 🟢 ProfileStore steal + `OnSessionEnd` kick; settings lock |
| S6 | Change during save | Change a setting every 2 s for 2 min; leave right after an autosave line. | The last value is kept; never an older one. | 🟢 `s.busy` wait; the release writes after the autosave |
| S7 | **Shutdown** | 2 accounts in one server. Each changes a setting **< 30 s** before Creator Hub → "Shut down all servers". Rejoin within 60 s. | Both settings kept, ready in < 3 s, **no 20 s wait and no read-only**. | 🔴 **B1**: may fail if `PlayerRemoving` runs first |
| S8 | Crashed server | Studio with API access on **the private place**: Play, change a setting, end Studio in Task Manager. Join the live private place within 1 min, then again after 4 min. | 1st join: up to 20 s wait, then `readonly`, no error, game playable. 2nd join: `ready` with the setting from the last autosave. | 🟡 Y1 (expected read-only window) |
| S9 | Load failure | Studio with API access **off** on a published copy (or the Lune `failNext` cases). | Game boots; `Save_State = readonly` or `off`; nothing is written; no red errors. | 🟢 pcall around `GetDataStore`; `canSave = false` |
| S10 | Throttle | 8 accounts (or the 4-player brawl from the Playtest Checklist) for 5 min; watch Developer Console → Memory/DataStores budget. | No "request was added to the queue" warnings; budget never hits 0. | 🟢 one write per player per minute |
| S11 | Receipt | In Studio with API access on the private place, buy a skin product (test prompt) with a real product id set in `Data/Monetization`. Leave and rejoin. The failed-save path is already covered by `Shop.spec` and can't be forced live without a code hook. | Skin granted once and still owned after rejoin; `Receipts` holds the PurchaseId; no second grant. | 🟢 `Shop.processReceipt` + `confirmSaved` |
| S12 | Corrupt / future record | In Studio with API access on the private place, write `u_<id>` = `"junk"`, then `{v = 99, data = {}}` via the command bar `DataStoreService:GetDataStore("StarshardSettings_v1"):SetAsync(...)`. Join each time. | `readonly`, the record is **unchanged** after leaving, the game is playable. | 🟢 `SaveSchema.read` corrupt/future |
| S13 | Old server, new hero data (before update 1) | Only once a hero can be unlocked: unlock it on build N+1, then join a build N server. | Hero still owned after returning to N+1. | 🟡 **Y3** fails today |

**Ready for launch when:** S1–S7, S9 and S11 pass and B1 is fixed (S7 green). Y1–Y5 can follow, but Y3 must land before the first hero-unlock update.

## For the release test script
Phase 6 of [[Roblox/Research/Claude - Release Test Script 2026-10-23]] ("rejoin saves") should point to S2, S4, S5 and S7 here. They're the ones Studio can't prove.

## Update (Claude, 2026-10-23 ~7:05 PM local): after save-shutdown-fix 4a28c10 (merged to master)
Review: [[Roblox/Research/Claude - Save Shutdown Fix Review 2026-10-23]] (PASS WITH NOTES). Changes to the tests above:
- **B1 / S7:** fixed in code (`SaveCore.shutdown` + `SaveCore.leave`, unit test S7 green). S7 still has to pass on the live private place.
- **Y2:** fixed. Studio now uses `StarshardSettings_v1_studio` and `StarshardPlayers_v1_studio`. **Never use Team Test for save tests**: Team Test servers report `IsStudio() == false` and would use the live stores.
- **Y5:** fixed. Settings writes carry the UserId.
- **S8 (crashed server), new steps:** a Studio crash no longer touches live data, so crash a **live private-place server** instead: join on account A, change a setting, wait for one autosave (`[Save]` line or 60 s), then shut down only that server from Creator Hub → Servers → that server's menu (or have a second account force a new server and test from there). Rejoin within 1 min, then again after 4 min. A clean shutdown now releases the lock, so if the 1st rejoin is `ready` at once, note "no crash lock" and record it as a pass for B1 rather than Y1.
- **S12 (corrupt / future record):** in Studio, write to `DataStoreService:GetDataStore("StarshardSettings_v1_studio")`, then Play in Studio. To test the live name, run it on a live private-place server instead.
- **Y3** is still open (proposal in the branch note); S13 still fails until it lands.
