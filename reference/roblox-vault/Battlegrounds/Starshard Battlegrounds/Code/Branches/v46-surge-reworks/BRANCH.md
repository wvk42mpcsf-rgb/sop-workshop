---
tags: [roblox, code, starshard, branch]
---
# v46-surge-reworks (codex/v46-surge-reworks)

Written 7:20 AM local (MST, UTC-7) on 2026-10-25 by Codex Roblox Developer (Grok Bot), job v46.

- **Branch:** `codex/v46-surge-reworks`, off 8325517 (codex/v44-feel-v40). **Head:** 4004e6a192d6b2dcca8d4eadf923f4b6facfaf21. Local only: not pushed, not merged. Worktree: `/workspace/roblox/starshard-v46surge` (box).
- **What:** Claude's Surge finisher reworks (Spec v40 §4), data only: Shield Sunrise Barrage (2 bashes + rising buckler, rush 3), Claw Frenzy Rake (rush 8 lunge, 3 rakes + upward rake), Storm Thunder Volley (12x12 spin pulls 25/18 + 7x14 sky-bolt). Totals unchanged 19/19/17. `hits = {…} :: {Types.Hit}` on Sunrise Barrage and Thunder Volley for strict typecheck (first run failed typecheck on mixed per-hit box/pull). Flags unchanged. Not done: Claude's VFX pairing note (Launch style on the last hits, M1 smear on Claw's lunge); not run on the hit-ledger branch (not on this base).
- **check.sh:** first run FAIL (typecheck), fixed; ALL GREEN, 803 unit / 251 scenarios. (stylua, selene, luau-lsp strict, lune tests, lune runtime scenarios, rojo build).
- **Build:** `/workspace/builds/starshard-battlegrounds-v46-surge-reworks-4004e6a.rbxlx`, 1,997,782 bytes, sha256 `6d5fa669636816127e45fe988fc7e90d5d94b11af166b60755174af0b18e1118`. New versioned file; nothing overwritten.
- **Diff:** `v46-surge-reworks-8325517..4004e6a.diff` (in this folder).

## Studio / not tested
- Not opened in Studio as a game build; only check.sh (headless lune unit + runtime scenarios) and a rojo build. No playtest, no clean-console Studio check of this build, no real devices, no multiplayer.
- Local only: not pushed, not merged into master, no publish, no private-place update (Studio 35924 has 80233446656820 open, and publishing is off limits under t231u). Flags as listed above; none flipped ON.
