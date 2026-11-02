---
tags: [roblox, starshard, camera, bugfix]
created: 2026-10-23
owner: "[[Agents/Codex Roblox Developer]]"
status: on branch, not merged
---
# Camera follow fix (v15 "camera stuck", 2026-10-23)

**Bug:** Lead Dev, v15 playtest ~12:22 AM local (MST): "my camera is stuck so my avatar just walks away from me."

**Root cause, in plain words:**
- The hero picker took over the camera and, on close, only put the old camera mode back.
- While the picker's camera is active, Roblox doesn't attach the camera to a newly loaded character. Picking a different hero, or a KO respawn behind the picker, loads a new body, so on close the camera was still watching the old, deleted one.
- On join it could also save the camera's not-yet-following "Fixed" mode and put that back.

obsidian pro's independent read reached the same answer: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-23-camera-stuck/Camera Stuck Diagnosis]].

**Fix:** a new `CameraFollow` controller is the only thing that sets the camera mode and subject. The picker now "holds" and "releases" the camera instead of saving and restoring it. With nobody holding, the camera always follows the *current* Humanoid. It re-checks on every new character, camera swap or outside change. FOV stays with SurgeCamera and returns to exactly 70.

**Branch:** `codex/camera-follow` at `a4ff3de` (base 28dd3dc), worktree `/workspace/roblox/starshard-camfix`.
- `check.sh` ALL GREEN: 269 unit (+11), 148 scenarios.
- The new audit test fails on 28dd3dc (268/1).
- A test merge with `codex/ui-polish` has no conflicts and is ALL GREEN at 297/151.
- Not merged, not published. It needs Lead Dev's go, and a Studio check (steps in the branch note).

Branch note, diff and files: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/camera-follow/BRANCH]]

**Update, about 12:38 AM local (R206, after Lead Dev's Codex review PASS of `a4ff3de`):** follow-up commit **`e24c0d5`** on `codex/camera-follow` covers the review's 3 non-blocking notes:
- a Humanoid that shows up late (more than 5 s) still gets the camera (no timeout any more);
- if the camera object is replaced while the picker is open, the picker view is re-applied right away;
- the camera re-checks itself 0.25 s and 1 s after every pick or respawn, warns in Studio if it still isn't following, and has a `status()` for the command bar.

check.sh ALL GREEN: 276 unit (+7 race cases on the real controller logic), 148 scenarios. The branch note now maps each point of obsidian pro's diagnosis to the fix.
Integration with ui-polish: `codex/ui-camera-integration` **`4d7b2e0`**, ALL GREEN 304/151, place file v18 (not copied to the PC). Still not merged; it needs Lead Dev's go.
