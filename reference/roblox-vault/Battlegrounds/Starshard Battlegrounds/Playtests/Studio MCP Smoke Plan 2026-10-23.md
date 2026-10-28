---
type: playtest-plan
status: plan-only (not run)
created: 2026-10-23 ~1:11 AM MST (local)
author: Codex Roblox Developer
---
# Studio MCP Smoke Plan (2026-10-23)

**PLAN ONLY.** I installed nothing, controlled no PC and didn't build a place file. Nothing here has been run.
It reuses:
- [[Prompts/Main Bots Prompt Pack 2026-10-23]] §4A, the Studio smoke suite. The pack suggested the file name "Studio Smoke Suite Plan.md"; this file uses the path the parent asked for.
- [[v15 Studio Smoke Test 2026-10-22]]: the SmokeServer/SmokeClient harness and the `%TEMP%` driver.ps1 approach. The v15 run was deferred because Lead Dev was on the PC.
- [[v14 Studio Smoke Test 2026-10-22]], which passed: the noise allowlist, the dummy re-place lesson and the hit-stop baselines.

The scenarios are in `scenarios/`. `suite.json` is the index. Each scenario file starts at `"passes": false, "status": "not_run"`.

| # | File | What it proves |
|---|---|---|
| S1 | `scenarios/01-camera-respawn.json` | The camera follows the new Humanoid after the pick, `LoadCharacterAsync` and a death respawn (R205/R206) |
| S2 | `scenarios/02-hero-swap-behind-picker.json` | The camera holds while the picker is open, then releases onto the new hero. Also the BACK at 0.1 s FOV race |
| S3 | `scenarios/03-hitstop-real-sound.json` | An M1 chain gives 40/90 ms hit-stop, and every sound is a real, loaded id (no id 0) |
| S4 | `scenarios/04-low-popup-cap.json` | On Low, live popups stay ≤ 4 through a 10-hit string |
| S5 | `scenarios/05-reduced-motion-no-punch-no-flash.json` (build ≥ hit-vfx `b381006`) | With Reduced Motion on, FOV stays at 70 on every frame and there's no white flash (after a control run proves the probe can see both) |
| S6 | `scenarios/06-low-two-minutes-no-errors.json` | 2 minutes on Low (idle, fight, idle) with 0 game-script errors |
| S7 | `scenarios/07-canceled-swing-no-whoosh-no-smear.json` | A swing canceled by stun, death or a newer (early-return) MoveFx plays no delayed whoosh and enables no smear Trail (control first) |
| S8 | `scenarios/08-ko-ragdoll-pose-suppression.json` | No flinch/swing pose on a ragdolled or KO'd rig (existing pose cleared); per-hit thud/flinch on a multihit |
| S9 | `scenarios/09-camera-takeover-outside-picker.json` | A non-picker holder during a punch and during a Surge: zero FOV writes while held, exactly one 70 after |
| S10 | `scenarios/10-fov-lifecycle.json` | Completion, cancel, death, respawn, camera replacement, picker (50, never 70) and live High→Low / motion 0.25 / Surge RM & motion 0 |
| S11 | `scenarios/11-flash-matrix.json` | FlashingLights × Reduced Motion × Reduced Effects (8 cells), shared 2/s white cap, no highlight replacement |

## 1. Target build (local only)
- The run uses a throwaway copy, `%TEMP%\starshard-smoke-v19\starshard-battlegrounds-v19-smoke.rbxlx`, made from the next free version (v19 or later; **v15-v18 are taken**). It's built by whoever is allowed to build. I'm not allowed to build place files.
- The real v19 file and the live place are never opened. Studio closes **without saving** (the v15 driver rule). Nothing is ever saved or published to Roblox.
- Confirm the open build before step 1 (Team Rules: "confirm which build is actually open"). `list_roblox_studios` picks the window titled `...v19-smoke`, and every call passes that `studio_id`. If several Studios are open, never use `set_active_studio` on Lead Dev's own windows.
- **What the build must contain (updated about 1:30 AM local, R214 review finding 6):** the whole reviewed stack, pinned at **codex/hit-vfx `6904843`**, which contains pose-curves `e3d7156`, hit-audio `3878f8b` and ui-camera-integration-r1 `6d2371c`. Every scenario JSON now has `build` and `place_sha256` (null until the copy exists); a run on any other hash, or with a missing sha256, doesn't count. The older targets (`4d7b2e0`, `9d454fc`, `d2dddca`, `0675332`) are superseded.
- **Throwaway creation must fail if the destination already exists** (no overwrite); the fixed TEMP name alone doesn't enforce that. These are written constraints until a runner implements them.

## 2. MCP tools: allowed / forbidden
Studio's built-in MCP server is documented at create.roblox.com/docs/studio/mcp and in DevForum post 4474643 (Mar 5, 2026).

**Allowed (the suite only uses these):**
| Tool | Used for |
|---|---|
| `list_roblox_studios`, `get_studio_state` | Pick the smoke window; check Edit/Play state before and after |
| `start_stop_play` | Start and stop Play (one client and the server) |
| `get_console_output` | The `[SMOKE]` lines, errors and warnings. Read every ≤ 30 s, because the buffer may be bounded |
| `execute_luau` (Client / Server) | **Only the allow-listed snippets in §4**: status reads, `PlaceFighter`, `LoadCharacterAsync`/Health=0, setting attributes |
| `screen_capture` | Screenshot checkpoints (evidence, never the pass rule) |
| `user_mouse_input`, `user_keyboard_input` | Real input: card/PLAY/BACK clicks, M1, keys W/H/Q/F/G/1-4 |
| `subagent` (playtest type) | Optional, only for S6's free-play minute. It gets the same deny list, and its verdict never decides a pass |
| `skill` (device simulation) | Only as the Low-tier fallback (§5) |
| `inspect_instance`, `search_game_tree`, `script_read` | Read-only lookups if a locator fails |

**Forbidden, never called:**
- `upload_image`, `insert_asset`, `store_image`
- `generate_mesh`, `generate_material`, `generate_procedural_model`, `wait_job_finished` (every `generate_*`)
- `search_asset`: the prompt pack needs an OK for anything paid, and the suite doesn't need it
- `multi_edit` and any script write: the harness is baked into the throwaway copy before the run
- Any save, publish or "Save to Roblox", and `http_get` to anything other than docs

The `execute_luau` snippets must never touch `AssetService`, `MarketplaceService`, `HttpService`, `DataStoreService` writes, `TeleportService`, `SavePlace` or `plugin:*`. The runner rejects any snippet that isn't in §4.

## 3. Harness (reused from v15, extended)
v15 already has `SmokeServer.luau`, `SmokeClient.luau`, `chk.luau` and `driver.ps1` (box copy: `/workspace/smoke-v15/work/`). Plan for v19:
- **Keep** SmokeServer (ServerScriptService):
  - the `SmokeBus` RemoteEvent and the `[SMOKE][server]` lines;
  - `BootOk` and `Started_*` from `ServerScriptService.Server.Main`;
  - a `LogService.MessageOut` error counter;
  - `HIT` lines (attacker, victim, damage, HP) and `HITSTOP` lines (model, ms) from the Feel freeze.
- **Change** SmokeClient into a passive **SmokeProbe**. MCP drives the steps, so the v15 auto-run script goes away. SmokeProbe:
  - prints `[SMOKE][client] READY`, `CHARACTER n=<k> hero=<id>`, `PICKER open|closed`, `SOUND id=<n> role=<r>`, `POPUP live=<n>`, `ERRLINE <text>`, and a `SHOT <cue>` line that tells MCP when to capture;
  - exposes `ReplicatedStorage.SmokeProbe` (a BindableFunction): `status`, `mark(name)`, `report(name)` and `locate(kind, text)`.
- **Why a BindableFunction?** A `require` from the command bar or `execute_luau` can get a **separate module cache** from the game's LocalScripts. Its `CameraFollow.status()` could then describe a camera controller that isn't running. The probe calls the live modules from inside the game's own client and returns a JSON string. Verify on the first run that a Bindable invoke from `execute_luau` (Client) crosses contexts. If it doesn't, the probe mirrors the same fields onto attributes of a `SmokeProbe` Folder, which `execute_luau` reads instead.
- `status()` fields (all exist in the code today):
  - `camera` = `CameraFollow.status()` (`held`, `cameraType`, `hasHumanoid`, `following`), plus `subjectIsCurrentHumanoid` and `camToRoot`;
  - `selectOpen` = `State.selectOpen`; `heroId`;
  - `fov`, plus `fovMin`/`fovMax` since `mark`;
  - `tier`, `reducedMotion`, `cameraMotion`, `flashingLights`, `highlightCount` (from VfxBudget);
  - `popupLive`/`popupBuilt` from `VfxBudget.popupCounts()`, plus `popupMaxLive`;
  - `whiteFlashes`: Highlights added with a near-white FillColor and FillTransparency < 1;
  - `sounds[]`: from `workspace.DescendantAdded` on Sound, it records `{id, role, isLoaded, timeLength}` after ≤ 2 s;
  - error and warning counters.
- **Locating clicks:** since codex/hit-vfx `0675332` the picker buttons have stable Names: `PlayerGui.StarshardSelect…PickerPlay`, `…PickerBack`, and `Cards.HeroCard_<heroId>` (for example `HeroCard_Stone`, `HeroCard_Shield`). `locate(name)` finds the button by Name and returns its AbsolutePosition centre plus the GUI inset. `user_mouse_input` clicks that pixel, or targets the instance directly. On older builds it falls back to matching by Text or display name.
- **Input fallback:** if synthetic clicks don't reach ContextActionService (the R133 note), `PlayerScripts.StarshardDevInput:Fire("M1")` drives combat (`Fire("Block", true)` for block). Each scenario records `input_path`, real or dev-hook.
- **Compile check:** `chk.luau` (Lune) compiles both harness files before they go into the copy, as in v15.
- **driver.ps1** stays the fallback for when MCP isn't enabled. It opens its own Studio PID on the `%TEMP%` copy, takes PrintWindow shots of only its own window (with magenta calibration), closes without saving, and restores the cursor and the foreground window. With MCP it isn't needed for input or screenshots. Only its **close-without-saving** step is kept for teardown.

### R214 probe additions (needed by S7-S11; harness prerequisites)
- `swingLog`: per MoveFx `{model, moveId, ref, startAt, whooshDueAt, whooshPlayedAt?, smearDueAt, trailEnabledAt?, canceledAt?, cancelReason}`. Playback is observed through `Sound.Played`/`IsPlaying`, not only `DescendantAdded` (voices can be reused).
- `poseLog`: per model per frame `{t, poseKind, strike, cleared}` from CombatFx's live pose table, plus `Ragdolled` and Health.
- `fovWrites`: per render frame `{t, fov, changed, held, holder}`; changes counted with `GetPropertyChangedSignal("FieldOfView")`.
- `flashLog`: admitted white pulses and impact frames with times, plus property changes on existing Highlights (not only new ones).
- `hitLog` / `popupLog` / skill and dash counters / `activeFx` as named in the review.
- CombatFx and SurgeCamera don't expose these tables today. The harness needs a Studio-only read hook in a branch (a **proposal** for Lead Dev's OK); until then S7, S8 and the writer half of S9 are **blocked**, not passed.
- The harness is compiled with chk.luau **and** validated against the live client module context before any scenario can pass.

## 4. Allow-listed `execute_luau` snippets
| Key | Context | Body (summary) |
|---|---|---|
| `status` | Client | `return game.ReplicatedStorage.SmokeProbe:Invoke("status")` |
| `mark` / `report` / `locate` | Client | `SmokeProbe:Invoke("mark", name)` and the same for report and locate |
| `place` | Server | `ServerStorage.StarshardDev.PlaceFighter:Invoke(player, dummy.CFrame * CFrame.new(0,0,-4.5) …)`. The Standing Dummy is at Map (-48, 180) |
| `respawn` | Server | `player:LoadCharacterAsync()` or `humanoid.Health = 0` |
| `attr` | Client | `LocalPlayer:SetAttribute("FlashingLights" / "Set_CameraMotion", v)`, or `nil` to restore |
| `low` | Client | `UserSettings().GameSettings.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1` (§5) |
| `reduced` | Client | Try `GuiService.ReducedMotionEnabled = true` (§5) |
| `devM1` | Client | `PlayerScripts.StarshardDevInput:Fire("M1")` |
| `takeover` / `untakeover` | Client | `SmokeProbe:Invoke("takeover", "smoke")`: `CameraFollow.hold("smoke", frame)` whose frame writes only CFrame, never FieldOfView; `untakeover` calls `CameraFollow.release("smoke")` (S9, S10) |
| `replaceCamera` | Client | `SmokeProbe:Invoke("replaceCamera")`: parents a fresh Camera and sets `workspace.CurrentCamera` to it (S10) |

## 5. Known blockers and fallbacks
- **Forcing Low.** No dev override exists. The tier comes from `SavedQualityLevel` 1-3, or a small touch screen. Try these in order and stop at the first that makes `status.tier == "Low"`:
  1. the `low` snippet (it may be blocked by security context);
  2. the device-simulation `skill` with a small phone (touch plus a small viewport);
  3. Lead Dev sets Studio's in-play graphics quality to 1-3 by hand during the window.

  If none works, S4/S6 are **blocked** (not passed). *Proposal:* add a Studio-only `Dev_Tier` attribute in a branch, for Lead Dev's OK.
- **Reduced Motion.** `GuiService.ReducedMotionEnabled` may be read-only from scripts. Fallbacks: the in-experience Settings toggle via mouse input (CoreGui may ignore synthetic input), or Windows' animation-effects setting (not allowed, because that's PC control). If neither works, S5 runs only its `Set_CameraMotion = 0` variant as **partial**.
- **S5 expectation (updated about 1:16 AM local).** codex/hit-vfx `b381006` (R214) makes `HitVfxLogic.flashMode` return the outline whenever Reduced Motion **or** Reduced Effects is on, even with `FlashingLights = true`. On a build at `b381006` or later, S5 A3 is **expected to pass**. On `d2dddca` or older it would fail, so S5 needs a build at `b381006`+ (the branch head is `0675332`). The FOV punch already respected Reduced Motion and Camera Motion 0.
- **Select rate limit.** It's burst 3, refilling at 0.5/s, so S2 waits ≥ 2.5 s between swaps.

## 6. Console rules
- **Fail:** any MessageError from game scripts; `[Boot] … FAILED`; `BootError_*`; `CameraFollow: camera not following after N s`; `Failed to load sound` / `Asset is not approved` / `not authorized`.
- **Allowlist (Studio noise from v14), these don't count:**
  - `Wrap-deformer fetching meshes`
  - `[ProfileStore]: Roblox API services unavailable` (a local file with no API access)
  - `Redundant Flag ID`
  - `RobloxStudioPluginOTADownloadLock`
  - chat/social `HttpError`

## 7. Run order and pass bookkeeping
1. Teardown safety comes first. Before starting, note that the run ends with `start_stop_play` stop, then a close **without saving**.
2. Then run S1 → S2 (same session), S3 → S5 (same session), stop and re-start Play for a clean console, then S4 → S6 on Low.
3. A scenario flips to `"passes": true` only when every assertion holds. Screenshots are evidence, never the pass rule. Write the `run_by`, `run_at_local`, build hash and `input_path` into its JSON, and the screenshots go next to it: `starshard-v19-smoke-<shot>.jpg`, the v14 naming.
4. **Kid-safe check of the screenshots:** no gore, no occult imagery, no rarity/gacha UI in frame. Anything odd gets flagged, not "fixed".

## 8. Prerequisites (I can't ask Lead Dev; the parent or Cozmo has to)
- Lead Dev's OK and an idle-PC time window, as the prompt pack says ("ask Lead Dev via Cozmo").
- In Studio: Assistant → … → Manage MCP Servers → **"Enable Studio as MCP server"**.
- An MCP client on Lead Dev's PC: `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`. **This is a config change on his PC, so it needs approval. I didn't do it.**
- Someone allowed to build makes the v19+ throwaway copy with the harness baked in.
- **Open Cloud Luau Execution** is a note, not a to-do. It could run the headless parts (S3 A2/A4 config checks) without Lead Dev's PC, but it needs an API key and the place on Roblox. That's Owner's call, and I didn't set it up.

## Progress
- **Done:**
  - this plan, plus 6 scenario JSONs and `suite.json` in `scenarios/`, all `passes:false`;
  - the hit-audio tone fill 9d454fc, and the restack of pose-curves (95c0de7) and hit-vfx (d2dddca), all green;
  - hit-vfx `b381006` (Reduced Motion/Effects gate the white flash) and `0675332` (stable picker Names), 337 unit, green.
  - about 1:30 AM local: S7-S11 added from [[Codex/Starshard Smoke Plan Review 2026-10-23]] (Codex's scenario drafts note didn't exist yet, so I wrote them), all `passes:false`; target pinned to `6904843`; R214 probe additions and the takeover/replaceCamera snippets listed. The R-review fixes are in: integration-r1 `6d2371c`, hit-audio `3878f8b`, pose-curves `e3d7156`, hit-vfx `6904843` (362 unit, green).
- **In progress:** nothing. The plan is written and not run.
- **Next:**
  - get Lead Dev's OK and a window, and enable the MCP server;
  - build the v19+ throwaway copy with SmokeProbe;
  - add the Studio-only probe read hook (proposal) and run S1-S11;
  - get Lead Dev's OK on a Studio-only tier override.
- **Waiting on:** Lead Dev (MCP enable, a PC window, a Studio listen of the 5 new tones) and Owner (the Open Cloud decision and approval for the MCP client config).
