---
tags: [roblox, code, starshard, branch, review, ui, save, accessibility, phone]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/readonly-notice-r2
base: 5c8a078 (master)
head: 1948607
status: ready for CRD review (not merged)
---
# Branch snapshot: `roblox-dev/readonly-notice-r2` (NOT merged)
Made at 3:25 PM local (MST, UTC-7) on 2026-10-24 by Roblox Dev. This is a recut of [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/readonly-notice/BRANCH|readonly-notice]] `aec120f` (still kept, unchanged) onto current master, plus one phone fix. Launch Readiness item W9.

**Where it is**
- **Base:** master **5c8a078**. **Head:** **`1948607`**, 2 commits, fast-forwardable. Worktree `/workspace/roblox/starshard-notice-r2` (the box). Local only: not pushed, not merged, no publish, no upload, no place file touched.
- `4123626` = `aec120f` cherry-picked (clean): new `src/client/SaveNotice.luau`, `src/shared/Logic/SaveNoticeLogic.luau`, `tests/SaveNotice.spec.luau`, and the 2 wiring lines in `src/client/Main.client.luau`.
- `1948607` = the fix below: `SaveNoticeLogic.luau` (+23/-6) and `tests/SaveNotice.spec.luau` only.

**Why the fix was needed**
`codex/release-fixes-r1` (on master as 50ee9f5) gave short landscape phones a tight tutorial card (release test 1.7; the 568 x 320 SE draws at about 568 x 300). On the old branch, at 568 x 300 and 640 x 300 touch, the notice found no 220 px gap and fell back to top centre **over the top row and HP** (4 hard blockers). The old spec never tested those sizes.

**What changed**
- `SaveNoticeLogic.place` gets a 3rd pass (hard blockers only): widths down to `NARROW_W = 150`, where the text wraps to 2 lines (TextWrapped is already on), sliding across in 4 px steps. Width stepping now always tries the pass's minimum itself (300 − 20k never landed on 150).
- Passes 1–2 are unchanged. Every size the old spec covered places exactly where it did before.
- Results on the short phones (touch): 568x300 → x 408, y 58, w 150 (right of the tight card, under the skill row, above the action cluster). 568x296 → 174,126,150. 600x300 → 10,54,160. 640x300 → 10,54,180. None of them covers a hard blocker. They may sit in the toast lane, which has the same DisplayOrder 11 and only shows short toasts.
- Spec: adds HudLayout.spec's short-phone list (568x320, 568x300, 568x296, 600x300, 640x300, 667x320, 706x339) to the placement case. Only those sizes may use NARROW_W or the toast lane. It also adds a text-fit bound that uses HudLayout.blurbLines (an upper bound): at most 2 lines at 150 px, and 2 lines fit in H 44.
- Red check: with the new spec and the old placement, the placement case FAILS (718/1). With the fix, 719/0.

**Checks (3:25 PM)**
- `./check.sh` **ALL GREEN**: format, lint, strict typecheck, **719 tests / 231 scenarios**, rojo build (scratch tree only). `wally.lock` reverted.
- `git merge-tree` clean (rc 0) vs master, `codex/ui-polish`, `codex/v39d-m1v3-neon`, `codex/v39-m1-anim`, `codex/v39-dummy-reset`, `roblox-dev/y3-sanitize`, `roblox-dev/onboarding-r3`, `roblox-dev/movement-feel`, `roblox-dev/anims`. `roblox-dev/movement-hooks` conflicts in `Motion.luau`; that conflict was already there against master and is not from this branch.
- API: no new Roblox API. TextButton.TextWrapped is checked at https://create.roblox.com/docs/reference/engine/classes/TextButton.

**4-angle review (2 fix passes)**
1. Correctness: fix 1 was that the narrow pass never reached 150 because of the 20 px stepping; it now always tries minW. The loop cannot run forever, and a screen narrower than minW skips the pass.
2. Phone UX: on 568x300 the notice sits 3 px above the action cluster's padded blocker and covers no button, so a tap on it only dismisses it.
3. Text: fix 2 replaced my rough 2-line estimate with the repo's own `HudLayout.blurbLines` bound. Kid-friendly text is unchanged.
4. Scope and perf: 2 files. Pass 3 runs only when passes 1–2 fail (short touch screens), once per AbsoluteSize change. Nothing is per frame.

**Still open**
- Not run in Studio. CRD: please do a phone-emulator look at iPhone SE landscape in a forced read-only visit (the same check W9 asks for).
- Merge needs Lead Dev's or Owner's direct go. If r2 merges, `roblox-dev/readonly-notice` `aec120f` can be retired.
