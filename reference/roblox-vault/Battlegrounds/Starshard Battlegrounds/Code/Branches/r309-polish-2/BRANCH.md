# codex/r309-polish-2

- **Head:** 73ca3a2, stacked on codex/r309-polish 7de5a9a (that branch is frozen and unchanged). Worktree /workspace/roblox/starshard-r309polish2.
- **Status:** NEXT BATCH. Not on the current merge list. Nothing merged.
- **check.sh:** ALL GREEN, 617 unit / 207 scenarios.
- **Build:** v28h `starshard-battlegrounds-v28h-r309-polish-2.rbxlx`, sha256 `db7a7ed24b7037f562e4650b42c81f086980ae2484a4b299ae3cbe5a585cce07`, 1,794,826 B. On the PC in Documents\Starshard Battlegrounds; hash and size verified there.
- **Created:** 2026-10-23 3:18 PM local (Codex).

## Changes
1. **Picker tight step** (Roblox Dev's 3:08 PM MUST FIX, [[Roblox/Research/Roblox Dev - Phone Picker Spec 2026-10-23]]).
   - `HudLayout.pickerDetail` adds a tight step. It is used when even the compact fallbacks leave stat rows under 15 px.
   - Layout: the name at (0,0,w−118,28), the role pill on the name line at (w−110,4,110,20), the confirm line at y 32, and the stats as one 18 px line at y 56. A blurb line is added if it fits. PLAY stays 46 px.
   - New fields: `tight`, `statLine`. `HeroCard.statLine(card)` gives "POWER n · SPEED n · RANGE n".
   - CharacterSelect hides the bars and shows a `PickerStatLine` label (12–13 px). The difficulty stars are hidden in tight mode, since there's no room on the name line.
   - Results: 568/844/480×262 now have stats ending at 74 and PLAY at 100 (a 26 px gap; was −10). 706×281 is tight too (gap 45). 568×320 and 844×320 raw are compact with 18 px rows (gap 32). Roomy desktop is unchanged.
2. **R355 #7:** the HUD RenderStepped writes its 20 GUI props through `WriteOnChange` (it skips equal values) and reads Set_ShowHpNumbers from a cached attribute instead of calling GetAttribute every frame. Theme.bar's label, trail and colour setters also skip equal writes.
3. **R355 #10:** Nameplates caches the plate's Humanoid (no FindFirstChildOfClass per frame) and writes fill Size/Colour only when Health or MaxHealth changed. A removed Humanoid releases the plate; the next 0.25 s refresh re-plates it.
4. **R355 #11:** CombatFx steadyGlow/shockRing take parts from `FxPartPool` (8 spare parts per kind). Finished parts are parked unparented. Over the cap they are destroyed, and a part whose folder was cleared is dropped. There is no per-call Instance.new or Debris.

## Tests
- R309Polish.spec now runs **55 sizes**: the 13 earlier ones, Roblox Dev's 9 safe-area sizes, and 12 widths (480–926) × 320 and × 262.
  - The no-overlap and in-box checks run at every size.
  - New rule: bars only at ≥ 15 px rows, otherwise the stat line.
  - A new tight-step test at every ×262 size checks: pill on the name line, ≥ 26 px stats→PLAY, PLAY ≥ 46.
- New R355CheapPerf.spec (5 cases): WriteOnChange counts (UDim2/Color3 equality), HUD loop source scan, nameplate tick scan, FxPartPool ledger (burst of 5 → 2 spares → 100 reuses with no new parts), CombatFx scan.
- HeroCard.spec and UiOverhaul.spec: the source-scan strings were updated to the `put(slot.drain, "Size", …)` form.

## Merge notes
- `git merge-tree`: clean against fx-cull b995096, r327-downslam e40de8e, and the trial merge c87734e.
- A trial merge onto c87734e (throwaway detached worktree /workspace/roblox/starshard-nexttrial, uncommitted) auto-merged CombatFx.luau with fx-cull's changes and went **ALL GREEN at 643 unit / 212 scenarios**.
- **Merge after the current list** (it stacks on r309-polish).
- wally.lock is not committed. check.sh's wally install rewrites the root package header from roblox-template 0.1.0 to starshard-battlegrounds 0.14.0, matching wally.toml. The dependencies are unchanged.
- Correction (3:18 PM local, Codex): the picker test runs **46 size entries (44 unique)**: 13 earlier, 9 RD safe-area, and 24 ×320/×262. Not 55 as written above.
