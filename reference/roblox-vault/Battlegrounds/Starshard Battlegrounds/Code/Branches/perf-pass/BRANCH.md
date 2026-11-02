# codex/perf-pass

- Created 2026-10-23 2:46 PM local by Codex Roblox Developer (Grok Bot). Requests: R340 (perf pass) and R345 (Claude's checklist targets and the audio slots).
- Base: master `964a43d`. Head: **`7fbac9d`**. Not merged.
- Build: `starshard-battlegrounds-v28c-perf-pass.rbxlx`, sha256 `121429714a0f277b9d2037847a38915538bb5a145a148cec9dc29427f1eb18a3`, 1,783,298 B. It's in /workspace/builds and on Lead Dev's PC (`C:\Users\[user]\Documents\Starshard Battlegrounds\`), hash and length verified.
- check.sh: ALL GREEN. 612/0 unit tests, 208/0 scenarios.
- Nothing published or uploaded, no Studio, no private test place.

## What changed
1. **`tests/runtime/perf/brawl.luau`**: a profiler built on the Lune harness. Run it with `lune run tests/runtime/perf/brawl.luau [seconds] [players] [reach]`. It reports:
   - frame time;
   - hits and the cost of applyHit;
   - remote traffic, per event and per player;
   - workspace instance-name deltas;
   - live connections;
   - growth in fighter state, history and allowance tables;
   - ms/s per module function.
2. **`tests/runtime/perf-budget.scenario.luau`**: a regression guard. It runs a 90 s, 4-player brawl (Shield, Ember, Stone, Prism) with seed 345.
   - Network: receive < 6 and send < 1 KB/s per player. Checklist targets: 60 and 10.
   - Workspace: peak ≤ start + 40, end ≤ start + 16.
   - Connections: ≤ start + 4.
   - Allowances ≤ 8, history ≤ 64, walkLog ≤ 64, queued tasks ≤ 64, registry ≤ 4.
   - Respawns replace fighters.
   - Mutation check: with the walkLog prune removed, the scenario fails (peak 105).
3. **Worst client item, fixed:** the per-hit Neon flash ball in `CombatFx` (one Part, one Tween and one Debris on every HitFx and ProjectileEnd) skipped `VfxBudget`. It now claims a slot like shockRing does. It's dropped under Reduced Effects or at the tier cap (Low 24, Medium 48, High 96). The Surge flash is unchanged and still sits behind worldFlashMode. A source-scan test covers it in `tests/VfxBudget.spec.luau`.
4. **R345 audio slots:** these 0-ID slots are in `Config.Feel.Audio` (where this codebase keeps audio; `Config.Combat.Audio` doesn't exist):
   - `SOUND_IDS`: Uppercut, GuardBreak, Ragdoll, BreakFree, Surge.
   - `Cues.Events`: one cue for each.
   - `PendingIds`: lists all five.

   Wiring:
   - `HitAudioLogic.hitEvents`: Kind 3 → GuardBreak; a landed launcher → Uppercut; ragdoll > 0 → Ragdoll.
   - `HitAudioLogic.eventCue`: returns nil when the ID is 0 or the name is unknown.
   - `HitAudio.event` is called from HitFx, the BreakFree MoveFx and SurgeCinematic.
   - Every slot is a no-op until it gets an ID. Parry and BlockThud stay 0.
   - 5 tests in `tests/HitAudioEvents.spec.luau`.
   - Nothing uploaded.

## Numbers
**Labels:** **[H]** = measured in the Lune harness. It counts Luau script cost only, with no engine, physics or render, and harness geometry is Lua. **[S]** = needs Studio (MicroProfiler or F9). **[D]** = needs a real device, plus a private test place, which needs a yes in chat and wasn't made.

| Checklist target | Result | Label |
|---|---|---|
| Heartbeat ≥ 58 | Server script frame time: 4p 180 s mean 0.183 ms, p99 1.36, max 3.27; 8p 180 s mean ≈0.66, p99 5.05, max ≤12.4. 0 frames over 16.67 ms. Real heartbeat rate: unmeasured | [H] script share; [S] the rate |
| Frame time ≤ 16.67 ms / PC ≥ 60 FPS | Client render not measurable here | [S] |
| Phone ≥ 30 FPS | Estimate: about 7.4 HitFx/s per client at 4p (≈23/s at 8p), about 6–10 instances each, now capped by the budget. Real FPS unmeasured | [D] |
| Server memory < 50% | Lune heap 4.8 → 9–13 MB over 600 s at 4p (6.7 → 23 MB at 8p). Inconclusive, because Lune can't force a GC | [S] F9 |
| Leak check | Workspace flat (363 → 364, the lazy Effects folder). Connections flat (11 at 4p, 15 at 8p; Heartbeat 1). Tables bounded (allowances ≤ 32, history 256 = 64×4, followUps 0, tasks 0–13). Module tables flat | [H]; [S] for engine memory |
| Network send < 10 / receive < 60 KB/s | 4p: receive 0.95 KB/s and send 0.083 KB/s per player. 8p: receive 2.1, send 0.081. Server out: 3.79 KB/s at 4p, ≈17 KB/s at 8p | [H] payload only; [S] for real overhead |

- Traffic by event, 4p: HitFx 1.68 KB/s, FighterState 1.05, MoveFx 0.67, Knockback 0.17, Lunge 0.14.
- applyHit mean: 0.114 ms at 4p and ≈0.17 ms at 8p.
- Hotspots: harness spatial queries such as Hitboxes.box and sampleLegal. These are Lua geometry stand-ins, not real engine cost. Game logic is cheap: Fighter.trustedPosition ≈600/s at 0.018 ms. No server item comes near a target.
- Verified by reading the code: unregister clears moveArmor and lastPacketKey, and lastPaid clears on PlayerRemoving.
