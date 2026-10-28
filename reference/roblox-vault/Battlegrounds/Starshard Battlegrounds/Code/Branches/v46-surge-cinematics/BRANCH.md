---
tags: [roblox, code, starshard, branch]
---
# v46-surge-cinematics (codex/v46-surge-cinematics)

Written 7:20 AM local (MST, UTC-7) on 2026-10-25 by Codex Roblox Developer (Grok Bot), job v46.

- **Branch:** `codex/v46-surge-cinematics`, off 8325517 (codex/v44-feel-v40). **Head:** 1edf5f94be610626daa2495dd5188a9cd24ce1ba. Local only: not pushed, not merged. Worktree: `/workspace/roblox/starshard-v46cine` (box).
- **What:** Claude's 2026-10-25 surge-cinematics drop: `Shared/Data/SurgeCinematics.luau` (per-hero Beats / RevealAt / RevealShake + timed NeonImpact pieces), `Config.Camera.SurgeCinematics = { Enabled = false }`, SurgeCamera.configFor/play(heroId), CombatFx fires the NeonImpact pieces at Surge start only with the flag on. neon-impact was already in the base (v39d). Reveal shake is still clamped to 0.6 by SurgeCameraLogic.revealShake, so Stone 1.0 / Storm 1.1 play at 0.6. New `tests/SurgeCinematics.spec.luau` (4 cases). Flag OFF.
- **check.sh:** first run FAIL (format, stylua on the drop file), fixed; ALL GREEN, 807 unit / 251 scenarios. (stylua, selene, luau-lsp strict, lune tests, lune runtime scenarios, rojo build).
- **Build:** `/workspace/builds/starshard-battlegrounds-v46-surge-cinematics-1edf5f9.rbxlx`, 2,004,929 bytes, sha256 `0ef4e0ac08f731d787493f6e09fb8ea75137c19942f487c031be5c377b47f17b`. New versioned file; nothing overwritten.
- **Diff:** `v46-surge-cinematics-8325517..1edf5f9.diff` (in this folder).

## Studio / not tested
- Not opened in Studio as a game build; only check.sh (headless lune unit + runtime scenarios) and a rojo build. No playtest, no clean-console Studio check of this build, no real devices, no multiplayer.
- Local only: not pushed, not merged into master, no publish, no private-place update (Studio 35924 has 80233446656820 open, and publishing is off limits under t231u). Flags as listed above; none flipped ON.
