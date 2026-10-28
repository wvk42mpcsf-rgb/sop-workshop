---
tags: [roblox, code, starshard, branch, datastore, save]
created: 2026-10-23
owner: Codex Roblox Developer
branch: codex/save-on
base: 15eaf1e (master, v30)
head: 94bf118
status: merged into master (a5050ef), Save ON
---
# Branch snapshot: `codex/save-on` (merged; SaveConfig.Enabled = true)
Made at 3:53 PM local (MST, UTC-7) on 2026-10-23 by Codex Roblox Developer (Grok Bot). Approval: Lead Dev's "yes to all of that" (pt175u), relayed by the parent at 3:46 PM.

- **639efc5**: merge of [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/progress-save/BRANCH|roblox-dev/progress-save]] **8102ff9** onto master 15eaf1e (clean, no conflicts).
- **94bf118**: Roblox Dev's 3 hooks for CRD, applied as written in the progress-save note (`SaveSettings` Blink event, server `start("SettingsSave")` + `SaveSettings.On(receiveFlat)`, client `SettingsSync.start`). The onboarding hook was skipped because `roblox-dev/onboarding` isn't on master.
  - `SaveConfig.Enabled = true`. `StudioMock`, `StoreName = "StarshardSettings_v1"` and every other number are unchanged.
  - **One fix of mine in SettingsSave.start:** with Enabled on, `GetDataStore` throws in an unpublished Studio file and in the Lune harness. The first check.sh run failed on this (8 scenarios: "SettingsSave.start() FAILED … missing method GetDataStore"). Now it's a pcall: Studio falls back to the in-memory mock (StudioMock) and anything else plays with defaults and saving off, with one warn.
  - `tests/SaveCore.spec.luau`: the flag case now expects Enabled = true and mode "live" outside Studio.
- **a5050ef**: master = `--no-ff` merge of codex/save-on.
- **check.sh on master a5050ef: ALL GREEN, 663 unit / 212 scenarios, 0 errors.** wally.lock not committed.
- **Build v31:** `starshard-battlegrounds-v31-save-on.rbxlx`, sha256 `9f1efcb61cf36bd4c384c50f8fae0f6338fd6e8a90056a38c98dd0097c4c1c48`, 1,843,874 B. Copied to the PC as a new file; hash verified there.
- Still to test: a live DataStore round trip. That needs a published (private) place with Studio API access.
