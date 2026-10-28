# codex/v48-hooks

- **Commits:** `c471b69` (7 move v1 ids + AnimHooks, all OFF) → **`03f7c97`** (Finisher v3.3 115882892633379 as M1_4, Owner t241u; v3.2 122712257939775 kept as fallback). Branched off `codex/v47-final` 527cc27. Local only: not merged, not pushed.
- **Changes:**
  - 7 new self-made clip ids (Upload Log, t230u/t231u): BlockHold 125912299117966, BlockPerfectCounter 80272233592907, BreakFree 80257317635176, DashBack 87432238759787, DashFrontStrike 94887856967881, DashSideLeft 122091181882470, DashSideRight 139168298524923. 20/20 library clips now have ids.
  - AnimHooks for Getup, Dash, BlockHold, BlockPerfectCounter, KnockbackAir, BreakFree. **Every hook flag OFF** (`AnimationLibrary.Hooks`; TEMP-only attribute `SSBAnimHook_<name>`). No flag beyond the v47 set is ON.
  - Finisher M1_4 → v3.3 (AnimationLibrary.Uploaded, Config M1Anim set v3, spec).
- **check.sh:** ALL GREEN on both commits (format, lint, strict typecheck, tests, runtime 252 scenarios, rojo build).
- **Builds (new versioned files, nothing overwritten):**
  - `starshard-battlegrounds-v48-hooks-c471b69.rbxlx` sha256 `f353968c5a52a90f0253861711155a2b5e96c0dafb84059dc4b302717ad6749b`
  - `starshard-battlegrounds-v48-hooks-03f7c97.rbxlx` sha256 `e2105df8f6eeaf23e8634f979c765064751e5311909a56e14c5cd86b751a394d`
- **TEMP Studio runs (my own Studio, TEMP copies, never saved):**
  - **v48a** (c471b69, A06 + desktop, 9:29–9:33 AM): CLIPS played=20 fail=0 on both (LoadAnimation + Play, Length > 0, IsPlaying, TimePosition > 0). HOOKSOFF fired nothing. HOOKSON fired BlockHold (track 125912299117966 playing on Block hold), DashFrontStrike, Getup. Console 0/0.
  - **v48b** (c471b69, A06, snap only, 9:34–9:35 AM): dummy really hurt (Skill2 DHIT −10 → hp 90, 23.8 studs off pad), then **snap-back PASS** (hp 100, back 0.00 studs, 3.9 s). Console 0/0. The v46 M1 x4 opening did not hurt the dummy (hp 100).
  - **v48c** (03f7c97): see run result below.
- **Not tested:** BlockPerfectCounter, KnockbackAir, BreakFree, DashBack/Side hooks actually firing; BlockHold vs Stance pose blend; why M1s don't land on dummies in the harness (not root-caused); real devices; multiplayer; felt playtest.
- **Private place 80233446656820:** untouched, still v12 (v47 contents). Hooks are OFF, so v48 has nothing to ship there yet.
- Evidence: box `/workspace/launch/v48/` (harness, harness_b, harness_c, toe, upf), PC `%TEMP%\starshard-v46\v48a|v48b|v48c`, `%TEMP%\starshard-v44\toe-v48`.

## Run result: v48c2 (03f7c97, Finisher v3.3), 2026-10-25 9:53 AM local
- TEMP place `starshard-v46-temp-v48hooks-c2-03f7c97.rbxlx` sha256 b21fa767d3d8f92d474f745feb503e8d1623a844e4defe7441d567d1101019b4 (A06 emulation; harness_c seams). The first try (v48c, cab551e5…) was invalid: the git archive was missing the gitignored generated Net files, so the client errored. Rebuilt with the Net files.
- `CLIP M1_4 id=115882892633379 len=0.500 libLen=0.500 isPlaying=true timePos=0.133 PLAYED`; CLIPS summary played=20 fail=0.
- M1 x4 on Shield fired 4 moves (M1ANIM … SSB_M1_4_Finisher len=0.500; harness logs id=nil for this path, so the in-combo id was not proven from the log).
- FRAMES avg 60.0 fps, p95 18.32 ms. END clientErrors=0 serverErrors=0.
- Evidence: `evidence/v48_evidence.zip` (v48a, v48b, v48c2 lnch + logs + shots), `evidence/toe-v48.zip`, `evidence/v33_upload_id.png`.
