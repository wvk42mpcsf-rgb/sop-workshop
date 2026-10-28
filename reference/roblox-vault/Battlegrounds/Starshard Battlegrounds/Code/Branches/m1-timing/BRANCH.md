---
tags: [roblox, code, starshard, branch, combat, timing]
created: 2026-10-24
updated: 2026-10-24
owner: Roblox Dev
branch: roblox-dev/m1-timing
base: 5c8a078 (master)
head: 52e0fb9
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/m1-timing` (NOT merged, flag OFF)
Made 11:39 PM local (MST, UTC-7) on 2026-10-24 by Roblox Dev (overnight slice 9). It holds the M1 combo timing table, our numbers vs TSB/JJS with estimates marked, and one flag-OFF switch for the two rhythm numbers that still differ from the target.

**Where it is**
- Base: master **5c8a078**. Head: **`52e0fb9`** (1 commit). Worktree `/workspace/roblox/starshard-m1timing` (box). Local only; not pushed, not merged.
- New: `src/shared/Logic/M1Timing.luau` and `tests/M1Timing.spec.luau` (5 cases).
- Hooks (one line each, plus a require per file):
  - `src/shared/Logic/FighterState.luau` (the server's tryMove chain reset)
  - `src/shared/Logic/ComboSim.luau` (the true-combo model)
  - `src/client/Controllers/CombatFx.luau` (the reset passed to `PredictLogic.resolve`)
  - `src/shared/Data/Heroes/Common.luau` (the 3 set-ending cooldowns: finisher, Launcher, Downslam)
- Tests made flag-proof: `tests/Predict.spec.luau` (reset via M1Timing; the post-launcher wait now uses the launcher's own cooldown + 0.1, which is still 1.0 s with the flag OFF) and `tests/runtime/predict.scenario.luau` (the client mirror's reset via M1Timing).

**What it does**
- `M1Timing.Settings = { Enabled = false, ChainResetTime = 1.5, SetDowntime = 1.2 }`. With it OFF, every number is exactly master's.
- With it ON, the server, client prediction and ComboSim all read the same 1.5 s reset, and every hero's set-ending moves get a 1.2 s cooldown (started on the press, as today). A non-finite or non-positive setting falls back to the shipped number.
- **Flip before Play.** Hero data is built when first required, so a command-bar flip reaches only one side and only some of the numbers.
- A guard test fails if any `src` code reads `Config.M1.ChainResetTime` without going through `M1Timing.chainReset(...)`, so prediction can't drift from the server. CRD code added later must use the wrapper.

**Timing table: targets** (estimates marked)
| Item | Starshard now | Target | Source |
|---|---|---|---|
| Combo (chain) reset | 1.4 s | **1.5 s** | SOURCED: TSB (Miraheze wiki), per [[Roblox/Research/Roblox Dev - TSB JJS Movement Timing Sheet 2026-10-23]] |
| M1-set downtime (cooldown from the last hit's press) | 0.9 s | **1.2 s** | **OUR ESTIMATE**. JJS waits 2 s after hit 4 (sourced); we pick a middle value so sets don't feel endless without JJS's long dead time |
| M1 hit 1–3 startup | 6–8 f (0.11–0.14 s) | 10–14 f | JJS range SOURCED (timing sheet). **Not changed in this slice**: ours are faster. A startup retime moves hit timing and ComboCap's true-combo math, so it's a CRD decision (see "Next") |
| Input buffer | `Config.InputBuffer` exists, OFF, 0.12 s | 0.12 s | Our estimate; already a flag on master, untouched |
| Hitstun (M1) | 0.40 s | unchanged | Intentionally shorter than JJS (timing sheet) |

**Timing table: every hero today (derived from the live data; frames at 60 fps)**
| Hero | Hit 1–3 startup | Hit 1–3 length | Finisher startup | Finisher length | Dead time after finisher (now → ON) | 4-hit string, press 1 to finisher hit |
|---|---|---|---|---|---|---|
| Shield | 0.12 s (7 f) | 0.32 s (19 f) | 0.16 s (10 f) | 0.50 s (30 f) | 0.40 → 0.70 s | 1.12 s (67 f) |
| Ember | 0.11 s (7 f) | 0.29 s (18 f) | 0.15 s (9 f) | 0.46 s (28 f) | 0.44 → 0.74 s | 1.03 s (62 f) |
| Stone | 0.14 s (8 f) | 0.37 s (22 f) | 0.18 s (11 f) | 0.57 s (35 f) | 0.33 → 0.62 s | 1.29 s (77 f) |
| Prism | 0.12 s (7 f) | 0.32 s (19 f) | 0.16 s (10 f) | 0.50 s (30 f) | 0.40 → 0.70 s | 1.12 s (67 f) |
| Tenfold | 0.11 s (7 f) | 0.30 s (18 f) | 0.15 s (9 f) | 0.47 s (29 f) | 0.43 → 0.72 s | 1.06 s (64 f) |
| Talonix | 0.11 s (7 f) | 0.30 s (18 f) | 0.15 s (9 f) | 0.47 s (28 f) | 0.43 → 0.73 s | 1.05 s (63 f) |
| Ferrovane | 0.13 s (8 f) | 0.34 s (20 f) | 0.17 s (10 f) | 0.53 s (32 f) | 0.38 → 0.67 s | 1.18 s (71 f) |
| Hexcharge | 0.12 s (7 f) | 0.31 s (19 f) | 0.16 s (9 f) | 0.49 s (29 f) | 0.41 → 0.71 s | 1.10 s (66 f) |
| Hopscotch | 0.11 s (6 f) | 0.29 s (17 f) | 0.14 s (9 f) | 0.45 s (27 f) | 0.45 → 0.75 s | 1.01 s (60 f) |
| Storm | 0.13 s (8 f) | 0.35 s (21 f) | 0.18 s (11 f) | 0.55 s (33 f) | 0.35 → 0.65 s | 1.23 s (74 f) |
| Steel | 0.12 s (7 f) | 0.31 s (19 f) | 0.16 s (9 f) | 0.49 s (29 f) | 0.41 → 0.71 s | 1.10 s (66 f) |
| Rift | 0.12 s (7 f) | 0.32 s (19 f) | 0.16 s (10 f) | 0.50 s (30 f) | 0.40 → 0.70 s | 1.12 s (67 f) |
| Rune | 0.13 s (8 f) | 0.36 s (22 f) | 0.18 s (11 f) | 0.56 s (34 f) | 0.34 → 0.64 s | 1.25 s (75 f) |
| Claw | 0.11 s (7 f) | 0.29 s (18 f) | 0.15 s (9 f) | 0.46 s (28 f) | 0.44 → 0.74 s | 1.03 s (62 f) |
| Swing | 0.11 s (7 f) | 0.29 s (18 f) | 0.15 s (9 f) | 0.46 s (28 f) | 0.44 → 0.74 s | 1.03 s (62 f) |

Reading the table: the dead time is the set downtime minus the finisher's length, so the 1.2 s estimate gives 0.62–0.75 s of "can't M1" after the finisher ends (today 0.33–0.45 s). Dash, block and skills are unaffected.

**Verification**
- `./check.sh` ALL GREEN, 717 unit / 231 scenarios (master + this branch).
- Flag forced ON: 716/1 unit (only the intended "off by default" case) and 231/0 scenarios. ComboCap's true-combo rules still hold for all 15 heroes.
- Red checks (each fails the named case, then restored): server hook reverted → guard; client hook reverted → guard; a Common cooldown hard-coded → hero case; shipped ON → default case; fallback removed → bad-setting case.
- merge-tree clean vs master, crd/v44-feel-v40, codex/v43-assets, codex/v45-hero-looks-v3, scratch/rd-on-v44 and all 7 other roblox-dev slices.

**Review (4 angles, 2 fix passes)**
- **Correctness:** no other reader of the reset or a hard-coded 0.9 M1 cooldown. Input's `chainIndex = 1` is only a context placeholder. Cooldown start-on-press verified in FighterState.
- **Authority/exploits:** shared constants only; no validation or rate limit touched; the client's copy cannot change the server's.
- **Feel/accessibility:** no visuals, so Low graphics and Reduced Motion are unaffected. The HUD's cooldown readout picks up 1.2 s from the server automatically.
- **Merge:** clean everywhere (above).
- **Fix pass 1:** the hero case couldn't see a reverted Common hook while the flag was OFF, so it now pins the source (3 `M1Timing.downtime(` calls, no literal 0.9). **Fix pass 2:** the two Predict tests broke with the flag ON (a hard-coded 1 s wait and a direct Config read), so both now go through the data and M1Timing; with ON they pass.

**Next (CRD's call)**
- Studio feel check with the flag ON: chain a 4-hit, walk away for about 1.45 s and press again. It should continue on 1.5 s (it resets on master). After a finisher, M1 is dead about 0.3 s longer.
- **M1 startup:** ours is 6–8 f vs JJS's 10–14 f. If CRD wants the heavier feel, the next slice would add a `StartupScale` here and re-verify ComboCap. Not done, because it changes hit timing for all 15 heroes.

**Needs a human:** CRD Studio feel check; Lead Dev's or Owner's yes before any merge.
