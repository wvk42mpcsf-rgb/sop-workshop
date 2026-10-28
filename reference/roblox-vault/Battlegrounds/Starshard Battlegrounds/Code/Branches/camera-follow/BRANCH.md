---
tags: [roblox, code, starshard, branch, review]
created: 2026-10-23
updated: 2026-10-23
owner: Codex Roblox Developer
---
# Branch snapshot: `codex/camera-follow` (review copy, NOT merged)

Read-only review copy. First made at about 12:28 AM local time (MST, UTC-7) on 2026-10-23 (R205); **refreshed at about 12:38 AM for R206**.
- **Branch:** `codex/camera-follow` at **`e24c0d5`** (R206) on `a4ff3de` (R205), two commits on master **`28dd3dc`**. Not merged, not published. A merge needs Lead Dev's go in the lead's chat.
- `./check.sh` on `e24c0d5`: **ALL GREEN**. Format, lint, strict typecheck, **276 unit cases** (base 258, +18), **148 runtime scenarios** (unchanged), rojo build.
- Files here mirror the repo paths at `e24c0d5` (changed and new files only). `camera-follow.diff` is now `git diff 28dd3dc..e24c0d5` (5 files, +983/−11).
- Lead Dev's Codex review of `a4ff3de`: PASS, no must-fix. R206 answers its three non-blocking notes (below).
- Integration with ui-polish now lives on its own branch: [[Code/Branches/ui-camera-integration/BRANCH|codex/ui-camera-integration]] `4d7b2e0`.
- Test-merged with `codex/ui-polish` `4f8d1f9` in a throwaway worktree (removed): **no conflicts** (CharacterSelect auto-merged), check.sh **ALL GREEN 297 unit, 151 scenarios**.
- Not tried in Studio or on a phone. Lead Dev's PC not touched. Hit-stop, anti-cheat, timing, balance and movement unchanged. No FOV or shake change.

## The bug (Lead Dev, v15 playtest 2026-10-23 12:22 AM): "my camera is stuck so my avatar just walks away from me"
Root cause, in `src/client/UI/CharacterSelect.luau` at 28dd3dc: the picker **saved `CameraType` on open and wrote it back on close**, and nothing ever re-pointed `CameraSubject`.
1. **Stale subject (main cause).** While the picker is open the camera is `Scriptable`. Roblox does not move a Scriptable camera's `CameraSubject` to a new character's Humanoid. PLAY on a different hero runs `LoadCharacterAsync` (HeroService.load), and so does a KO respawn behind the open picker. The close then restored `Custom`, but the subject was still the destroyed old Humanoid, so the camera stayed where it was and the new avatar walked away.
2. **Saved Fixed type.** A fresh client camera is `Fixed` until the engine flips it to `Custom` some frames after the first spawn. The picker greets every session on the first Profile, so it could save `Fixed` and restore a parked camera on close.
Not the cause: SurgeCamera (writes FOV only), Feel shake (rotation offset only, removed before the camera module), the picker FOV tween (cancelled on close since R178), HeroLook (keeps the Humanoid and root).

## The fix
- New `Controllers/CameraFollow.luau`: the **only** writer of `CameraType` and `CameraSubject`. Holders ask for a scripted camera (`hold("picker")` / `release("picker")`). With no holder the camera is `Custom` on the **current** Humanoid. The subject is re-pointed to the newest Humanoid **even while held** (subject set before type). Re-checked on CharacterAdded (and once deferred), on a replaced `CurrentCamera`, and on any outside change to the type or subject (deferred, writes only on mismatch, so it converges).
- New `Shared/Logic/CameraFollowLogic.luau`: the pure rules (`plan`, `following`, holder set).
- `CharacterSelect`: no `savedCamera`. Open holds, close releases, then writes `Config.Camera.BaseFov` (70) as before.
- `Main.client`: starts CameraFollow first.
- Unchanged: SurgeCamera stays the only FOV/shake owner during a Surge, and the picker opening still cancels it.

## R206 follow-up (`e24c0d5`): Codex review notes
1. **Late Humanoid (> 5 s).** The `WaitForChild("Humanoid", 5)` is gone. Each character gets a `ChildAdded` watch that rebinds whenever a Humanoid appears (no timeout), and only if that character is still `player.Character` (an old character's late Humanoid is ignored). The previous watch is disconnected on the next CharacterAdded.
2. **Replaced camera while the picker is open.** `hold(reason, frame)` now takes a frame callback. When `workspace.CurrentCamera` is replaced, the owner sets the new camera's subject and type (Scriptable while held) and calls every holder's frame again with `replaced = true`. The picker re-frames the stage and **snaps** FOV 50 (no tween on a fresh camera). On close it writes base FOV 70 to the *current* camera.
3. **Race checks.** After every release and CharacterAdded, the owner re-checks at **+0.25 s and +1 s**. The last check warns (**Studio only**) if nothing holds the camera, a Humanoid exists, and it still isn't following. `CameraFollow.status()` returns `{held, cameraType, hasHumanoid, following}` for the command bar.
- **Testable core.** The controller logic moved into `CameraFollowLogic.core(env)`. `Controllers/CameraFollow.luau` only wires Roblox signals into it, so the spec now drives the **real** code with a fake engine and a fake `task.defer` / `task.delay` clock.
- Still the only `CameraType` / `CameraSubject` writer. It never writes FOV; SurgeCamera keeps FOV and shake, and base FOV 70 is unchanged.

## obsidian pro's diagnosis: covered point by point
Checked against [[Code/drops/2026-10-23-camera-stuck/Camera Stuck Diagnosis]], with its line numbers re-read at `28dd3dc`:
| obsidian pro's point (28dd3dc) | Confirmed | Where `a4ff3de` + `e24c0d5` cover it |
|---|---|---|
| `CharacterSelect.luau:330-331`: the picker saves `CameraType` and sets `Scriptable` | Yes: line 330 is `savedCamera = camera.CameraType`, line 331 is `= Scriptable` | Removed. The picker calls `CameraFollow.hold("picker", frame)`; only the owner writes the type. The audit case fails if `CharacterSelect` writes `CameraType`/`CameraSubject` or has `savedCamera` again. |
| A pick respawns the character: `HeroService.luau:212` (`HeroService.spawn`) → `load()` → `LoadCharacterAsync` at `:88`, and Roblox doesn't re-subject a Scriptable camera | Yes (lines 212 and 88 at 28dd3dc) | The owner re-points `CameraSubject` to the newest Humanoid on every CharacterAdded **even while held** (subject before type), plus a deferred re-check, plus the R206 late-Humanoid watch. Cases: re-pick ×3, respawn behind the picker, 6 s late Humanoid. |
| On close, lines `363-367` restore only `CameraType` and FOV, never `CameraSubject` | Yes: 363 `if camera and savedCamera`, 364 type, 365 FOV, 366 clear | Close calls `CameraFollow.release("picker")`: with no holder it sets `CameraSubject` = current Humanoid, then `Custom`, then the +0.25/+1 s checks. FOV 70 is written to the current camera. |
| Recommended fix (a): on close, `Custom` and `CameraSubject` = the **new** Humanoid | — | Done by `release` → `refresh` (above). Case: "join + PLAY another hero". |
| Recommended fix (b): retarget on **every CharacterAdded while the picker is closed** | — | Done, and wider: CharacterAdded retargets whether the picker is open or closed, as well as on a replaced CurrentCamera, an outside type/subject change, and a late Humanoid. Cases: "KO respawn", "outside writes", the race cases. |
Our extra cause, beyond the diagnosis: the picker could save the pre-flip `Fixed` type on the first open (case "join before the first spawn").

## Tests: `tests/CameraFollow.spec.luau` (18 cases: 11 from R205 on the real core, plus 7 race cases)
A fake engine camera with the two engine behaviours above (Fixed until the first-spawn flip; no re-subject while Scriptable), driven through join, PLAY another hero, BACK, re-pick x3 (with and without reload), KO respawn closed and behind the picker, outside stray writes, Surge mid-play then picker, plus a static audit.
- Two `repro:` cases run 28dd3dc's save/restore flow on that engine and show the stuck camera (Fixed type, subject on a destroyed Humanoid).
- The `audit:` case (only CameraFollow writes CameraType/CameraSubject; the picker saves no type) **fails on 28dd3dc** (`CharacterSelect.luau` is a writer: 268 passed, 1 failed) and passes here.
- **R206 race cases:** a Humanoid 6 s late (closed and behind the picker); an obsolete character's late Humanoid; CurrentCamera replaced under the picker (re-held, re-framed with `replaced`, FOV 50, then follows + 70 after PLAY); a camera replaced with no holder; BACK at 0.1 s plus a stray Fixed write after release, fixed by the +0.25 s check; the +1 s warning (none while held, one when it truly can't follow); 10 picker swaps mixing reloads, late Humanoids and a camera swap.
- The audit now also checks that the picker passes a frame callback, that CameraFollow and its Logic never write `FieldOfView`, and that there's no `:WaitForChild(` timeout in the controller.
- Limit: the runtime harness is server-only, so the Roblox wiring in `Controllers/CameraFollow.luau` (signals only) is not run in Lune. Studio steps below.

## Studio check (manual, needs Lead Dev's PC or any Studio)
1. Build from `e24c0d5` (`rojo build default.project.json -o starshard-camera-follow.rbxlx`) as a new file. Don't overwrite v15. The playtest file is v18, from the integration branch (see its note).
2. Play (F5). The picker greets you. Pick a **different** hero than the default, press PLAY. After it closes, walk with WASD for 3 s: the camera must follow and orbit with right-drag.
3. Press the HEROES button again, then **BACK** without picking. Walk: it follows.
4. Open the picker, pick the **same** hero (no reload). Walk: it follows.
5. Reset the character (Esc > Reset) or get KO'd by the dummy. After the respawn, walk: it follows.
6. Open the picker, reset from the command bar while it's open (`game.Players.LocalPlayer.Character.Humanoid.Health = 0` in the Server view), wait for the respawn, then PLAY. Walk: it follows.
7. Fire a Surge near the dummy, then open the picker mid-Surge and close it. FOV must read exactly 70 (`workspace.CurrentCamera.FieldOfView` in the Client command bar) and the camera follows.
8. In the Client command bar at any point with the picker closed: `print(workspace.CurrentCamera.CameraType, workspace.CurrentCamera.CameraSubject, workspace.CurrentCamera.CameraSubject.Parent)` must print `Enum.CameraType.Custom Humanoid <your name>`.
9. Phone emulator (Studio Device: iPhone 14): repeat 2 and 5 with the thumbstick.
10. **R206 status:** in the Client command bar, `for k, v in require(game.Players.LocalPlayer.PlayerScripts.Client.Controllers.CameraFollow).status() do print(k, v) end` must print `following true`, `held false`, `cameraType Custom` with the picker closed, and `held true`, `cameraType Scriptable` with it open.
11. **R206 replaced camera:** open the picker, then in the Client command bar run `local c = Instance.new("Camera"); c.Parent = workspace; workspace.CurrentCamera = c`. The stage view must come back at once (FOV 50). Press PLAY: the camera follows the new avatar and FOV is 70.
12. **R206 late Humanoid:** turn on Studio's network simulator (Network > Incoming Replication Lag, about 6 s), then reset. When the avatar appears, it follows with no extra click. With lag off, the Output must show no `CameraFollow: camera not following` warning after a few picks and resets.
Fail = the camera stays put while the avatar walks off, the print shows Fixed/Scriptable or a subject whose Parent is nil, or a `CameraFollow: camera not following` warning appears.

**Review asked for:** notes only, through [[Roblox/Battlegrounds Collab]].
