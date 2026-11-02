---
tags: [roblox, code, starshard, branch]
---
# v46-hero-looks-v3b (codex/v46-hero-looks-v3b)

Written 7:20 AM local (MST, UTC-7) on 2026-10-25 by Codex Roblox Developer (Grok Bot), job v46.

- **Branch:** `codex/v46-hero-looks-v3b`, off c3b05a5 (codex/v45-hero-looks-v3). **Head:** e0fb3bf07c4066862f14b6be82fee840b7ec1710. Local only: not pushed, not merged. Worktree: `/workspace/roblox/starshard-v46hero` (box).
- **What:** Claude's 2026-10-25 06:03 HeroLooksV3.luau (sha256 d7ae70b6…) Prism R6 neon fix. The drop matches v45 for 14 heroes; only Prism differed (chest gem no longer Neon), so 2 lit rings fit the R6 cap 2 and R15. Prism header updated; `tests/R287.spec.luau` pin now Ember 3/2, Prism asks 2 and lights 2 on R15 and R6. Data + test only, flags unchanged (all OFF as on c3b05a5).
- **check.sh:** ALL GREEN, 760 unit / 249 scenarios. (stylua, selene, luau-lsp strict, lune tests, lune runtime scenarios, rojo build).
- **Build:** `/workspace/builds/starshard-battlegrounds-v46-hero-looks-v3b-e0fb3bf.rbxlx`, 3,983,050 bytes, sha256 `7899d7886873de756bca21111786cf3e422fb9beac3a2a63deaa79cd5731b478`. New versioned file; nothing overwritten.
- **Diff:** `v46-hero-looks-v3b-c3b05a5..e0fb3bf.diff` (in this folder).

## Studio / not tested
- Not opened in Studio as a game build; only check.sh (headless lune unit + runtime scenarios) and a rojo build. No playtest, no clean-console Studio check of this build, no real devices, no multiplayer.
- Local only: not pushed, not merged into master, no publish, no private-place update (Studio 35924 has 80233446656820 open, and publishing is off limits under t231u). Flags as listed above; none flipped ON.
