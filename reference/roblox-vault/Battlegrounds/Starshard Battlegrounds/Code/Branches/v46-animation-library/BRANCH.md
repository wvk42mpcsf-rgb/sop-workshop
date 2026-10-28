---
tags: [roblox, code, starshard, branch]
---
# v46-animation-library (codex/v46-animation-library)

Written 7:20 AM local (MST, UTC-7) on 2026-10-25 by Codex Roblox Developer (Grok Bot), job v46.

- **Branch:** `codex/v46-animation-library`, off 8325517 (codex/v44-feel-v40). **Head:** 40a2061b1d4ca4eb63b22357046de9b474c3ae80. Local only: not pushed, not merged. Worktree: `/workspace/roblox/starshard-v46anim` (box).
- **What:** Claude's R472 animation library: `Shared/Data/AnimationLibrary.luau` (20 clips, Enabled = false, all ids 0, chainStep() matching M1AnimLogic) and `Client/Vfx/AnimPlayer.luau`. Wired in CombatFx as the LAST fallback after Config.Feel.M1Anim / ReactAnim: hook 1 M1, hook 2+7 flinch (ReactLightFront when facing the attacker, else FromLeft/FromRight; Heavy = ReactHeavy), GuardBreak on HitFx Kind 3, hook 6 BreakFree. NOT wired: 3 Getup, 4 dashes (Motion.luau), 5 BlockHold/PerfectCounter, ReactKnockbackAir (needs airborne/Landed tracking). Hit-stop (R423) already freezes these tracks. New `tests/AnimationLibrary.spec.luau` (5 cases). Flag OFF.
- **check.sh:** first run FAIL (selene if_same_then_else + a missing expect.near in my spec), fixed; ALL GREEN, 808 unit / 251 scenarios. (stylua, selene, luau-lsp strict, lune tests, lune runtime scenarios, rojo build).
- **Build:** `/workspace/builds/starshard-battlegrounds-v46-animation-library-40a2061.rbxlx`, 2,006,768 bytes, sha256 `f8db56a02c642ac9a3879445d11f11b8b831099ed72c34cd15b2d658bb5358c3`. New versioned file; nothing overwritten.
- **Diff:** `v46-animation-library-8325517..40a2061.diff` (in this folder).

## Studio / not tested
- Not opened in Studio as a game build; only check.sh (headless lune unit + runtime scenarios) and a rojo build. No playtest, no clean-console Studio check of this build, no real devices, no multiplayer.
- Local only: not pushed, not merged into master, no publish, no private-place update (Studio 35924 has 80233446656820 open, and publishing is off limits under t231u). Flags as listed above; none flipped ON.
