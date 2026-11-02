---
tags: [roblox, code, starshard, branch, combat, feel]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/block-hold
base: 5c8a078 (master)
head: b3199af
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/block-hold` (NOT merged, flag OFF)
Made around 10:52 PM local (MST, UTC-7) on 2026-10-24 by Roblox Dev. Feel target: in TSB/JJS, if you hold block through your own endlag or a stun, you are blocking the moment you're free. Today Starshard drops the press: the client sends SetBlock only when the button changes, so a press refused while busy is lost even though the button is still held.

**Where it is**
- Base: master **5c8a078**. Head: **`b3199af`** (1 commit). Worktree `/workspace/roblox/starshard-blockhold` (box). Local only.
- New: `src/shared/Logic/BlockHold.luau`, `tests/BlockHold.spec.luau` (7 cases), `tests/runtime/blockhold.scenario.luau` (6 scenarios).
- Hooks: 4 one-line or 3-line edits in `src/server/Services/CombatService.luau` (CRD-owned). Exact lines are in Handoffs (22:53 entry).

**What it does**
- `BlockHold.Settings = { Enabled = false, AfterGuardBreak = false }`. The server records the block button for every SetBlock, including the rate-limited release path. When the flag is ON, each server step, a held button on a free fighter calls `FighterState.startBlock`.
- Fairness: a held start never grants a parry (`parryEligible = false`) and keeps the press's own parry lockout, so holding can't be used to fish for parries. A guard break drops the hold (the R029 3 s lockout stays a real punishment) unless `AfterGuardBreak`. A KO drops the hold, so a respawn doesn't come back already blocking.
- Server-only: no wire, client or UI change. Guarding replicates through the existing `syncGuard`. It doesn't overlap the v42 R423 input buffer (that one covers M1 and skills, not block).
- Re-blocking after a dash or a counter swing while the button is still held is intended (matches TSB).
- No visual part, so Low graphics and Reduced Motion are not affected.

**Checks**
- `./check.sh` ALL GREEN: **719 tests / 237 scenarios**.
- Red checks: without the step hook, the 2 ON "held" scenarios fail. Without the release hook, the rate-limited-release scenario fails.
- merge-tree clean against master, `codex/v42-combined`, `codex/v42-r472-aju`, `codex/v43-assets`, `codex/v45-hero-looks-v3`, and the other 3 slices. (The require sits after the FighterState require, not next to BlockedEndlag's, so the two slices don't conflict.)
- Combined scratch (v43 + all 4 slices + the MotionHandover spec patch): ALL GREEN 831/276.

**Still open**: CRD Studio feel check (M1 a dummy, hold F during endlag, confirm the guard comes up with no second press; take a stun while holding). Merge needs Lead Dev's or Owner's yes.
