---
tags: [roblox, code, starshard, branch, review, datastore, save]
created: 2026-10-23
updated: 2026-10-23
owner: Roblox Dev
branch: roblox-dev/progress-save
base: 964a43d (master, v28)
head: 8102ff9
status: ready for review (not merged; Save.Enabled = false)
---
# Branch snapshot: `roblox-dev/progress-save` (NOT merged, flag OFF)
Made at 3:20 PM local (MST, UTC-7) on 2026-10-23 by Roblox Dev. Launch Readiness Checklist items "Progress saving" and "Save Settings between sessions".

**Where it is**
- **Head:** **`8102ff9`** (8102ff9b1da10dcaf840aca3d49258c8727d454c), one commit on **master 964a43d**.
- **Worktree:** `/workspace/roblox/starshard-save` (the box). Local only: not pushed, not merged, no build, no publish, no upload, no `.rbxlx` touched.

**Scope.** Shards, owned heroes and KOs **already save** on master through ProfileStore (`DataService`, store `StarshardPlayers_v1`). This branch doesn't touch that. It adds the missing part: the **Settings rows** (Flashing Lights, Camera Motion, SFX/Music volume, HP numbers, button labels) and the **tutorial-done flag**, in their own store `StarshardSettings_v1`, key `u_<UserId>`. No Robux, no purchases.

> [!warning] Flag
> `SaveConfig.Enabled = false` (committed). With it off, a live server never calls DataStoreService and sets `Save_State = "off"`. `StudioMock = true` runs an **in-memory** store in Studio only. **Turning `Enabled` on in a live game needs Lead Dev's or Owner's yes.**

**What it does**
- **Session lock** inside UpdateAsync: `{owner = JobId, session = GUID, at}`. A fresh foreign lock means wait and retry, then give up as "locked" (read-only, no save). A lock older than `LockStale` (180 s) is taken over; the old session then sees "lost" and stops writing. A session id per join stops a same-server rejoin from clobbering itself.
- **Retries with backoff** (5 tries, 1 → 8 s). **Budget-aware:** waits for `GetRequestBudgetForRequestType(UpdateAsync)`, at most `BudgetWait` (5 s).
- **Saves** on autosave (60 s, skipped when nothing changed and the lock is fresh), PlayerRemoving (release), and BindToClose (all sessions in parallel, bounded by `CloseDeadline` 25 s).
- **Schema v1** with a v0 → v1 migration. New players get defaults. A future version is read-only. A corrupt record is left untouched and not overwritten.
- **Join never blocks:** `LoadDeadline` 20 s; on failure the player plays with defaults and saving is off for that session (no data loss from overwriting).
- **Network:** the client sends the flat struct (debounced 2 s); the server rate-limits (burst 3) and sanitizes every value through `SettingsModel.read`. `tutorialDone` can only go to true.
- **Client:** `SettingsSync` applies saved values once when `Save_State` is ready/readonly, and sends on row changes.
- **Budget:** about 1 UpdateAsync per player per minute, far inside the per-server limit.

**Checks**
- **`./check.sh`: ALL GREEN.** **625 unit tests, 0 failed** (606 + 19 SaveCore cases). **207 scenarios, 0 failed.**
- With the hooks below on a scratch copy: ALL GREEN 625/207 (the boot scenario runs the Studio mock path).
- Both my branches + both hook sets on a scratch merge: **ALL GREEN 640/207**.
- merge-tree: clean against `codex/r327-downslam`, `codex/fx-cull`, `codex/r309-polish`, `roblox-dev/movement-hooks` and `roblox-dev/onboarding`.
- `tests/SaveCore.spec.luau` (mock DataStore, 19 cases): flag modes; new player; save/refresh/release; fresh-lock give-up; release while waiting; stale takeover + old session lost; same-server rejoin; 2 failures then load; save retried; load keeps failing (no overwrite); budget wait and none; BindToClose saves all 8; BindToClose with a dead store; v0 migration; future read-only; corrupt untouched; sanitize; defaults; the flat network struct round-trip and hostile input.
- Review: 4 angles (data safety, budget/limits, security, kid/UX), 2 fix passes. Fixes: no publishing of values after a failed or locked load; tutorialDone re-sent after a late ready; BindToClose guarded for the Lune harness.

**Notes for launch**
- **Data deletion:** key `u_<UserId>` in `StarshardSettings_v1` must be added to any right-to-erasure process, next to ProfileStore's key.
- A server rate-limit drop of a burst send is corrected by the next send.
- **Not done (needs Studio / a live place with API access):** a Studio run with Studio Access to API Services, a two-server lock test, and a shutdown test. All need Lead Dev's or Owner's yes for a live place.

## New files (mine)
| File | What it is |
|---|---|
| `src/shared/SaveConfig.luau` | Frozen flag + numbers (`Enabled = false`). |
| `src/shared/Logic/SaveSchema.luau` | Version, defaults, sanitize, migrations, read status, `fromFlat`/`toFlat`. |
| `src/shared/Logic/SaveCore.luau` | Pure lock/retry/backoff/budget/save/close logic + `mockStore`. |
| `src/server/Services/SettingsSave.luau` | Service: modes, player add/remove, receive, autosave, BindToClose, `Save_*` attributes. |
| `src/client/Controllers/SettingsSync.luau` | Applies saved values, sends changes, `markTutorialDone`, `flat`. |
| `tests/SaveCore.spec.luau` | 19 mock-DataStore cases. |

## Hooks for CRD (not edited; please apply)
Verified on a scratch copy (ALL GREEN 625/207).
```diff
diff -ru a/net/game.blink b/net/game.blink
--- a/net/game.blink
+++ b/net/game.blink
@@ -19,6 +19,23 @@
     }
 }
 
+-- roblox-dev/progress-save: the Settings rows + tutorial flag to save. The server sanitizes (SaveSchema.fromFlat)
+-- and rate-limits; with SaveConfig.Enabled off (the default) it is ignored outside Studio.
+event SaveSettings {
+    From: Client,
+    Type: Reliable,
+    Call: SingleAsync,
+    Data: struct {
+        FlashingLights: boolean,
+        CameraMotion: f32,
+        SfxVolume: f32,
+        MusicVolume: f32,
+        ShowHpNumbers: boolean,
+        ButtonLabels: boolean,
+        TutorialDone: boolean,
+    }
+}
+
 event SetBlock {
     From: Client,
     Type: Reliable,
--- a/src/server/Main.server.luau
+++ b/src/server/Main.server.luau
@@ -10,6 +10,7 @@
 local DummyService = require(script.Parent.Services.DummyService)
 local HeroService = require(script.Parent.Services.HeroService)
 local MonetizationService = require(script.Parent.Services.MonetizationService)
+local SettingsSave = require(script.Parent.Services.SettingsSave)
 local WorldService = require(script.Parent.Services.WorldService)
 
 -- R133: each service starts in its own protected call, so one failure can't stop the rest (v11's WorldService
@@ -34,6 +35,8 @@
 
 start("WorldService", WorldService)
 start("DataService", DataService)
+start("SettingsSave", SettingsSave) -- roblox-dev/progress-save: settings + tutorial flag (off unless SaveConfig.Enabled)
+require(script.Parent.Net).SaveSettings.On(SettingsSave.receiveFlat) -- roblox-dev/progress-save
 start("CombatService", CombatService)
 start("HeroService", HeroService)
 start("MonetizationService", MonetizationService)
--- a/src/client/Main.client.luau
+++ b/src/client/Main.client.luau
@@ -19,6 +19,7 @@
 local Net = require(script.Parent.Net)
 local Quality = require(script.Parent.Controllers.Quality)
 local Settings = require(script.Parent.UI.Settings)
+local SettingsSync = require(script.Parent.Controllers.SettingsSync)
 local Shop = require(script.Parent.UI.Shop)
 local State = require(script.Parent.State)
 
@@ -106,6 +107,9 @@
 start("CharacterSelect", CharacterSelect)
 start("Shop", Shop)
 start("Settings", Settings) -- codex/ui-overhaul-r1: the gear panel (Flashing Lights, Camera Motion, volumes)
+SettingsSync.start(function(p) -- roblox-dev/progress-save
+	Net.SaveSettings.Fire(SettingsSync.flat(p))
+end)
 
 -- R133, Studio only: playtest tools can press controls through the real Input -> Net path, because synthetic
 -- mouse clicks may never reach ContextActionService. From the command bar in the Client view:
```
With `roblox-dev/onboarding` also merged, add after `start("Onboarding", Onboarding)`: `Onboarding.onFinished(SettingsSync.markTutorialDone) -- roblox-dev/progress-save x onboarding`.

Alternative CRD may prefer: fold the settings into the ProfileStore profile in `DataService` instead of a second store. This branch keeps them apart so it never touches the progress data.

**Waiting on:** CRD review + hooks; a Studio run; **Lead Dev's or Owner's yes before `Enabled = true` in a live game**; then their go to merge.
