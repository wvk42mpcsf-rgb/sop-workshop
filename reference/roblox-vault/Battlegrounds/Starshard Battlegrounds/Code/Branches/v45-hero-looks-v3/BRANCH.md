---
tags: [roblox, code, starshard, branch]
---
# v45-hero-looks-v3 (codex/v45-hero-looks-v3)

Written 10:44 PM local (MST, UTC-7) on 2026-10-24 by Codex Roblox Developer (Grok Bot), job R481.

- **Branch:** `codex/v45-hero-looks-v3`, off `codex/v41-hero-looks-v2` @ e1e73b4. **Head:** c3b05a5. Local only: not pushed, not merged. Worktree: `/workspace/roblox/starshard-v45looks` (box).
- **What:** Claude's R465/R466 hero avatar v3 (`Code/drops/2026-10-24-hero-avatars/HeroLooksV3.luau`, sha256 379bb379…46f0, the same bytes the R481 review audited). Only the `palette` and `gear` fields were ported into the 15 `src/shared/Data/Heroes/<Id>.luau` files. Everything else (aura, moves, stats, ids, names) is unchanged. Feature flags are as on e1e73b4, all OFF. The logo text is untouched (Starshard Battlegrounds).
- **Data:** 15 heroes with 337 gear parts (+163 vs v2) and 30 Neon requests. Palettes are identical to v2. The diff only adds lines, because v3 = v2 + extra gear (pauldrons, cuffs, knees, buckles, capes, own emblems).
- **Verify** (`/workspace/launch/v45/verify.txt`, script `verify_port.py`): 15/15 heroes have palette+gear byte-equal to the drop (whitespace/comma normalized). `SteelSafePalette` does not appear in src.
- **Steel:** keeps the crimson v2 palette (Lead Dev's pick). `Looks.SteelSafePalette` is NOT ported and is never in a roster loop; it stays only in the vault drop. Steel's header says so.
- **Ember/Prism neon fix (R481 review item):** the drop header claims "neon <= floor(10% x (body + gear)) on R15 and R6". That is false for these two. Each asks for 3 thin Neon pieces, and the R6 cap is floor(0.1 x (6 + 22)) = 2 for Ember and floor(0.1 x (6 + 23)) = 2 for Prism. I chose to **correct the text** and not cap the data, as the review advised: `HeroLook.neonPlan` already demotes extras, so no schema change was needed. The Ember and Prism headers now say "Raw data is NOT within both caps":
  - **Ember R6:** the 2 thinnest chest cracks stay lit; the belt line goes plain.
  - **Prism R6:** the chest gem and right forearm ring stay lit; the left ring goes plain. ⚠️ This leaves Prism's R6 look slightly lopsided, which is design-review material for Claude/Lead Dev. The live game spawns R15 only, so players don't see the R6 look today.
- **Test change:** `tests/R287.spec.luau` had a Storm pin, "Storm R6 at most 1 Neon of 13", tied to v2's 13 gear parts. v3 Storm has 26, so its R6 cap is 3. The pin now checks the rig rule (`neonCap(6, 7) == 1`), plus Ember/Prism lighting 3 on R15 and 2 on R6.
- **check.sh:** ALL GREEN (stylua, selene, luau-lsp strict, 760 tests passed / 0 failed, 249 runtime scenarios passed / 0 failed with 75054 simulated frames, rojo build). Log: `/workspace/launch/v45/check.log`.
- **Build:** `/workspace/builds/starshard-battlegrounds-v45a-hero-looks-v3-c3b05a5.rbxlx`, 3,983,086 bytes, sha256 `a3e1c9e965f269fc7df2fc28d993e68057d9936b3228e627032c49246a868f18`. It is a new file; nothing was overwritten. No upload and no publish.
- **Holds carried from R481:**
  - Mobile transparency: Prism has 4 transparent parts, Rift 2. The A06 class needs a real-device look.
  - Real phone FPS and touch are not tested.

## Files

- `src/shared/Data/Heroes/*.luau` (15 files)
- `tests/R287.spec.luau`
- `v45-hero-looks-v3-e1e73b4..c3b05a5.diff` (in this folder)

## Studio results

**Studio passes (TEMP copies only):** 3 runs on Dev-PC, 2026-10-25 12:17–12:52 AM local. Each run used my own Studio instance and was closed without saving. There were no uploads, no publish and no place update, and the release build's flags are OFF.

**TEMP builds** (branch c3b05a5 plus TEMP harness/seams, never release builds):
- run1 (full pass): `/workspace/launch/v45/starshard-v45-temp-c3b05a5.rbxlx`, sha256 d6c676806ec9e2627acf3f17396633128a33d5cc043fb50d01ca6eba1f686c8f
- run2 (KO/respawn redo): `/workspace/launch/v45/starshard-v45-temp-ko-c3b05a5.rbxlx`, sha256 79088869776be179a53a6e4e7de8408d31b77d437b89e16be3628d33ea5c2b66
- run3 (lineup photos redo): `/workspace/launch/v45/starshard-v45-temp-lineup-c3b05a5.rbxlx`, sha256 56b09468491f45605b5043be647c69e152d64f0fb93d07df4b3c83106bb0bf2a

**Devices:** Studio emulation of desktop (2972×935), iPhone SE-class (568×320, auto Low) and Galaxy A06 (706×339, auto Low).

| Check | Result | Evidence |
|---|---|---|
| R15 | PASS. All 15 heroes have full gear (gear n/n welded), and the neon count matches neonPlan. Ember and Prism light 3 (cap 3). 96/96 server spawns were OK (26–35 ms) with 0 gear mismatches. | run1 `lnch.txt` (RIG R15, S fight), `desktop_lineupR15_run3.jpg`, `desktop_lineupR15_zoom_run3.jpg` |
| R6 | PASS (static lineup). 15/15 R6 rigs are built with CreateHumanoidModelFromDescription(R6) plus the real HeroLook.apply. All gear is welded and LINEUP bad=0. Ember and Prism light **2** (cap 2), matching the corrected text. The live game is R15-only, so R6 can't be played. | run1 + run3 `lnch.txt` (RIG R6), `desktop_lineupR6_run3.jpg`, `desktop_lineupR6_zoom_run3.jpg` |
| Phone Low | PASS. SE and A06 boot at tier=Low. Fight (15 heroes) and picker (15) passes ran on Low; FRAMES fightLow is 60 fps, p95 ≤18 ms (emulated on a PC). | `sheets/se_*`, `sheets/a06_*` |
| Settings | PASS on all 3 devices: the panel opens and closes. | `desktop_settings.jpg`, `se_settings.jpg`, `a06_settings.jpg` |
| Motion | PASS. Desktop forced Low + Reduced Motion (tier=Low rm=true), then a fight pass over all 15 and a picker pass. Gear and neon are unchanged. | `sheets/desktop_fightLowRM_sheet.jpg`, `sheets/desktop_pickerLowRM_sheet.jpg` |
| Preview | PASS. The picker preview shows each hero's v3 look, with previewMs 23–55 across devices (75 picks per device). 3 fast cycles leave 1 stage model and gear 21/21 (CLEANUP OK, no leak). | `sheets/*_picker_sheet.jpg`, `sheets/*_pickerLow*_sheet.jpg` |
| KO/respawn | PASS (run2). On 3 devices × Ember/Prism, a KO through the kill plane respawns after 3.1 s as a new rig with the same hero, gear 22/23 and neon 3. | run2 `lnch.txt`, `*_koback_*_run2.jpg` (KO-feed account name redacted) |
| Load timings | Picker opens at gameTime 0.53–0.75 s (waited 268–738 ms). HeroLook.apply takes 0.45 ms avg (R15) and 0.53 ms avg (R6). Hero spawn takes 26–35 ms. Picker preview takes 23–55 ms. | run1 `lnch.txt` |
| Frame time (emulated) | 60 fps on every sample: picker, fight, fightLow/LowRM and a lineup of 30 rigs. Max frame 20.4 ms. | run1/run3 `lnch.txt` FRAMES |
| Console | Clean. clientErrors=0 and serverErrors=0 on every device and run, with no game script errors. The only noise is stock engine/HTTP 403 lines for an unpublished place. | run1–3 `logs/*.log` |

**Harness notes (honest):**
- run1 KO set Humanoid.Health=0, which CombatService overwrites from state.hp every tick, so no KO happened (respawned=false). That was a harness bug, not a game bug. run2 redid KO through the real kill plane and passed.
- run1's lineup photos used a Scriptable camera, which CameraFollow (R205) reverts, so those photos were dropped. run3 re-shot the rows in front of the player.
- run3's close-ups at 11 studs were hidden behind the player and were dropped; use the zoom crops instead.
- The fight shots use the game camera behind the player, so the Standing Dummy often hides the hero. Look evidence = picker sheets, lineups, KO-back shots; fight evidence = server/client counts.

**Not tested:** real touch input, real phones (FPS/thermals), real devices of any kind, multiplayer/other players seeing the looks, R6 in live play (the game is R15-only), and published or live-server behavior.

**Flags for Owner/Lead Dev:**
- Prism's R6 look is lopsided: the left ring goes plain.
- Ember's belt line goes plain on R6 (as documented).
- Mobile transparency hold: Prism has 4 transparent parts and Rift has 2.
- On the SE-size picker the hero cards cover part of the preview hero. This is the existing picker layout and outside this job.

Screenshots: [[Roblox/Battlegrounds/Starshard Battlegrounds/Screenshots/v45-hero-looks-v3/index]]. Raw run logs: `/workspace/launch/v45/studio/run{1,2,3}/`.
