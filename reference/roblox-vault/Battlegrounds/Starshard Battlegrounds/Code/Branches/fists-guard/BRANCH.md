---
tags: [roblox, code, starshard, branch, block, stance, playtest]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/fists-guard
base: 99b13f9 (master)
head: abf4c13
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/fists-guard` (NOT merged, flag OFF)
Made around 11:20 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev, from Claude's drop `Code/drops/2026-10-25-playtest-fixes/` §2. Playtest note from Lead Dev: "I didn't see my fists go up."

**Where it is**
- Base: master **99b13f9**. Head: **`abf4c13`** (2 commits: c8fca5a, then a test-only fix). Worktree `/workspace/roblox/starshard-fistsguard` (box). Local only, not pushed.
- New: `src/shared/Logic/FistsGuard.luau`, `tests/FistsGuard.spec.luau` (5 cases), `tests/runtime/fistsguard.scenario.luau` (2 scenarios).
- Hook: 1 require plus 1 line, and 1 changed argument in `src/client/Vfx/Stance.luau` (CRD-owned). Exact lines are in Handoffs. No `src/client/UI/` edits, no server or wire changes.

**What it does**
- `FistsGuard.Settings = { Enabled = false }`. When it's ON, Vfx/Stance draws Claude's cross guard instead of `StanceLogic.GUARD` while `Guarding` is set: shoulders a(75,0,±40), elbows 85, wrists −10, Waist −8, Neck −6. The snap-in and release timing (Config.Feel.Guard) are unchanged.
- I kept `StanceLogic.GUARD` as it is and put the drop's "replace the table" change behind a flag, so master is unchanged until someone flips it.
- Forward kinematics (approximate R15 rig): with master's guard the fist sits **below** the shoulder (y 0.86 vs 1.10) and crosses the midline. With the cross guard it sits 0.58 above the shoulder at chin height, 0.87 in front of the face and 0.38 off-centre, left and right mirrored.
- **Clip or pose, not both:** if a Block_Hold clip ever gets an id (`AnimationLibrary.BlockHold` is 0 on master), keep this OFF. The guard layer is drawn over the Animator and would hide the clip.

**Checks**
- `./check.sh` ALL GREEN: **817 tests / 254 scenarios**.
- Scenario: the real Vfx/Stance on a classic Motor6D rig and an AnimationConstraint rig. OFF: only the two shoulders move. ON: all 8 joints land within 1° of the pose on both rigs, and after release every joint returns to a control rig's idle stance.
- Mutations: reverting the hook fails the ON scenario (Waist 8° off), and zeroing the elbows fails the FK spec (fist y 0.52 < shoulder 1.09).
- Flag ON run: only "off by default" fails, as expected. FistsGuard is added to `tools/rd-flag-sweep.sh`. (Found on the way: the ON spec case used to restore `false` instead of the previous value, which hid the flip; fixed in abf4c13.)
- merge-tree clean against `codex/v50-own-avatar` d41df76 (CRD's Stance re-scan), `codex/v49-surge-reworks-2` 28ec16b, `roblox-dev/block-hold` and `roblox-dev/block-facing`.
- Low graphics and Reduced Motion: it's a pose, not an effect. The guard layer already draws at every LOD, as master's guard does, so there's nothing to gate.
- Phone: the touch Block button sends the same SetBlock, so the same `Guarding` attribute drives the same pose.

**Still open (needs Studio)**: hold F on PC and Block on the A06 phone, and look at it from the front and the side. If the fists sit too high, lower both elbows to 75 (Claude's note). Check that the Neck −6 doesn't fight any head-look layer. Merge or flag flip needs Lead Dev's or Owner's typed yes.
