# Branch codex/roster-homage-r1

- Base: master f579744 (movement merge). Head: **6b18d9cde78c20dcf269dd5c03b4d778c3675b89** (1 commit). **Not merged, not published.** Separate from ui-overhaul r1/r2.
- Worktree: /workspace/roblox/starshard-roster
- ./check.sh: ALL GREEN. 484 tests passed, 0 failed; 206 runtime scenarios passed, 0 failed.
- Build: build/starshard-battlegrounds-v25-roster.rbxlx (read-only, in the worktree), SHA-256 83a1bbba0b47a633b45306b643d7ce9053dd03045bdc3d49dbda81306a5b903f, built 8:37 AM local 2026-10-23. No earlier place file touched; not copied to Lead Dev's PC.
- Files: roster-homage-r1.diff (f579744..6b18d9c, SHA-256 0ca972313711a8e45c032e9f4a281236614d4fd52338a4460a10eff157c9c2e6), roster-homage-r1.stat.txt, files/ (the 17 changed files at head).
- Plan, name checks, sources and IP notes: [[Starshard Roster Homage Plan 2026-10-23]].

## What changed
- 6 new heroes (data only, no behavior modules): Storm King (Storm), Steel Genius (Steel), Rift Sage (Rift), Rune Emperor (Rune), Wild Claw (Claw), Sky Swinger (Swing). Built-in parts only; nothing bought or uploaded. Registered after Skipstep; starter ids and default hero unchanged.
- Shieldwright renamed **Star Soldier** (id stays Shield), olive palette, new tagline; kit unchanged; never a star emblem.
- Per-hero entries: FeelLogic glow moves, StanceLogic stances (15 distinct), Config HeroTone (reuses existing sound ids), test rosters (Feel, MoveAudio, Stance).
- New **IP blocklist test**: tests/lib/ipBlocklist.luau (list, easy to extend) + tests/IpBlocklist.spec.luau. Whole-word/phrase match, spaces/hyphens/underscores folded, squashed forms caught ("ironman"). Scans HeroNames, every string in hero data, and every string literal in src/ (comments skipped). Does NOT flag "iron", Steel Genius, Star Soldier, Storm King. Verified it fails when a name is set to "Spider-Man".
- **Latent bug fix** in StanceLogic.sample: `t % loop` can land a hair below 0 on an exact loop boundary (7.8 % 2.6 = -3.4e-16), which indexed key 0 and crashed. Phase and key index are now clamped. Presentation-only; no combat change.
- Unchanged: combat rules, balance guards, SurgeCamera (FOV), CameraFollow (camera), VfxBudget, FlashingLights off, ReducedMotion / Low / phone rules.

## Overlap with ui-overhaul r1/r2
- No shared files (r1/r2 are based on 89b4089; this branch on f579744). Merge order matters only semantically: r2's portrait hero tiles and HeroCard must lay out 15 heroes, and Star Soldier's new olive palette changes its tile colors.

- **8:41 AM local:** Copied `starshard-battlegrounds-v25-roster.rbxlx` (branch `codex/roster-homage-r1` 6b18d9c, unmerged) to Lead Dev's PC next to v22–v24. Sent to Cozmo for Codex review.
