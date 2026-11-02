---
tags: [roblox, code, starshard, branch]
---
# v46-dummy-snapback (codex/v46-dummy-snapback)

Written 7:20 AM local (MST, UTC-7) on 2026-10-25 by Codex Roblox Developer (Grok Bot), job v46.

- **Branch:** `codex/v46-dummy-snapback`, off 8325517 (codex/v44-feel-v40). **Head:** 80c4bedae67a5a4d3a73baee38d3fa7ebe48d6d9. Local only: not pushed, not merged. Worktree: `/workspace/roblox/starshard-v46dummy` (box).
- **What:** Claude's v39 F1 dummy snap-back: a healed Training Grove dummy (not Moving) more than 3 studs off its pad is put back with placeFighter (`DummyService.luau`). New real-server scenario in `tests/runtime/studio.scenario.luau` (hurt Standing Dummy moved 24 studs with PivotTo, back within 0.5 and at 100 HP after the heal). Mutation check: without the fix the scenario fails. The headless sim doesn't integrate knockback velocity, so the drift is a PivotTo, not a real knock. No flags changed.
- **check.sh:** ALL GREEN, 803 unit / 252 scenarios. (stylua, selene, luau-lsp strict, lune tests, lune runtime scenarios, rojo build).
- **Build:** `/workspace/builds/starshard-battlegrounds-v46-dummy-snapback-80c4bed.rbxlx`, 1,998,387 bytes, sha256 `3dd0f5b00aa247aa42b460c64fac30d4f085e498542564bfb76ed3865fdb87f8`. New versioned file; nothing overwritten.
- **Diff:** `v46-dummy-snapback-8325517..80c4bed.diff` (in this folder).

## Studio / not tested
- Not opened in Studio as a game build; only check.sh (headless lune unit + runtime scenarios) and a rojo build. No playtest, no clean-console Studio check of this build, no real devices, no multiplayer.
- Local only: not pushed, not merged into master, no publish, no private-place update (Studio 35924 has 80233446656820 open, and publishing is off limits under t231u). Flags as listed above; none flipped ON.
