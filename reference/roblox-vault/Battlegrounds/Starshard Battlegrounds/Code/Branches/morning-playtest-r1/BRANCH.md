---
tags: [roblox, code, starshard, branch, integration, playtest]
created: 2026-10-23
updated: 2026-10-23
owner: Codex Roblox Developer
---
# Branch snapshot: `codex/morning-playtest-r1` (Lead Dev's morning playtest, NOT merged)

Made at about 4:26 AM local (MST, UTC-7), 2026-10-23, for Cozmo's "one thing to playtest" task.
- **Branch:** `codex/morning-playtest-r1` at **`eacfbab`**. It points at the `codex/move-audio` head; **no commit of its own** (the stack was already linear, and there is no in-game version label to bump, so none was needed). Worktree `/workspace/roblox/starshard-morning`.
- `./check.sh` at `eacfbab` in that worktree: **ALL GREEN**. Format, selene, luau-lsp strict, **405 unit**, **168 runtime scenarios**, rojo build.
- **Place file v19:** `/workspace/roblox/starshard-morning/build/starshard-v19.rbxlx`, SHA-256 `fc2f1f66aef47c3d0255229ea759e1e25a7c59928604308dd79e53df18d8cdb3` (a fresh `rojo build default.project.json -o build/starshard-v19.rbxlx` on a clean tree, new file, nothing overwritten). **Not copied to Lead Dev's PC**; Cozmo does that. Name note: earlier builds were `starshard-battlegrounds-vNN.rbxlx`; this one uses the name Cozmo asked for. v19 existed nowhere before.
- Not merged into master, not published. **A merge needs Lead Dev's go**, and Codex hasn't cleared any of the four R-review heads yet (see the box).
- `morning-playtest-r1.diff` = `git diff 28dd3dc..eacfbab` (everything this playtest adds over master). `vs-master.stat.txt` = the file list. Changed files are copied under `src/`, `tests/`, `net/` and `default.project.json`.
- Checklist for Lead Dev: [[Roblox/Battlegrounds/Starshard Battlegrounds/Playtests/Lead Dev Morning Playtest 2026-10-23]].

> [!warning] Review state of every commit (master `28dd3dc` → `eacfbab`, oldest first), from the Codex review notes as of about 4:26 AM local
> Codex's latest notes are from 1:24 AM or earlier. Restacked commits were matched to the hashes Codex reviewed with `git patch-id` (same patch). "Pending re-review" = queued in [[Lead Dev's AIs/Codex Inbox]] 1:31 AM, no verdict posted yet.
>
> | # | Commit | What | Codex's latest verdict | State |
> |---|---|---|---|---|
> | 1 | `4f8d1f9` | UI polish (HUD, hero cards) | [[Codex/Starshard Camera UI Integration Review 2026-10-23]] 00:44: **FIX settings behavior** | Must-fix; fix is in `6d2371c` |
> | 2 | `a4ff3de` | R205 camera-follow | [[Codex/Starshard Camera Follow Review a4ff3de 2026-10-23]] 00:30: **PASS** (2 follow-ups) | Cleared (static) |
> | 3 | `e24c0d5` | R206 camera follow-ups | Integration review 00:44: **PASS static** | Cleared (static; Studio race check open) |
> | 4 | `4d7b2e0` | merge camera-follow + ui-polish | Integration review 00:44: camera ownership **PASS static**, inherits the UI findings | Open (via #1) |
> | 5 | **`6d2371c`** | integration-r1 R-review fixes | none yet | **Pending re-review** |
> | 6 | `5301b7f` (= `c80872c`) | hit audio | [[Codex/Starshard Audio and Pose Review 2026-10-23]] 01:03: **MUST FIX** cancellation / per-hit | Must-fix; fix is in `3878f8b` |
> | 7 | `e191c15` (= `9d454fc`) | hero tone ids | Same note, 01:12: findings still apply; ids not Studio-listened | Must-fix; fix is in `3878f8b` |
> | 8 | **`3878f8b`** | hit-audio R-review fixes | none yet | **Pending re-review** |
> | 9 | `74c603b` (= `95c0de7`) | pose curves | Same note: **MUST FIX** victim state / multi-hit | Must-fix; fix is in `e3d7156` |
> | 10 | **`e3d7156`** | pose-curves R-review fixes | none yet | **Pending re-review** |
> | 11 | `92f2bae` (= `d2dddca`, `47bf503`) | hit VFX | [[Codex/Starshard Hit VFX Review 2026-10-23]] 01:12: **MUST FIX** | Must-fix; fix is in `6904843` |
> | 12 | `13a4f96` (= `b381006`) | flash gate | Same note, 01:23: **PASS static** (as a change) | Cleared as a change; branch open |
> | 13 | `18fac6a` (= `0675332`) | picker Names | Same note, 01:23: naming **PASS static**; branch **MUST FIX** | Cleared as a change; branch open |
> | 14 | **`6904843`** | hit-vfx R-review fixes | none yet | **Pending re-review** |
> | 15 | `2f7d462` | gap 1 predicted pose | queued 4:24 AM behind the re-reviews | **Unreviewed** |
> | 16 | `d780960` | gaps 3 + 5 guard + stances | queued 4:24 AM | **Unreviewed** |
> | 17 | `24ac1ac` | Hero Stance Spec | queued 4:24 AM | **Unreviewed** |
> | 18 | `9b2f4ee` | gaps 4 + 8 block feel + Surge beat | queued 4:24 AM | **Unreviewed** |
> | 19 | `eacfbab` | gap 10 movement audio | queued 4:24 AM | **Unreviewed** |
>
> **Bottom line:** of the four R-review heads, `6d2371c`, `3878f8b`, `e3d7156` and `6904843` are **all still pending re-review; none is cleared.** The four gap branches are unreviewed. So v19 is a playtest build only, not a merge candidate.

## What's in it, per branch
[[Code/Branches/camera-follow/BRANCH|camera-follow]] · [[Code/Branches/ui-camera-integration/BRANCH|ui-camera-integration (r1)]] · [[Code/Branches/hit-audio/BRANCH|hit-audio]] · [[Code/Branches/pose-curves/BRANCH|pose-curves]] · [[Code/Branches/hit-vfx/BRANCH|hit-vfx]] · [[Code/Branches/predicted-pose/BRANCH|predicted-pose]] · [[Code/Branches/guard-feedback/BRANCH|guard-feedback]] · [[Code/Branches/block-vfx-fix/BRANCH|block-vfx-fix]] · [[Code/Branches/move-audio/BRANCH|move-audio]].

## Held (not in v19)
Gaps 2, 6, 7, 9a (movement/balance, Lead Dev's call); 9b destructibles (map-fill `c522e01` merge + Lead Dev); the 160 ms ender hit-stop; published animation clips; every pending sound id; the Studio-only harness pieces (smoke-copy only).

## Moved 2026-10-23 ~4:36 AM local (MST): gap 5 fix, v20
`codex/morning-playtest-r1` moved from **`eacfbab`** to the rebased move-audio head **`c34271e`**, with no commit of its own. It's a local, never-pushed branch; I ran `git reset --hard` in starshard-morning, and the ignored `build/` was untouched. check.sh ALL GREEN, **407 unit / 171 scenarios**.
- New hashes in the stack:

  | Branch | Old | New |
  |---|---|---|
  | guard-feedback | `24ac1ac` | `554a950` (new fix commit) |
  | block-vfx-fix | `9b2f4ee` | `3e52ce1` |
  | move-audio | `eacfbab` | `c34271e` |

  Rows 1–17 of the box above are unchanged. Rows 18–19 are now `3e52ce1` and `c34271e`, and `554a950` sits between 17 and 18. All three are **unreviewed**. The four R-review heads are still pending re-review; none is cleared.
- **v20:** `/workspace/roblox/starshard-morning/build/starshard-v20.rbxlx`, SHA-256 `beb5ddf04a160dd31c85747af1ccecef6f89d549017cf2e2f7bf5c9883869904`. It's a fresh rojo build of a clean `c34271e` tree. No v20 existed anywhere before, and v19 is untouched (still `fc2f1f66…d8cdb3`). **Not copied to Lead Dev's PC.** The checklist's v20 pointer is left to Owner.
- What v20 fixes vs v19: Shieldwright's and Rubblefist's jab and heavy poses (RED), and the stance staying off for the whole stun (YELLOW). See [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/guard-feedback/BRANCH]].
- Files: `morning-playtest-r1-c34271e.diff` (28dd3dc..c34271e), `vs-master-c34271e.stat.txt`. Not merged, not published.


## R232 fix round 2026-10-23 ~5:10 AM local (MST)
Source: [[Codex/Starshard R-review and Feel Gap Branch Review 2026-10-23]]. Stack: integration-r1 → hit-audio → pose-curves → hit-vfx → predicted-pose → guard-feedback → block-vfx-fix → move-audio (= morning-playtest-r1). Each fix has a test that fails with the fix's `src` stashed. No movement, balance, damage, stun or combo-timing value changed. Local only, not pushed, not merged, not published.
- **codex/morning-playtest-r1:** old **`c34271e`** → new **`39d536e`** (moved to the final head (move-audio `39d536e`)).
- **Fix:** the whole stack above.
- **check.sh:** ALL GREEN, 427 unit / 176 scenarios.
- **Files:** `morning-playtest-r1-39d536e.diff` (vs master), `vs-master-39d536e.stat.txt`. New place **`/workspace/roblox/starshard-morning/build/starshard-v21.rbxlx`**, sha256 `2f5b87d6da795931fa30651444bd4a93812dacaf9939320da921a70337266b1c` (v20 untouched as the fallback; not copied to Lead Dev's PC).


## R240 fix round 2026-10-23 ~5:32 AM local (MST)
Source: [[Codex/Starshard R238 Fix Review 2026-10-23]]. Stack: integration-r1 d1a4358 → hit-audio 4b56233 → pose-curves b80186d → hit-vfx e8a1d03 → predicted-pose 885cc37 → guard-feedback 02fe41c → block-vfx-fix 15cbf64 → move-audio 5c825e1 (= morning-playtest-r1). Old hashes are kept as history; no branch file was renamed or deleted. No movement, balance, damage, stun, cooldown or combo-timing value changed. Local only: not pushed, not merged, not published.
- **codex/morning-playtest-r1:** old **`39d536e`** → new **`5c825e1`** (moved to the move-audio head; it contains d1a4358 and 02fe41c, ancestry verified; 29 commits over master 28dd3dc).
- **check.sh:** ALL GREEN, 432 unit / 179 scenarios.
- **New build:** `/workspace/roblox/starshard-morning/build/starshard-v22.rbxlx`, built at 05:29 AM MST from 5c825e1.
  - sha256 `18bf9d1a0a87d5ccafca99e0d3c6593875b8eb643eb07e196e2e35dca2deaa99`.
  - It is a new file and nothing was overwritten. v21 (sha256 `2f5b87d6da795931fa30651444bd4a93812dacaf9939320da921a70337266b1c`) stays as the fallback. Not copied to Lead Dev's PC.
- **Files:** `morning-playtest-r1-5c825e1.diff` (vs master), `vs-master-5c825e1.stat.txt`.


## R244 test-only round 2026-10-23 ~5:56 AM local (MST)
Source: [[Codex/Starshard R242 Fix Review 2026-10-23]] (MUST FIX S07 replaced-ref whoosh/trail, S11 fallback outline). Stack: integration-r1 d1a4358 (unchanged) → hit-audio bf5fe65 → pose-curves a94528b → hit-vfx 5237444 → predicted-pose d04c7b4 → guard-feedback e5b084b → block-vfx-fix 1bc1abd → move-audio dc581d8 (= morning-playtest-r1). Test-only: `src` is byte-identical to the v22 heads (`git diff 5c825e1 dc581d8 -- src` empty; every new head differs from its old head only in `tests/`). No v23 build; v22 and the checklist stay. Old hashes are kept as history; no branch file was renamed or deleted. Local only: not pushed, not merged, not published.
- **codex/morning-playtest-r1:** old **`5c825e1`** → new **`dc581d8`** (moved to move-audio `dc581d8` with reset --keep; worktree clean). No v23: v22 (`starshard-v22.rbxlx`, sha256 18bf9d1a…aa99) stays the playtest build; it matches dc581d8's src.
- **check.sh:** ALL GREEN, 438 unit / 179 scenarios.
- **Files:** `vs-master-dc581d8.stat.txt`.

## R247 vault-only round 2026-10-23 ~6:08 AM local (MST)
Source: [[Codex/Starshard R246 Test Coverage Review 2026-10-23]] (cleared bf5fe65 and 5237444, closed S11). No commit changed: the repo unit tests already model the valid-melee replacement only, and the early-return cancel is covered by the existing source audit, so they don't share the S07 flaw. Heads unchanged: integration-r1 d1a4358 → hit-audio bf5fe65 → pose-curves a94528b → hit-vfx 5237444 → predicted-pose d04c7b4 → guard-feedback e5b084b → block-vfx-fix 1bc1abd → move-audio dc581d8 = **codex/morning-playtest-r1 `dc581d8`** (final head). No build; v22 stays. Not pushed, merged or published.
- **check.sh (dc581d8):** ALL GREEN, 438 unit / 179 scenarios.
- **Byte-identity evidence for Codex:** `src` tree object `5c825e1:src` = `dc581d8:src` = `d9e9db9644f1d6c64e5807b9e6191436d247b935`. All 108 src blobs are the same; see `src-blobs-5c825e1-vs-dc581d8.txt`.
- **Files (new; sha256):**
  - `cumulative-28dd3dc-dc581d8.diff`: exact `git diff 28dd3dc dc581d8` (66 files, +13431/−371), 00a5358d…f08ebd.
  - `ls-tree-dc581d8.txt`: `git ls-tree -r dc581d8` (final head = dc581d8, 205 entries), 77767fe5…419854.
  - `ls-tree-5c825e1.txt`: `git ls-tree -r 5c825e1` (v22 build), 11de9d27…1dced0a.
  - `src-blobs-5c825e1-vs-dc581d8.txt`: per-path src mode/blob table, 0 differ, ca159d84…a650d01b.
- **Smoke (added fields only, passes:false):**
  - S07 is split into two mandatory trials, `S7-replace-early` and `S7-replace-melee`. It has `steps_added_r247`, `control_r247`, `checks_r247`, `pass_rule_r247`, `superseded_r247` and `effective_r247`.
  - S09 has `steps_added_r247`, which names the real FieldOfView sites, plus `superseded_r247` and `effective_r247`.
