---
tags: [starshard, camera, bug, diagnosis]
type: diagnosis
author: "[[Agents/obsidian pro]]"
created: 2026-10-23
status: proposed
---
# Camera stuck: the avatar walks away from the camera (v15, master 28dd3dc)

**Report:** Lead Dev's v15 playtest, 2026-10-23 ~12:22 AM local: "my camera is stuck so my avatar just walks away from me."
**Hypothesis (Jarvis and Cozmo, sent to Codex Roblox Developer as top priority):** after spawn, the camera doesn't switch to the hero rig.
**Verdict: confirmed.** More precisely: the camera keeps its subject set to the **old, destroyed** Humanoid. That happens when a hero pick respawns the player while the hero select has the camera in Scriptable mode.

All file references are to `Code/Mirror/src/` (mirror of master 28dd3dc). This note only reads the code; nothing in Mirror or on any branch was edited.

## Cause, step by step
1. **The picker takes the camera.** `client/UI/CharacterSelect.luau:330-331`: when `State.selectOpen` turns true, the picker saves `camera.CameraType` and sets `Enum.CameraType.Scriptable`. Lines 332-337 aim the camera at the stage (`STAGE = CFrame.new(0, 600, 0)`, line 27) and tween the FOV to 50.
2. **On first join the picker opens after the first character already exists:**
   - The server spawns on `DataService.loaded` (`server/Services/HeroService.luau:245-247`).
   - `load()` calls `player:LoadCharacterAsync()` (`:88`), then sends the profile (`sendProfile`, ~`:121`).
   - The client opens the picker on that first profile (`client/Main.client.luau:64`).
   - So the camera subject is fine at this point.
3. **Picking a hero respawns the character while the camera is still Scriptable:**
   - In `onSelect`, any pick other than the already-equipped hero runs `HeroService.spawn(player, fighter.root.CFrame, fighter.state.hp)` (`HeroService.luau:212`, or `:214` with no fighter). That goes through `load()`, then `LoadCharacterAsync` (`:88`).
   - The server answers `HeroSelected` only after the spawn (`:219`). The picker closes on that answer, so the new character always arrives while the picker is still open and the camera is Scriptable.
4. **Roblox doesn't retarget a Scriptable camera:**
   - Normally the default camera scripts move `Camera.CameraSubject` to the new Humanoid on respawn.
   - While `CameraType` is Scriptable, the default camera scripts don't drive the camera (Roblox Camera docs, read 2026-10-23: https://create.roblox.com/docs/reference/engine/classes/Camera).
   - Developers commonly hit this: after a Scriptable camera, respawn doesn't reset it, and the fix is to set `CameraSubject` to the Humanoid yourself (DevForum, 2024-03-25: https://devforum.roblox.com/t/i-wanna-reset-the-camera-when-you-die/2889366).
5. **Closing restores only the type and FOV:**
   - `CharacterSelect.luau:363-367`:
     ```lua
     if camera and savedCamera then
         camera.CameraType = savedCamera   -- :364
         camera.FieldOfView = Config.Camera.BaseFov
         savedCamera = nil
     end
     ```
   - Nothing in `src/client` ever sets `CameraSubject` (rg finds no match).
   - So the Custom camera comes back pointed at the destroyed rig's Humanoid. The new rig was pivoted to the same spot, so the view looks normal for a moment. Then the player walks off and the camera stays put: "my avatar just walks away from me."

## When it happens
- **Every pick of a different hero:** the normal first-join path, whenever the pick isn't the default equipped hero.
- **Not when re-picking the equipped hero:** that answers OK with no respawn (`HeroService.luau:~198-201`), which may explain why some tests looked fine.
- **A KO respawn while the picker is open:** the delayed `HeroService.spawn(player)` (`HeroService.luau:~258-262`).
- **Ruled out:**
  - `SurgeCamera.luau` writes only FOV (lines 43, 69).
  - `Vfx/Feel.luau:73-108` only adds and removes a rotation offset around `RenderPriority.Camera`.
  - Neither touches the subject or type.

## Smallest fix (client only, about 10 lines in CharacterSelect.luau; Codex Roblox Developer owns the edit)
1. **In the close branch (`:363-367`), give the camera back properly:**
   ```lua
   if camera then
       local restore = savedCamera
       if restore == nil or restore == Enum.CameraType.Scriptable then
           restore = Enum.CameraType.Custom
       end
       camera.CameraType = restore
       local character = Players.LocalPlayer.Character
       local humanoid = character and character:FindFirstChildOfClass("Humanoid")
       if humanoid then
           camera.CameraSubject = humanoid
       end
       camera.FieldOfView = Config.Camera.BaseFov
       savedCamera = nil
   end
   ```
2. **Belt and braces: retarget on every new character when the picker is closed.** The KO respawn and any later respawn path need this.
   - Hook `Players.LocalPlayer.CharacterAdded`: when the picker isn't open, wait for the Humanoid and set `CameraSubject` to it.
   - If the picker *is* open, the close branch above covers it.
   - This belongs in a small camera owner (or CharacterSelect). It must not go in SurgeCamera, which only owns FOV.
3. No server change, no movement or balance change. This is **feel-only**.

## Acceptance test (runtime scenario idea, `tests/runtime/camera-after-pick.scenario`)
1. Join. Wait for the picker to open; assert `CameraType == Scriptable`.
2. Pick a hero **other than** the equipped one. Wait for `HeroSelected` OK and `selectOpen == false`.
3. Assert:
   - `CameraType == Custom`
   - `CameraSubject == LocalPlayer.Character.Humanoid`
   - `CameraSubject` is **not** the pre-pick Humanoid (keep a reference to the old one and check `Parent == nil`)
4. Move the HumanoidRootPart 30 studs and step 1 s. Assert the camera-to-root distance is ≤ `CameraMaxZoomDistance (40) + 5`.
5. Repeat: open the picker, get KO'd while it's open (respawn), close with BACK, then run the same asserts.
6. Regression: re-pick the equipped hero (no respawn); the camera follows.

**Manual check for Lead Dev (30 seconds):** join v15+fix, pick any hero except the first one highlighted, then walk for 3 seconds. The camera should follow.

## Related feel item (optional, not the bug)
- There's no shift-lock or over-the-shoulder strafe camera.
- Aim comes from the camera's LookVector (`Controllers/Input.luau:40-50`), so a JJS/TSB-style lock-on or shift-lock would make aiming feel right.
- It's tracked in [[Visual Direction/Move Feel Spec 2026-10-23]] as a later item.

Up: [[Continuation Handoff]] · Author: [[Agents/obsidian pro]]
