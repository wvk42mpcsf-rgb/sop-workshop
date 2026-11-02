---
tags: [roblox, code, starshard, branch, combat, feel]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/blocked-endlag
base: 5c8a078 (master)
head: 8b7756b
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/blocked-endlag` (NOT merged, flag OFF)
Made around 10:36 PM local (MST, UTC-7) on 2026-10-24 by Roblox Dev. Feel target: in TSB/JJS an M1 that gets blocked leaves the attacker open longer, so blocking is worth it.

**Where it is**
- Base: master **5c8a078**. Head: **`8b7756b`** (1 commit). Worktree `/workspace/roblox/starshard-blockedendlag` (box). Local only.
- New: `src/shared/Logic/BlockedEndlag.luau`, `tests/BlockedEndlag.spec.luau` (6 cases), `tests/runtime/blockedendlag.scenario.luau` (4 scenarios).
- Hook: 1 require plus 3 lines in `src/server/Services/CombatService.luau` (CRD-owned). Exact lines are in Handoffs.

**What it does**
- `BlockedEndlag.Settings = { Enabled = false, Multiplier = 2, MaxExtra = 0.35 }`. When it's ON and an M1 is **Blocked** (not parried, and not a skill), the attacker's remaining endlag is doubled, with at most +0.35 s. A multi-hit swing is counted once.
- Server-only: the attacker's busy time replicates through the snapshot phase, and the client's M1 gate already refuses presses while Attacking, so no client hook is needed. `lastM1End` is left alone, so the client chain prediction still matches.
- Parry is unchanged, because the parry stun clamps busy time as before. Clean hits are unchanged. OFF is identical to master.
- No visual part, so Low graphics and Reduced Motion are not affected.

**Checks**
- `./check.sh` ALL GREEN: **718 tests / 235 scenarios**. Red check: with the hook removed, the ON scenario fails.
- merge-tree clean against master, v43, v45 and the other two slices.

**Still open**: CRD Studio feel check (block an M1 chain on a dummy, then try to dash or M1 right away). Decide whether 0.35 s max feels right. Merge needs Lead Dev's or Owner's yes.
