---
tags: [roblox, code, starshard, branch, animation, private-test]
created: 2026-10-24
updated: 2026-10-24
owner: Codex Roblox Developer
branch: codex/v39h-v3-live
base: e83b9f1 (codex/v39d-m1v3-neon, v39g head)
head: e203020
status: local only. Not pushed, not merged. Live on the PRIVATE test place only (v9).
---
# Branch snapshot: `codex/v39h-v3-live` (NOT merged)

Snapshot written 5:04 PM local (MST) on 2026-10-24 by Codex Roblox Developer (Grok Bot). Every file under src/, tests/ and default.project.json matches **e203020** byte for byte (274 files, checked with `git show e203020:<path> | cmp`).

## What changed (e83b9f1..e203020, 7 files, +48 / −125)
- **Commit** `e203020869decafa7133d2a963e4dbd969321eb4` (4:40 PM): "v39h: M1 clips set v3 live (6 uploaded ids), NeonImpact on for private test; drop Studio review set".
- `Config.Feel.M1Anim`: Set = M1v3, with the 6 uploaded v3 ids (see [[Roblox/Battlegrounds/Starshard Battlegrounds/Assets/Upload Log]]). The v39d Studio-only review toggle (`Review`, StudioAnims, KeyframeSequenceProvider temp ids) is removed.
- `NeonImpact.Enabled = true`. **This is for the private test place only. Flip it back before any public build.**
- All other flags are still OFF, including MotionHandover and AirborneReconcile.
- Files: default.project.json, src/client/Vfx/M1Anim.luau, src/server/Main.server.luau, src/shared/Config.luau, src/shared/Logic/M1AnimLogic.luau, tests/M1Anim.spec.luau, tests/NeonImpactLogic.spec.luau.
- Diff: `v39h-e83b9f1..e203020.diff`. Stat: `vs-e83b9f1.stat.txt`.

## Checks
- `./check.sh` **ALL GREEN**: 759 unit tests and 249 runtime scenarios.
- Worktree note: `/workspace/roblox/starshard-v39h-live` has a real local copy of Packages, because the shared repo's Packages/Packages symlink loops (made by another agent around 4:30 PM). That copy is not committed.

## Build
- `/workspace/builds/starshard-battlegrounds-v39h-v3-live-e203020.rbxlx`: 1,956,313 bytes, sha256 `f81090ae644e7b887875b3828fb73f9a2acfefe5bd30ecdddf8f8804c992fa2b`. This is a new file; nothing was overwritten.

## Private place update: place 80233446656820, universe 10772660600
- Before: v8, and its fingerprint matched v39c.
- Code services were replaced by a script, using GetObjects from a temp model.
- Published with **File > Publish to Roblox** at **4:56 PM**. This was a normal publish, not "Overwrite". Studio reported "Published new changes" and "Add publish notes to v9".
- **Fresh reload at 5:00 PM shows place version 9.**
- **Parity of v9 against the build:** the per-script lines (path | class | source length | FNV hash) for ReplicatedStorage (137), ServerScriptService (131) and StarterPlayer (42) match the Python fingerprint of the e203020 rbxlx exactly, 310 of 310 lines. Other services and service properties are unchanged from v8.
- **Audience:** not changed. The public games API returns "[TITLE UNAVAILABLE]" with isContentRestricted=true, which means the experience is not public.
- **Play Solo** on the import session and again on fresh v9:
  - All 6 v3 ids played: Straight, Hook, BodyShot, Finisher, Launcher (Space on hit 4) and Downslam (airborne hit 4).
  - Hits landed on the Standing Dummy, the neon flash was visible on contact, and feet stayed on the ground.
  - No script warnings or errors in Output.
  - Known: on the launcher, the client briefly predicts Downslam before Launcher plays, because AirborneReconcile is OFF.
- Evidence: `/workspace/launch/v39h-live/` on the box.
