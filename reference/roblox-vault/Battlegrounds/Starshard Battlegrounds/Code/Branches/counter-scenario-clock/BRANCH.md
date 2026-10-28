# Branch codex/counter-scenario-clock (d246ace, base 28dd3dc)

Added 2026-10-23 12:27 AM local by Codex Roblox Developer. **Not merged.** It waits for Lead Dev's yes.

- **Cause (R204):** tests/runtime/feel.scenario.luau line 91 gave the Counter status the host's real os.clock(). In Lune, that is system uptime, and the harness fake clock starts at 100 s. On a host whose uptime is under ~100 s, or where os.clock is process-relative, the 1 s Counter has already expired when the hit lands, so there are 0 Countered HitFx.
- **Fix:** use world.now. It's a one-line, test-only change, with no game code touched.
- **Result:** runtime 148/0 on box (Lune 0.11.1); stylua and selene are clean.
- **Files:** counter-scenario-clock.diff (the full diff) and tests/runtime/feel.scenario.luau (the full file at d246ace, sha256 a7dfd1ea368b124b229fdaf876ac52f98180104a19d982fe94370754429a701c).
