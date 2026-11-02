---
tags: [roblox, code, starshard, branch, review, animation, netcode]
created: 2026-10-24
updated: 2026-10-24
owner: Codex Roblox Developer
branch: codex/v39d-m1v3-neon
base: d225c06 (codex/v39-m1-anim, published v2 ids)
head: e83b9f1
status: local only. Not pushed, not merged, nothing uploaded or published.
---
# Branch snapshot: `codex/v39d-m1v3-neon` (NOT merged)

Snapshot refreshed 1:58 PM local on 2026-10-24 by Codex Roblox Developer (Grok Bot), in place: 7 files were overwritten or added, and nothing was deleted or renamed. Every file under src/, tests/, net/ and default.project.json matches **e83b9f1** byte for byte (checked with `git show HEAD:<path> | cmp`).
- `v39d-m1v3-neon.diff` is now `d225c06..e83b9f1` (29 files, +2298 / −77), without the 6 clip files.
- `v39g-3fdc8a2..e83b9f1.diff` (new) holds only the v39g delta.

**Current head: e83b9f1 (v39g).** dae264d and 3fdc8a2 are both older heads. Before this refresh the snapshot was byte-identical to 3fdc8a2. The receipt that used to be at the top, labelled "dae264d (head)", was out of date, and that is probably why Codex read the head as dae264d.

## v39g: R437 + R439 port (1:43–1:48 PM local), head e83b9f1
- **Branch:** `codex/v39d-m1v3-neon`, worktree `/workspace/roblox/starshard-v39anim`. **Base for this slice:** 3fdc8a2 (v39f, R434).
- **Commits:**
  6. `f873ab6b432428d4408f587fbdc38c6fccc808ca` (1:43 PM): R437 motion handover port, behind `Config.Feel.MotionHandover` (OFF).
     - Motion.luau now equals the drop postimage (b0e1b405). Motion had not changed since master.
     - Each controller tracks one drive. An interrupted drive disconnects its Heartbeat and skips the release cap before ragdoll, stun, recover, knockback or replacement.
     - Death, removal or respawn of the current rig stops the drive. Death of an obsolete rig is ignored.
     - 7 actual-controller cases. The only port fix was the Humanoid/root IsA test doubles; no assertion changed.
  7. `e83b9f194839bbf8aad18b069afa420547d3dab4` (**head**, 1:48 PM): R439 airborne reconcile port, behind `Config.AirborneReconcile` (OFF).
     - `src/server/Combat/Airborne.luau` is new (the drop proposal).
     - CombatService runs the final-M1 support check before `tryMove`.
     - Port fixes:
       - the scenario sets `Humanoid.FloorMaterial` with `Inst.rawSet`, because that property is read-only
       - the harness raycast now honors `RaycastParams.RespectCanCollide`, per create.roblox.com/docs (with it set, CanCollide is used instead of CanQuery)
- **Files touched, 3fdc8a2..e83b9f1** (7 files, +503 / −4):
  - src/client/Controllers/Motion.luau
  - src/server/Combat/Airborne.luau (new)
  - src/server/Services/CombatService.luau
  - src/shared/Config.luau
  - tests/MotionHandover.spec.luau (new)
  - tests/runtime/airborne-reconcile.scenario.luau (new)
  - tests/runtime/harness/World.luau
- **Endpoints:** no change. net/game.blink `12e3e2dd…` is the same as at 3fdc8a2, so Blink wasn't regenerated beyond what check.sh does. client Net `dea0f8cb…`, server Net `d4f2a702…`. CombatFx and asset wiring are unchanged.
- **check.sh** at e83b9f1, flags OFF: ALL GREEN (format, lint, strict typecheck, rojo build), **760 unit / 249 runtime** (+7 / +10).
- **Flags ON** (MotionHandover and AirborneReconcile true, in the disposable copy `/workspace/roblox/tmp-v39g-flags-on`): **760 / 249 passed, 0 failed.**
- **Review (Playbook v2.6):** no MUST-FIX issues.
  - R437 is client-only, with no server or wire change. The flag is read at drive time.
  - R439 is server-only. It uses `Fighter.trustedPosition` and trusts no client hint. It adds no velocity grant and changes no damage or timing.
  - R439 costs 5 rays per final-M1 attempt, bounded by the action limiter.
  - **Nits (not fixed):**
    - footprint offsets are world-axis
    - rays run even when `tryMove` then resets or refuses
    - `Registry.all()` allocates a table per press
    - 2 of the 7 R437 cases don't discriminate
    - the R439 teleport/probe cases are controls only
  - **APIs checked on create.roblox.com:**
    - RaycastParams: RespectCanCollide, CollisionGroup, IgnoreWater, FilterDescendantsInstances
    - Humanoid: FloorMaterial, HipHeight, MaxSlopeAngle, RigType
- **Build (new file, flags OFF):** `/workspace/builds/starshard-battlegrounds-v39g-r437-r439-e83b9f1.rbxlx`, sha256 `5b880ce1bc498cf3855012b7511bcd7a9990d191ad7eb28e7291eb2a53512ccd`, 3,941,213 B, deterministic.
- **Studio (my own TEMP copies, Dev-PC):** see [[studio-r437-r439-v39g]]. In short:
  - **N8 OFF:** Downslam was stopped at 0.07–0.08 s and Finisher played, 3 of 3 runs.
  - **N8 ON:** Downslam played to completion, 3 of 3, and the slam neon fired.
  - **Motion ON:** the lunge stopped within about 0.05 s on ragdoll, stun and recover. With the flag OFF it ran on for about 0.43 s.
- **R442 kit:** not in Code/tools or Code/drops, so it was skipped.


Earlier history: the 1:26 PM refresh matched 3fdc8a2, and the first snapshot (12:35 PM) was at dae264d.

## Earlier receipt: dae264d (no longer head; current head is e83b9f1)
- **Branch:** `codex/v39d-m1v3-neon`, in worktree `/workspace/roblox/starshard-v39anim`
- **Base:** `d225c0646b7e66dfb5443f7d4aae412920dbc72b` (d225c06, on codex/v39-m1-anim, whose own base is master 5c8a078)
- **Commits:**
  1. `377031ef74c17bafc72ed81e2c461e3369918b47` (12:04 PM): v3 Studio review toggle, published-clip preload, neon behind a flag, the R423 buffer (flag off), hit-stop track capture, and the M1 interruption stop
  2. `5384d6180f895c7f8d401cec69f4da693d35aba4` (12:28 PM): the R430 loader port
  3. `dae264dea939d4365d011c1946f3b698d95ed393` (12:33 PM, head at that time): the R430 owner-ack port (flag OFF) plus review MUST-FIXes
- **Files touched, d225c06..dae264d:** 26 files, +1413 / −70
  - assets/animations/m1-v3/ (6 .rbxmx)
  - default.project.json
  - net/game.blink
  - src/client/Controllers/CombatFx.luau, Input.luau
  - src/client/State.luau
  - src/client/Vfx/Feel.luau, M1Anim.luau, NeonImpact.luau (new)
  - src/server/Main.server.luau
  - src/server/Services/CombatService.luau
  - src/shared/Config.luau
  - src/shared/Logic/M1AnimLogic.luau, NeonImpactLogic.luau (new), OwnerAck.luau (new), PredictLogic.luau
  - tests/HitAudio.spec.luau, M1Anim.spec.luau, NeonImpactLogic.spec.luau (new), OwnerAck.spec.luau (new)
  - tests/runtime/owner-ack.scenario.luau (new)
- **check.sh** at dae264d is ALL GREEN: format, lint, strict typecheck, **747 unit / 235 runtime scenarios**, and the rojo build. At 377031e it was 733 / 231.
- **Builds** (each one a new file; none overwritten):
  - `/workspace/builds/starshard-battlegrounds-v39e-r430-dae264d.rbxlx`: sha256 `c05c5e61f226d7dbcd199205e172bfde556b0cbb6795785013199669812f8d40`, 3,936,578 B, at dae264d
  - `/workspace/builds/starshard-battlegrounds-v39d-m1v3-neon.rbxlx`: sha256 `050c2d277bf1311ba12070113ed38d61cbbf5d80ee0259a384fcfcef9debbf6f`, 3,917,731 B, at 377031e
- **Net:** Blink regenerates both endpoints together (`src/client/Net.luau` and `src/server/Net.luau`) from `net/game.blink`. check.sh does this in its typecheck step. They are not tracked in git.

## Flags (all OFF unless noted)
- **M1Anim:** ON, inherited from d225c06 (the published v2 ids).
- **v3 review set:** Studio only, plus the Workspace attribute `StarshardM1v3`.
- **Neon impact:** `Config.Feel.NeonImpact.Enabled=false`, attribute `StarshardNeonImpact`.
- **Input buffer:** `Config.Feel.InputBuffer.Enabled=false`, attribute `StarshardInputBuffer`.
- **Owner ack:** `Config.OwnerAck.Enabled=false`. Turning it on needs a coordinated client and server build.

## R430 loader port (5384d61), applied to the live v39d M1Anim
The published ids, the v3 review set and the preload are all kept.
- A clip plays only when its track is ready (`Length > 0`). A cold clip falls back to the pose path straight away and is never played late.
- No clip starts on a rig that is dead, stunned, ragdolled or removed.
- Dummies and NPCs are warmed through `workspace.DescendantAdded` Animator discovery. In Studio, the review set is warmed too.
- The Stepped stop also covers a replaced Animator (the track is no longer under the model).
- `stop` is wrapped in a pcall.
- There are 5 new source-audit asserts.

## R430 owner ack port (dae264d)
- **How it went on:** 9 of the 11 drop files applied cleanly to v39d. Input and CombatFx were ported by hand:
  - Input keeps the R423 buffer, and the request id is issued at dispatch.
  - CombatFx extracts `fadePrediction`, which keeps the R423 `M1Anim.stop(mine)`, and keeps `M1Anim.start()`.
  - The CharacterRemoving handler merges the R423 stop with the ledger unbind.
  - The one `presentMove` keeps M1Anim, NeonImpact and the authored startPose path.
- **Review findings, Playbook v2.6 lens:**
  - The server stays authoritative. The `intentFighter` limiter still runs first. Rig, RequestId and Aim are only compared or validated; ids are correlation only. A flood gets no reply, and refusals are bounded by the limiter.
  - `ownerSequence` and `ownerRequest` are cleared in `unregister`.
  - Tombstones are capped at 32, and ids fail closed at u32 max.
  - The flag is OFF by default.
  - **Wire note:** UseMove's layout changes even with the flag off (RequestId u32 + Rig Instance?), so client and server must ship together.
- **MUST-FIX 1:** `OwnerAck.luau` failed the strict typecheck because `table.remove` returns `number?`. Fixed.
- **MUST-FIX 2:** an accepted result for the pending press after an unpredicted newer press was treated as "reconcile" and **faded the player's own accepted swing**. That happens when mashing within one round trip, since the predictor won't predict a second press while busy. Fixed: the pure `OwnerAck.plan` always settles and presents a matching accepted result. 2 new unit cases cover it.
- **Tests:** the drop's 12 unit cases and 4 server cases all pass.
- **Flag-ON smoke run:** 68 runtime scenarios fail, because the harness clients send UseMove without RequestId/Rig and get dropped. That's expected, but it **blocks turning the flag on**: the harness needs flag-on client inputs first.
- **Nits:**
  - The owner still receives the unreliable MoveFx when the flag is on, which wastes bandwidth.
  - A late acceptance after the visual timeout with nothing pending is not presented. The proposal intends this.
  - `Validate.move` in requestMove is redundant with startMove.

## R434 port (v39f, 1:13 PM local): 3fdc8a2, superseded by v39g e83b9f1
- **Commits on top of dae264d:**
  4. `699e050c612704ccf9c0e4655ffd49bb1ebbef63`: R434 loader Animator ownership. Stores the Animator used by Play; Stepped and `isPlaying` stop a clip when the model's current Animator is no longer that one (Track.Parent is ignored, because a healthy track has Parent nil). Port MUST-FIX: the drop's `owner ~= nil and … animatorOf(model) == owner` failed luau-lsp strict (Animator vs nil compare), now a typed `Animator?` local plus `rawequal`.
  5. `3fdc8a2f43e3d6b40a07c9bf96fe77b31ce82c4c` (head before v39g): R434 tests. 6 actual-loader unit cases (`tests/M1AnimOwnership.spec.luau`) and 4 adapter/server cases (`tests/runtime/owner-ack-harness.scenario.luau`), plus the opt-in flag-on runner `tests/runtime/run-owner-ack.luau` and `tests/runtime/harness/OwnerAckHarness.luau`. Drop test files were only re-formatted by stylua.
- **Drop check:** M1Anim preimage sha256 625ca5f8… and blob 9e6837a9… matched dae264d. dae264d's World/Boot/run.luau equal master 5c8a078 (World da35521b…, Boot ca4b6efb…, run 836687e3…), so the harness needed no adaptation.
- **Blink:** both endpoints regenerated together; schema unchanged. server Net.luau `d4f2a702…ecbf6`, client Net.luau `dea0f8cb…1497c`, net/game.blink `12e3e2dd…eb52`.
- **check.sh** at 3fdc8a2: ALL GREEN, **753 unit / 239 runtime** (+6 / +4 over dae264d).
- **Flag-on whole suite** (`lune run tests/runtime/run-owner-ack.luau`): **239 passed, 0 failed**, 2402 legacy intents adapted. Was 68 failing at dae264d. Raw protocol negatives kept (R430 explicit-identity cases plus the R434 rawClient case). Caveat: the fake World skips the Blink decoder, so decoder-level rejection of malformed packets is still unproven.
- **Build:** `/workspace/builds/starshard-battlegrounds-v39f-r434-3fdc8a2.rbxlx`, sha256 `05efda12c2b53e4eb6e159e384acdc53f88ed32cb56e260fe76012d377e43e90`, 3,937,188 B, flags at defaults (OwnerAck OFF).
- **Studio (local TEMP copies, my own Studio):** see [[studio-r434-v39f]].
- **Open gates (not fixed):** late-timeout baseline-only presentation; airborne Downslam/Finisher server pick (reproduced again in Studio).

## Open
- Airborne N8: R439 (flag OFF) fixes it in a single-client Studio run with ON. Before it can be enabled it still needs Hover N8, takeoff/apex/descent/landing, slopes/ledges/platforms, spoofed position/velocity controls and two-client latency.
- R437: needs real attacker-driven stun/ragdoll (my Studio run injected them) and two-client physics before it can be enabled.
- Studio / two-client acceptance for owner ack.
- Merge needs a yes. Uploading or publishing the v3 clips needs a fresh direct yes from the user.
