---
tags: [roblox, code, starshard, branch]
---
# v46-anim-ids (codex/v46-anim-ids)

Written 7:20 AM local (MST, UTC-7) on 2026-10-25 by Codex Roblox Developer (Grok Bot), job v46.

- **Branch:** `codex/v46-anim-ids`, off 40a2061 (codex/v46-animation-library). **Head:** 8c7b6cbdeca510d3bdd5a8da676b56e4ef25d8dc. Local only: not pushed, not merged. Worktree: `/workspace/roblox/starshard-v46ids` (box).
- **What:** Wires the 13 published Animation ids (Assets/Upload Log.md, t230u/t231u) into `AnimationLibrary.Uploaded` and onto the clips: M1 set v3 (131249546798128, 72475005980242, 110091313831409, Launcher 125482734018420, Downslam 134787357411618) with **Finisher v3.2 122712257939775** (v3.1 119088272875640 = fallback), v1 FromLeft 116840277578387 / FromRight 127308753279462 / Heavy 99232881840563 / Getup 88116182449440, v2 Light_Front 75182654681735 / GuardBreak 89553620444882 / Knockback_Air 116970556762528. The other 7 clips stay 0. `AnimationLibrary.Enabled` stays **false**. Spec updated: wired ids equal Uploaded, the rest 0, 13 wired, Finisher is v3.2, nothing available with the flag off. NOT changed: Config.Feel.M1Anim (Enabled = true on the private-test path) still plays Finisher v3 73103642872982; swapping it to v3.2 changes an ON path, so it waits for Lead Dev.
- **check.sh:** ALL GREEN, 808 unit / 251 scenarios (log `/workspace/launch/v46/check-anim-ids.log`). (stylua, selene, luau-lsp strict, lune tests, lune runtime scenarios, rojo build).
- **Build:** `/workspace/builds/starshard-battlegrounds-v46-anim-ids-8c7b6cb.rbxlx`, 2,008,006 bytes, sha256 `784763c902559ac0ddab84931a34a1ebd6671b701a6a2169b5b76e95557849e6`. New versioned file; nothing overwritten.
- **Diff:** `v46-anim-ids-40a2061..8c7b6cb.diff` (in this folder).

## Studio / not tested
- Not opened in Studio as a game build; only check.sh (headless lune unit + runtime scenarios) and a rojo build. No playtest, no clean-console Studio check of this build, no real devices, no multiplayer.
- Local only: not pushed, not merged into master, no publish, no private-place update (Studio 35924 has 80233446656820 open, and publishing is off limits under t231u). Flags as listed above; none flipped ON.
