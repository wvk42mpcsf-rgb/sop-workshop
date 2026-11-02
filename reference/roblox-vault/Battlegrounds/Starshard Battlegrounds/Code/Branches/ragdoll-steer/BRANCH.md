---
tags: [roblox, code, starshard, branch, movement, ragdoll, feel]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/ragdoll-steer
base: 5c8a078 (master)
head: 45230f6
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/ragdoll-steer` (NOT merged, flag OFF)
Made around 10:40 PM local (MST, UTC-7) on 2026-10-24 by Roblox Dev. Feel target: in TSB/JJS a ragdolled player can nudge a little with WASD or the stick while flying. Today our ragdoll is fully passive.

**Where it is**
- Base: master **5c8a078**. Head: **`45230f6`** (1 commit). Worktree `/workspace/roblox/starshard-ragdollsteer` (box). Local only.
- New: `src/shared/Logic/RagdollSteer.luau`, `tests/RagdollSteer.spec.luau` (6 cases), `tests/runtime/ragdollsteer.scenario.luau` (8 scenarios).
- Hook: 1 require plus 3 lines in `src/client/Controllers/Motion.luau` (CRD-owned), inside the Knockback `Ragdoll > 0` branch. Exact lines are in Handoffs.

**What it does**
- `RagdollSteer.Settings = { Enabled = false, Speed = 5, MaxDistance = 5 }`. When it's ON, during a ragdoll knock the owner's flat move input adds up to 5 studs/s sideways drift, with **at most 5 studs total** per knock. It replaces last frame's steer instead of stacking, and never pushes against what's left.
- It stops when the ragdoll time ends, a new knock or stop knock arrives (token), the rig is removed, or Health ≤ 0.
- Server guard: 5 studs sideways, along and against the knock, at 0 and 150 ms ping, gives **0 strikes**, and the trusted position stays within 1 stud. A 40-stud steer does get struck, so the guard still works. The budget has at least 3× headroom.
- No visual part, so Low graphics and Reduced Motion are not affected.

**Checks**
- `./check.sh` ALL GREEN: **718 tests / 239 scenarios**. Red checks: removing the hook fails the client scenario, and a 40-stud steer fails the guard scenarios.
- merge-tree clean against master, v43, v45 and the other two slices.

**Still open (needs Studio)**: confirm `Humanoid.MoveDirection` still updates while the humanoid is in the Physics state during our ragdoll (the harness can't prove that). If it doesn't, the hook should read the ControlModule move vector instead (one-line change in `begin`). Then a feel check on PC and phone. Merge needs Lead Dev's or Owner's yes.

## Update 11:32 PM local (MST, UTC-7), 2026-10-24: 2a6411a
- The slice 8 flag sweep (flag forced ON) showed `begin()` throwing in CRD's R437 specs (no `game` in the Lune unit runner) and R258 scenarios (fake Humanoid without `MoveDirection`). A live game always has both, but a throw inside Heartbeat is fragile and hid whether the steer interferes with the handover. Now the Heartbeat lookup is pcall'd (no DataModel: skip), and a nil MoveDirection steers nothing that frame.
- New spec case "while ON, begin() never throws…". The red check bites (it fails on 45230f6). ALL GREEN 720/239. With the flag ON, every R437/R258 case passes. merge-tree is clean vs master, crd/v44-feel-v40 and codex/v43-assets. The branch is now master + 2 commits, still ff-ready, not merged.
- QA card: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/QA - Roblox Dev flags]] #3.
