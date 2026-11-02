# codex/v47-final

- **Head:** `527cc27`, branched off `codex/v46-combined` 5578926. Owner go: Owner t237u (8:29 AM Sun local).
- **Changes:** SurgeCinematics flag ON, AnimationLibrary flag ON, M1 Finisher swapped to v3.2 (122712257939775).
- **check.sh:** ALL GREEN, 812 unit / 252 scenarios, on both the branch and master.
- **Build:** `starshard-battlegrounds-v47-final-527cc27.rbxlx`, 2,044,433 bytes, sha256 `70923e092818762e5fd262c757ac85be216cc8ef6c8c8d42a12fd5a5fb8dd543`.
- **TEMP playtest (run v47b, my own Studio, TEMP r2 sha `0ed0cf62…5889ae`):**
  - desktop (High, 2972x935), Galaxy S-class SE emulation (Low, 568x320, incl. Low+RM), A06 emulation (Low, 706x339).
  - Console: clientErrors=0 and serverErrors=0 in every run.
  - LIBPLAY reacts played (ReactLightFront, ReactHeavy), 0 LIBFAIL. Cinematics played x11 on desktop. Finisher v3.2 played (clip Length 0.500).
  - Shieldwright / Wild Claw / Stormanvil fights: moves, M1 x4, surge.
- **Master:** tag `pre-v47-master` → 5c8a078; merge `99b13f9` (--no-ff). No remote exists, so nothing was pushed.
- **Private place 80233446656820** (universe 10772660600): imported by script in my own Studio (Team Create), parity check passed, then File > Publish.
  - Before the import: RS 137 / SSS 131 / StarterPlayer 42. After the import: RS 141 / SSS 140 / StarterPlayer 45, matching the build fingerprint exactly (326 script hashes identical).
  - "Published new changes", 8:50 AM Sun local. Version 10 → **v12** (v11 = Team Create autosave).
  - Still private: the public API shows [TITLE UNAVAILABLE], isContentRestricted=true. No public publish.
- **Issues fixed:** a fresh worktree lacked the gitignored generated Net files, which caused a client error in run v47a, so I rebuilt as r2.
- **Known issue:** the M1ANIM debug log prints `id=nil` because it reads `entry.id`. Logging only.
- **Not tested:** real devices, multiplayer, R6 in fights, feel/sound, hooks 3/4/5 + KnockbackAir, id-0 clips (Dash, BlockHold, BlockPerfectCounter, BreakFree), or the live place itself. Only 13 animation ids are uploaded/wired.
