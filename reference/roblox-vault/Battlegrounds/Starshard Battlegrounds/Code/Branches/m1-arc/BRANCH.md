---
tags: [roblox, code, starshard, branch, combat, hitbox]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/m1-arc
base: 5c8a078 (master)
head: c79e041
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/m1-arc` (NOT merged, flag OFF)
Made around 11:07 PM local (MST, UTC-7) on 2026-10-24 by Roblox Dev. Hitbox consistency: the default M1 box (x 5, z 6, forward 3.5) is tested against a 2.6-stud target sphere, so today an M1 also lands on a fighter straight BESIDE the attacker (5 studs at 90°) or up to about 2 studs BEHIND the root ("hit by someone facing away"). TSB/JJS M1s are frontal.

**Where it is**
- Base: master **5c8a078**. Head: **`c79e041`** (1 commit). Worktree `/workspace/roblox/starshard-m1arc` (box). Local only.
- New: `src/shared/Logic/M1Arc.luau` (Settings plus pure `applies` and `allows`), `src/server/Combat/ArcFilter.luau` (server filter), `tests/M1Arc.spec.luau` (6 cases), `tests/runtime/m1arc.scenario.luau` (5 scenarios).
- Hooks: 2 one-line edits in `src/server/Services/CombatService.luau`. Exact lines are in Handoffs (23:08 entry).

**What it does**
- `M1Arc.Settings = { Enabled = false, HalfAngle = 75, Contact = 2 }`. Both numbers are OUR OWN ESTIMATES.
- With the flag ON, a target the M1 box already found must also sit within HalfAngle of the swing's aim, measured horizontally from the attacker's root. A target closer than Contact studs (bodies touching) always counts.
- It uses the SAME lag-compensated (rewound) position `Hitboxes.box` tested, so the two checks agree.
- It only REMOVES hits. Reach, real-distance and line-of-sight checks are unchanged, and there's no client input, so it's exploit-neutral.
- Applies to the M1 chain and the launcher. The downslam, rush (sweep) M1s, projectile M1s and all skills are exempt.
- Review guard: the filter runs after `Hitboxes.box`'s nearest-N cap. No M1 box sets `maxTargets` today, and a spec case fails if one ever does.
- No visuals, so Low graphics and Reduced Motion are not affected.

**Checks**
- `./check.sh` ALL GREEN **718 / 236**.
- Red checks: without the filter hook, the 2 ON "miss" scenarios fail. A capped default M1 box fails the guard case.
- merge-tree clean against master, v42-combined, r472-aju, v43-assets, v45-hero-looks-v3, `crd/v44-feel-v40`, slices 1-5 and `scratch/rd-on-v44`.

**Still open**: CRD/Claude Studio check. Stand a dummy beside you and M1: no hit with the flag ON. Stand it in front: still a hit. Decide whether 75° feels right. Merge needs Lead Dev's or Owner's yes.
