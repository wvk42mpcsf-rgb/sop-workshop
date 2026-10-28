# v44-r444-resume (codex/v44-r444-resume)

- **Branch:** `codex/v44-r444-resume`, from v42-combined `d4d6b3c` (the R472 rerun baseline tree, so the port is against the current behavioral tree, not the v43/v44 audio branches). **Head:** `5a2e317019507b50c7182c34dbd260326ac446a9`. Local only: not pushed, not merged.
- **Change:** R444 drop ported by hunk (current Feel.luau was byte-identical to the drop's frozen reference, so the callback hunk applied as-is; Config got only the 2-line flag, not the drop's whole Config). `Config.Feel.HitStopResume = { Enabled = false }` (default OFF in saved source). Plus `tests/HitStopResume.spec.luau` (9 actual-Feel cases).
- **Hashes:** Config `c7dcd176…0f36`, Feel `ab384853…875f`, spec `b9d3b664…cb8a`.
- **check.sh:** OFF (saved source) ALL GREEN 805 passed / 251 scenarios, all 9 R444 cases PASS (`check-5a2e317-off.log`). ON (flag flipped in a throwaway /tmp clone only, not committed) ALL GREEN 805 / 251 (`check-5a2e317-on-tempclone.log`).
- **Build:** `/workspace/builds/starshard-battlegrounds-v44b-r444-resume-5a2e317.rbxlx`, sha256 `4ada92c4f05f51e85f6e69a482200f602049e3d25305cbc0c26104a1f463d5db` (flag OFF).
- **Callers audit:** no product code replays a track at speed 0 or uses `AdjustSpeed(0)` outside Feel (grep of src/client); M1Anim plays `Play(FadeIn, 1, speed)` with a computed nonzero speed.
- **Studio engine probe (TEMP place, runtime flag toggle only):** see "Studio results" below. Final place `starshard-v44-tmp-r444d-5a2e317.rbxlx` sha256 `0150a2eec913b79c49372bb7c7128aed57957bda38533df464fe51f406cc2a00` (r444 cce4569d…, r444b 2e6c62f4…, r444c 0b58afbc… are superseded).
- **Not done:** observer client, 30 FPS cap, measured low/high RTT matrix (owner client only, default FPS). R447/R449/R451 are not ported (not in v42; need composed hunks + combined runtime controls).
- **Promotion:** stays OFF. Needs owner go after reviewing the Studio rows.

## Studio results (r444d, 2026-10-24 11:40 PM local, VALID)
- 76 PASS and 2 FAIL. Both FAILs are H9, OFF and ON: the probe does an exact float compare on newSpeed 0.900, and the behavior is correct. Probe bug, not product.
- **Discriminating rows:** H2c (zero-speed replay `Play(0.05,1,0)`), H2d (replay at the observed speed 0) and H6 (real overlap: hitStop, a zero replay at +0.06, then a second hitStop at +0.08).
  - **OFF:** expirySpeed stays at 0, so the track stays frozen.
  - **ON:** it restores 1.25, releasing after about 0.133 s, or about 0.235 s for H6.
- H2a (the M1Anim-style product replay) and H2b (default args) are the same OFF and ON, so the shipped path doesn't hit the bug today. **R444 is a defensive candidate and stays OFF.**
- FPS 58 on the owner client, game errors 0.
- r444c had a wrong `Config.M1Anim` path. It was fixed to `Config.Feel.M1Anim` and rebuilt as r444d. r444c's SERVER-LOADED miss was a one-off flake.
- Rows: `Code/Branches/v44-temp-runs/r444d.rows.txt`.
