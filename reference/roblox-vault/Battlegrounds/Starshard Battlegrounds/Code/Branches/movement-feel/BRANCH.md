---
tags: [roblox, code, starshard, branch, review, movement, combat-feel]
created: 2026-10-23
updated: 2026-10-23
owner: Roblox Dev
---
# Branch snapshot: `roblox-dev/movement-feel` (review copy, NOT merged)

Made at 1:20 PM local time (MST, UTC-7) on 2026-10-23.

> **Update, 3:07 PM local: the head is now `58f3de3`** (two more commits on a1f5c59).
> - **94676af:** the 0.10 s cancel window is marked as our own estimate (Claude R326).
> - **58f3de3:** Claude's R343 benchmark defaults.
>
> `./check.sh` on 58f3de3 is **ALL GREEN**, at **506 unit / 209 runtime**. The flag is still OFF.
>
> New values with the flag on (pure values; the sheet's R343 addition gives the sources):
> - hit-stop cap 0.15 s (`HitStopCap`, replacing Feel.HitStopMax 0.14)
> - combo decay ×0.9 per hit, with a floor of 0.6 light and 0.7 heavy
> - perfect block freezes the attacker only (0.09 s); a normal block freezes both (0.05 s)
> - server buffer 0.15 s (the client stays at 0.12)
> - trauma shake: add 0.2/0.5/0.9, max 3°, trauma², decay 4/s, 22/18/14 Hz
> - finisher knockback 65 (est.)
> - ragdoll influence 5 studs, not wired
> - blocked-M1 endlag ×2, not wired
>
> **The 10 hooks below are now wired** on [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/movement-hooks/BRANCH|roblox-dev/movement-hooks 4248174]] (on master 964a43d, flag off, 653/210 green). This branch itself still touches no CRD file.

- **Branch:** `roblox-dev/movement-feel` at **`a1f5c59`** (a1f5c59e94e439c1afda22764262f6e49f01a117). It is 3 commits on master **`f579744`** (32a6a3b build, 38f6489 fix pass 1, a1f5c59 fix pass 2), in its own worktree `/workspace/roblox/starshard-movefeel`. It's local only: not pushed and not merged. **It's waiting for CRD's review and hooks, and a go from Lead Dev or Owner.**
- **`./check.sh` on `a1f5c59`: ALL GREEN.**
  - It covers format, lint, strict typecheck and the rojo build.
  - **500 unit cases** (base 467, +33).
  - **209 runtime scenarios** (base 206, +3).
- **The feature flag is OFF:** `MovementConfig.Enabled = false`.
  - Nothing in `src/` requires the new modules yet, so the game plays exactly like master.
  - The runtime scenario `movefeel.scenario.luau` checks this. Front and back dashes still share a cooldown, there's no run speed, and no new cooldown keys appear.
- **New files only.** `git diff --name-only f579744 a1f5c59` lists 9 new files. No CRD-owned file was touched, and neither were CombatService, FighterState or Input.
- No scripts, animations, sounds or art were copied from TSB or JJS, and no asset ids were added. Nothing was published, uploaded or spent. It has not been tried in Studio or on a real phone.
- Prompt: [[Prompts/Roblox/Starshard Battlegrounds Movement Feel Prompt 2026-10-23]] (the "Roblox Dev additions" section). Timings: [[Roblox/Research/Roblox Dev - TSB JJS Movement Timing Sheet 2026-10-23]].

## Files
| File | What it is |
|---|---|
| `src/shared/Data/MovementConfig.luau` | Holds every number, plus `Enabled = false`. It's deep-frozen, so nothing can retune it at runtime. Sections: Run, Dash (Side/Front/Back), Cancel, Buffer, M1, Server, AttackFeel |
| `src/shared/Logic/MoveFeelLogic.luau` | Pure rules shared by client and server: the run state machine (double-tap or Auto Run hold), `autoRunDefault`, `runSpeed`, `isForward`, `dashSpec` / `dashProgress` / `dashSpeed` / `dashPeakSpeed` (front-loaded curve), `canCancel` and the input buffer (`newBuffer` / `push` / `take`) |
| `src/shared/Logic/MoveFeelServer.luau` | The server gate: `requestDash`, `requestRun`, `refreshRun`, `walkSpeed`, `checkStep`, `lagWindow`, `startTime` |
| `src/shared/Logic/AttackFeelLogic.luau` | Part 2, presentation only: `weight`, `pose` (4 poses built in code), `phases`, `hitStop`, `flinch` (front/back/air), `presentation` (flash, dim or none, plus camera punch and shake) and `budget` (per-hit particles and parts) |
| `tests/MoveFeel.spec.luau` | 19 cases: run, dash, cancel, buffer and gate rules, plus both fix passes |
| `tests/MoveFeelPing.spec.luau` | 6 cases at simulated 0, 100, 150 and 200 ms ping, with jitter (see below) |
| `tests/AttackFeel.spec.luau` | 8 cases for Part 2 |
| `tests/lib/moveFeelCfg.luau` | Test helper: a copy of the config with the flag on |
| `tests/runtime/movefeel.scenario.luau` | 3 runtime cases: flag-off parity on the real server, and the modules load from the Rojo DataModel |

## Values (flag on)
These are targets from the timing sheet, not copies.
- **Run:** walk ×1.35 (an estimate).
  - It starts after holding forward 0.25 s with Auto Run on, or with a double-tap inside 0.3 s.
  - Touch and gamepad default to Auto Run on.
  - It never applies while attacking, blocking, stunned, slowed, ragdolled or dashing.
- **Side dash:** 13 studs over 0.30 s, cooldown 2.0. At 0 HP it shrinks to 60% (7.8 studs).
- **Forward dash:** 20 studs over 0.32 s, cooldown 5.0, on its own timer. It keeps the Dash Strike.
- **Back dash:** 16 studs over 0.30 s, cooldown 3.5 (an estimate), on its own timer.
- **Dash curve:** `1 - (1-u)^2.4` covers about 65% of the distance in the first 35% of the time. That's the front-loaded shape measured on TSB.
- **Dash cancel:** side or back only, in the first 0.10 s of an M1 or skill startup, and only before the hit is live.
  - Not while stunned. Supers and grabs can opt out.
  - It costs the dash cooldown, and the move's cooldown is not refunded.
- **Input buffer:** 0.12 s, one slot, newest press wins. Kinds: m1, dash, block.
- **M1 combos:** chain reset 1.5 s (today 1.4); set downtime 1.2 s (today 0.9, an estimate).
- **Server:**
  - Lag window: min(ping/2 + 0.05, 0.15).
  - Cooldown jitter grace: 0.05 s.
  - Cancel jitter grace: 0.03 s.
  - Spam floor: 0.35 s between dashes, which is longer than any dash.
  - Run toggles: at most 8 per second.
  - Tolerance 1.35 and Slack 6, the same as Config.Movement.
  - Teleport limit: 60 studs.
- **Part 2:**
  - Hit-stop: 3, 5 or 9 frames (0.05, 0.09 or 0.15 s). It's capped by `Config.Feel.HitStopMax` (0.14) until CRD raises it.
  - A 2-frame flash plays only with Flashing Lights on and Reduced Effects off. Otherwise finishers get a soft dim (0.12 s at 25%).
  - Reduced Motion turns off the flash, the dim and the camera. Camera Motion scales punch and shake, and 0 turns them off.
  - Per-hit budgets on High desktop:
    - Light: 12 particles, 2 parts.
    - Heavy: 45 particles, 10 parts.
    - Finisher: 60 particles, 20 parts.
  - Scaling: Low ×0.4, phone ×0.5, Reduced Effects ×0.1, and never fewer than 1 part. CRD's VfxBudget caps still apply on top.

## Five approaches (brainstorm), with the one chosen
1. **A: retune the existing code in place.** Edit Config.Dash, Dash.luau, FighterState and CombatService directly. *Rejected:* it changes master's live behaviour with no flag, and it collides with CRD's Config.Feel and with graphics-r1.
2. **B: new MovementConfig, pure logic modules and a server gate, with the hooks documented. CHOSEN.** The flag is off, the modules can be tested in Lune with no Roblox, and CRD wires a small number of calls.
3. **C: client-only feel.** Set the run speed and dash curve locally. *Rejected:* the server can't trust it, and MoveGuard would strike real players for running.
4. **D: physics-mover dash** (a LinearVelocity the client owns). *Rejected:* it's easy to exploit with a max-force mover (see the R110 and R111 grant history). The curve here is kinematic, and the grant covers it.
5. **E: fully server-authoritative, with no prediction.** *Rejected:* at 150–200 ms ping, a dash or run would start 75–100 ms late. That's the "feels heavy" complaint all over again.

## Review (4+ angles, 2 fix passes)
- **Feel vs refs:**
  - Side dash is 0.30 s, shorter than TSB's measured 0.47 s, to keep our snappier pacing (noted in the sheet). The curve shape matches V1.
  - Forward dash can't cancel, matching JJS where side and back dashes are usable in startup.
  - The run multiplier is an estimate, since neither game publishes one.
- **Exploits and server trust:**
  - Cooldowns run on the server clock. The client's claimed time is clamped to 0.15 s and is used only for the grant window, never for cooldowns or the cancel window.
  - The cancel window is measured between two server receipt times, so steady ping cancels out and forging it gains nothing.
  - Forged directions (NaN, 2.5, strings), NaN health, a fake huge ping and non-boolean run requests are all refused or clamped.
  - **Fix pass 1:** the spam floor was raised from 0.25 to 0.35 s, so two dashes can't overlap. Before that a side dash at 0.30 s could be followed by another at 0.25 s.
  - **Fix pass 2:** `refreshRun` ends the server's run as soon as the server sees a stun or the player turning away. Before, a client that never sent "stop" kept its run speed through a stun.
- **Phones and ping:**
  - **Tested at 0/100/150/200 ms with ±15–20 ms jitter.** An honest player who presses the moment their own cooldown ends is never refused. A cancel pressed at 0.08 s is accepted at every ping, and one at 0.14 s never is.
  - Predicted running at 200 ms never trips the speed check.
  - **Fix pass 1:** touch and gamepad start with Auto Run on, because a double-tap on a thumbstick is unreliable.
  - The 0.12 s buffer forgives late taps.
- **Kid-safe and fairness:**
  - The 4 poses are built in code, with no gore and no occult.
  - Flashes are opt-in (Flashing Lights defaults off), and Reduced Motion turns off all screen effects.
  - The breaker, block and guard-break are untouched, and the breaker stays free.
  - Per-hero run scale is clamped to 0.5–1.5. Nothing is monetized.
  - Set downtime goes up (0.9 to 1.2) to stop infinite M1 loops.
- **CRD file safety:** I diffed against f579744. It's 9 new files, all insertions, and none are on the owned list. The CRD-owned values (`Feel.HitStopMax`, VfxBudget) are only read, never changed.

## Hooks CRD (or Lead Dev) must wire. Each one is gated on `MoveFeelLogic.active()`
1. **`CombatService` Net.Dash.On (≈ line 1099) and `dash` (≈ 768):**
   - When the flag is on, build a `DashRequest` from the server's view of the fighter:
     - `busy` = ragdolled, grabbed, in a super or already dashing;
     - `stunned`;
     - `moveStart` = the server start of the current M1 or skill;
     - `hitLive` = the hitbox has started or a hit landed.
   - Then call `MoveFeelServer.requestDash(gate, req, now, ping)`.
   - If `ok`, call `MoveGuard.grant(...)` with `grant.distance`, `grant.from` and `grant.untilTime`, and `grant.flatSpeed` as flatSpeed. Send Net.Lunge along the `MoveFeelLogic.dashSpeed` curve.
   - If `cancelled`, stop the current move with no refund.
   - Keep one `Gate` per fighter.
2. **`CombatService` walkSpeed (≈ 881) and step (≈ 989):**
   - Every step, call `MoveFeelServer.refreshRun(gate, forward, blocked)`.
   - Set `Humanoid.WalkSpeed = MoveFeelServer.walkSpeed(gate, walk, heroId)`.
   - **Record that same speed in MoveGuard's speed log (`speedAt`)** so running is never struck.
3. **`net/game.blink`:** add a `Run { Want: boolean }` client event, rate-limited by the gate. The server calls `requestRun` with ITS OWN forward and blocked values.
4. **`FighterState.tryDash` (≈ 261):** when the flag is on, use `MoveFeelLogic.dashSpec(...).cooldownKey`, which gives 3 timers instead of DashSide/DashFrontBack.
5. **M1 timings (`Config.M1.ChainResetTime`, set downtime):** read `MovementConfig.M1` when the flag is on.
6. **Client `Controllers/Input.luau` (≈ 227):**
   - Run the client half of `MoveFeelLogic.stepRun` (double-tap W, or Auto Run with `autoRunDefault(inputType, saved)`) and fire Run.
   - Push presses into `MoveFeelLogic.newBuffer()` and `take()` them each frame.
   - Allow a side or back dash during startup with `canCancel` (the server re-checks).
7. **Client `Controllers/Motion.luau` `predictDash` (≈ 107):** move along `MoveFeelLogic.dashProgress` with the same `dashSpec`.
8. **Settings UI (CRD, `src/client/UI/`):** add an "Auto Run" toggle (default from `autoRunDefault`) as a LocalPlayer attribute.
9. **Part 2, CRD's `CombatFx` / `Vfx/Feel` / `ConfirmBeat` / camera:**
   - Pick the pose with `AttackFeelLogic.pose` and `phases`.
   - Pick the victim's reel with `flinch`.
   - Set the client hit-stop with `hitStop(weight, Config.Feel.HitStopMax)`.
   - Set the screen with `presentation(weight, prefs, flashingLights)`, using MotionPolicy prefs.
   - Set the burst size with `budget(weight, tier, reducedEffects, isPhone)`, under the VfxBudget caps.
   - If CRD wants the 0.15 s finisher, raise `Feel.HitStopMax` to 0.15 (a CRD-owned file).
10. **Turning it on** is a separate one-line change, `Enabled = true`, after Studio checks, with a go from Lead Dev or Owner.

## Studio checks still open (for Lead Dev or CRD, after hooks are wired, on a TEMP copy)
1. Run, side dash and forward dash side by side with TSB and JJS clips. Does 0.30 s and 13 studs read as snappy and not floaty? Does ×1.35 read as a run?
2. Is MoveGuard strike count 0 over 5 minutes of honest run, dash and cancel play at 0 and 200 ms (Studio's Incoming Replication Lag)?
3. Phone emulator (640×360, 812×375): can you trigger Auto Run on the thumbstick, does the buffer forgive late taps, and does the dash button feel immediate?
4. A dash cancel in the first 0.1 s of M1 hit 1 works, and the hit doesn't land after the cancel.
5. Part 2:
   - Do the 4 poses read clearly at 60 fps?
   - Finisher with Flashing Lights on vs off: you should get the flash vs the soft dim.
   - Reduced Motion: no flash, no dim, no camera movement.
   - Camera Motion 0.
6. Is the phone frame time with finisher bursts on Low and Medium inside VfxBudget?
7. Is the set downtime of 1.2 s fair in 1v1 (no infinite loop, no "nothing happens" gap)?

## Risks
- **Unmeasured or estimate values:** run ×1.35, back cooldown 3.5, set downtime 1.2 and buffer 0.12. TSB dash numbers are medium or low confidence (from 30 fps video).
- **The 2 most fragile hooks:**
  - MoveGuard must know the run speed (hook 2), or honest runners get struck.
  - The dash grant has to use `grant.from`/`untilTime`, or 200 ms players get snapped back.
- **The run toggle needs a new Blink event,** and Blink codegen is shared.
- **Hit-stop:** 0.15 s finishers need a CRD change to `HitStopMax`. Until then they're clamped to 0.14.
- **Above 300 ms ping,** the 0.15 s lag cap means the grant window may start after the client really pressed. MoveGuard Slack covers about 6 studs.
- **Per-sample Slack 6** is lenient. It's master's existing behaviour, not new here, and MaxStrikes 3 is the real limit.
- **Overlap with graphics-r1 and ui-roster-combined** when they merge: none in files, but hooks 6, 7 and 9 touch files those branches change. Wire them after the merge.
