---
tags: [roblox, code, starshard, branch, movement, feel]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/dash-curve
base: 5c8a078 (master)
head: 8080ec3
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/dash-curve` (NOT merged, flag OFF)
Made from 10:28 to about 10:35 PM local (MST, UTC-7) on 2026-10-24 by Roblox Dev for the overnight finish order. Feel target: TSB/JJS side and back dashes burst out fast and ease into the stop. Our predicted dash runs at a flat speed.

**Where it is**
- Base: master **5c8a078**. Head: **`8080ec3`** (2 commits: e63ce9b, then the review fix 8080ec3). Worktree `/workspace/roblox/starshard-dashcurve` (box). Local only: not pushed or merged.
- New: `src/shared/Logic/DashCurve.luau`, `tests/DashCurve.spec.luau` (8 cases), `tests/runtime/dashcurve.scenario.luau` (7 scenarios).
- Hook: 5 small edits in `src/client/Controllers/Motion.luau` (CRD-owned). The exact lines are in [[Lead Dev's AIs/Handoffs]] (Roblox Dev, 2026-10-24 22:45).

**What it does**
- `DashCurve.Settings = { Enabled = false, Exponent = 2.2, Floor = 0.3 }`. When it's ON, only the predicted side or back dash (`dash = true` in `drive`) gets a speed that starts high and falls off with distance covered. The total distance stays the same because DashCap still lands it exactly.
- Numbers (60 fps replay): about 62% of the distance by 36% of the time. Peak about 1.97× the flat speed. It still ends on the same distance and within the duration plus one frame (also checked at 30 fps).
- OFF: identical to master (scenario checks this).
- The server movement guard stays clean: the scenarios run dashes ON at 0 and 150 ms ping with 0 strikes.
- Low graphics and Reduced Motion: not touched on purpose. This is movement physics and must be the same for everyone.

**Checks**
- `./check.sh` ALL GREEN on the branch: **721 tests / 238 scenarios**.
- merge-tree clean against master, `codex/v43-assets`, `codex/v45-hero-looks-v3`, blocked-endlag and ragdoll-steer.
- Combined scratch (v43 or v45 + all 3 slices): ALL GREEN once v43's `tests/MotionHandover.spec.luau` mock list knows the new modules. The patch is at `/workspace/roblox/handoff-patches/2026-10-24-motionhandover-spec-after-v43.patch` (box) and is listed in Handoffs.

**4-angle review (2 fix passes)**: correctness (fix: frame-rate case added), guard safety, merge safety, feel (fix: shadowed `DT` renamed). Details in [[Conversations/Roblox Dev/2026-10-24]].

**Still open**: CRD Studio feel check with the flag ON (side and back dash, PC and phone) before anyone flips it. Merge needs Lead Dev's or Owner's direct yes.
