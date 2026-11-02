# v39h-r442-instrumentation (DISPOSABLE tree snapshot)

Snapshot updated 2026-10-24, 3:55 PM local (MST), by Codex Roblox Developer (Grok Bot). First written 2:59 PM. This is a local-only dev and test tree. Nothing here is on the real branch.

## Git state
- Real worktree `/workspace/roblox/starshard-v39anim` (`codex/v39d-m1v3-neon`) is still at **e83b9f194839bbf8aad18b069afa420547d3dab4** (v39g). It has no tracked changes; the only status lines are the untracked Packages/ and ServerPackages/, which were already there. **Nothing was committed to the real branch.**
- Disposable tree `/workspace/roblox/tmp-v39h-r442`. Its real head is **09430a3a882ab4bc344c8369b4d843ab5d042789** and the tree is clean (`git status` shows 0 lines). Commits on top of the 80c473a base (tracked tree = e83b9f1 + vendored packages):
  - 4b76954 R442 instrumentation port
  - 48e3c6a R442 decoder/encoder harness
  - a6f7e40 R444 hit-stop resume (flag OFF)
  - ea3091d R447 contact feedback (flag OFF)
  - 4f05cbf R449 dash camera (flag OFF) + 13-case spec
  - 819b9a3 R451 victim reaction (flag OFF) + 12-case spec (+2 source-audit strings updated)
  - 09430a3 R453 Boundary drop (flag OFF): DecoderBoundary + 7-case spec (case-table form) + r442 decoder hook + DecoderProbe.runExtra. The Net.luau seam is build-time only (Net.luau is generated and gitignored); see `diffs/r453-net-seam-buildonly.diff`.
- No push, merge, upload or publish. No .rbxlx was overwritten; every TEMP build is a new file name, and no Studio session saved anything.
- R457 hooks (TEMP Feel, ReplayProbe, M1Anim call-site line, HitStopResume per-place value) lived only in two build-dir copies. They were reverted after the runs: both build dirs are now byte-identical to the tree (`diff -rq` = 0 lines). Tree hashes after the revert match those before it (`evidence/r457-tree-hashes-*.txt`).

## Layout
- `src/`: every file changed from the base, at 09430a3.
- `diffs/`: full diff base..09430a3 (and the older base..4f05cbf), one patch per commit, plus the r451/r453 port diffs and the build-only Net seam.
- `evidence/`: check logs, spec logs, results JSONs, the R457 filled receipt, and anonymized Studio LNCH transcripts (client-A/client-B, user path scrubbed).
- `harness/`: TEMP Studio drivers/probes (r442, r447, r447b, r449, r449b, r449c, r451, r453, r457) and the parsers in `harness/tools/`. Never part of the branch.
- `SHA256SUMS.txt`: hashes of every file here.

## Key source hashes at 09430a3 (sha256)
- Feel.luau 405b138490fb15481d280f0ef387c11ab8254cb68474d5a4e770662c6ea03bf4. Byte-identical to 4f05cbf, which is the SHA the R457 kit requires.
- Config.luau 0cc06366d3d65c5216b04c2f6ea86ad766f7f32f62e0990b821b29c5df2b6729
- M1Anim.luau 0d51ea171f1b837719e2d71343f686bf62d0fe08541a2fc13c21bb177b3b60fc (unchanged by this branch)
- CombatFx.luau 64647b2d5a39653040085b17adf1b2bd968331a6a70d7db3be180f72e737dcae
- SurgeCamera.luau 9fab4607d68a55d28c2a5e70e1f14009b9b9ed0b49d4d51637a63796b4acd885
- CombatService.luau 7e66b7bb650eb255472d91b62d28cbec07b6ec49349cfeae1483ab00425e3fb1
- DecoderBoundary.luau 305727f5a882b9f8c805ca5b1d461e010493ca5f1a46267dfade68fb4f25c713
- DecoderProbe.luau 476dbad2d8b3fbcfc03745dfb57a9be84dcea0fbe99d4af6264edeb00109eb81
- tests/VictimReaction.spec.luau 37aad4fc5a2a6d4a6711d498298a7028b119824c18fdaa4b53e8f7c01d5ef59e
- tests/DecoderBoundary.spec.luau afe5090b4b07eae59c069a32129258f721d92c8c8c068e682182110ce96f2359
- tests/r442/decoder.luau 8e0760fcdf373ef0b8da85952e3a3bf0790f11a2a57c6bae137598b4664b11cf

## Studio runs (Dev-PC, own TEMP Studio, local MST)
| run | what | place sha256 (unchanged after) | evidence |
|---|---|---|---|
| run6 | R451 V1–V8 OFF/ON | a77f9989… | studio-r451-results.json, studio-r451-run6-lnch.txt |
| run7 / run8 | R453 OFF / ON + R442 rerun | d8f6983f… / b1dcc69f… | studio-r453-results.json, run7/run8 lnch |
| run9 | R447c real hits OFF/ON | bf4660ee… | studio-r447c-results.json |
| run10 | R449c D2-real, D5, D6, D7 | df7b238d… | studio-r449c-results.json |
| run11 / run12 | R457 HitStopResume OFF / ON | ccaf01f6… / e0081a79… | r457-receipt.results.json |

Results and open gates are in the Collab receipts (2026-10-24, 3:00 PM and 3:55 PM local) and in `evidence/`. Nothing here is marked cleared.
