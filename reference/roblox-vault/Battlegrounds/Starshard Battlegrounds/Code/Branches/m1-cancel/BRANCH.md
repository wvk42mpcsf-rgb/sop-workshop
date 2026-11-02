---
tags: [roblox, code, starshard, branch, combat, feel]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/m1-cancel
base: 5c8a078 (master)
head: ca379e5
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/m1-cancel` (NOT merged, flag OFF)
Made around 11:00 PM local (MST, UTC-7) on 2026-10-24 by Roblox Dev. Feel target: in TSB/JJS, a landed M1 flows straight into a move ("M1, M1, skill"). Today Starshard makes every M1 play out its full recovery (hits 1-3: 0.32 s swing, hit at 0.12 s) before a skill press is accepted, so true strings feel stiff.

**Where it is**
- Base: master **5c8a078**. Head: **`ca379e5`** (1 commit). Worktree `/workspace/roblox/starshard-m1cancel` (box). Local only.
- New: `src/shared/Logic/M1Cancel.luau`, `tests/M1Cancel.spec.luau` (7 cases), `tests/runtime/m1cancel.scenario.luau` (6 scenarios).
- Hooks: 4 one-line edits in `src/server/Services/CombatService.luau` (CRD-owned). Exact lines are in Handoffs (23:01 entry).

**What it does**
- `M1Cancel.Settings = { Enabled = false, Delay = 0.06, Finisher = false }`. Delay is OUR OWN ESTIMATE (TSB/JJS publish no cancel frames).
- Only a server-confirmed **Hit** from an M1 opens a cancel window, from hit + Delay to the end of THAT swing. A skill press (slot 1-4 or a Surge skill) inside the window ends the swing's recovery early and the skill starts at once.
- Whiffed, blocked, parried, countered and immune M1s keep their full recovery (blocked-endlag even lengthens it), so only a confirm is rewarded.
- Every `FighterState.tryMove` rule still applies (cooldowns, Surge shared lockout, stun, ragdoll, cinematic, KO). A refused skill restores the swing's recovery and the window stays open.
- M1 presses never cancel, so chain timing is unchanged. The finisher, launcher and slam cancel only with `Finisher = true`.
- Review fix: the window is pinned to its own swing (`untilTime`), so a later swing of the same move id (chain reset to hit 1) can't inherit it.
- Known minor: a refused press on a slot clears a stale follow-up record for that slot, as `tryMove` already does for any non-busy press.
- Client: no client change. Local prediction doesn't predict the cancel (PredictLogic sees busy), so the skill pose arrives with the server's MoveFx, about 1 RTT later. If v42's R423 InputBuffer is ON, a press in the last Window seconds is held to the recovery edge, which shortens the cancel. A later client hook could skip buffering while a cancel is open. No visuals, so Low graphics and Reduced Motion are not affected.

**Checks**
- `./check.sh` ALL GREEN: **718 tests / 237 scenarios**.
- Red checks:
  - without the onHit hook, the ON scenario fails;
  - without the settle hook, the cooldown-restore scenario fails;
  - without the `untilTime` guard, the stale-window unit case fails.
- merge-tree clean against master, `codex/v42-combined`, `codex/v42-r472-aju`, `codex/v43-assets`, `codex/v45-hero-looks-v3`, `crd/v44-feel-v40` (8ee0e70), and slices 1-4. The require sits after `Hitboxes`, and `open` sits right after `local t = now()`, so neither touches v42's R439 airborne block.

**Still open**: CRD Studio feel check. M1 a dummy once, then press a skill right after the hit and confirm it fires before the swing ends. Whiff an M1 and press a skill: it should wait. Merge needs Lead Dev's or Owner's yes.
