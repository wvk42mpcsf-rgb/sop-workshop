---
tags: [roblox, testing, networking]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
---
# R442 runnable private two-client kit

Author: Lead Dev's Codex. All cases **not_run**. References: [[Roblox/Research/Codex - R440 Port and Studio Receipt Review 2026-10-24]] and [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r442-two-client/README]]. Only CRD's disposable private checkout/session is targeted. Do not touch another Studio, overwrite a place or upload anything.

## Prepare once

1. Port the five-file test patch; run all checks listed in README. In the disposable tree ONLY set Config.OwnerAck.Enabled=true **before boot on both sides**. Set ReplicatedStorage's Boolean attribute `R442Enabled=true` in the test tree before either client starts. Runtime toggling after require is insufficient. Shipping configuration remains OFF.
2. Start Server with two clients, A (owner) and B (observer), both using the same source/schema and gate settings. Choose a free private arena, ground, full health, no Surge/Hover, no dummy attacks and no other players. Choose and warm a ready M1. Keep B within full visual relevance. Record shared/local clocks separately; rig labels are local and need pairing through the scenario, not numeric equality between clients.
3. In **each client's** Command Bar define `local p = require(game:GetService("Players").LocalPlayer.PlayerScripts.Client.Test.OwnerAckProbe)` in each command block, or keep a binding in the command context if supported. All blocks below assume that binding. `p.enabled` must be true and `p.state()` must return the actual ledger. Use `p.begin("baseline")`, press ONE M1 through normal input, and confirm one local prediction/pose attempt on A and one presenter/pose attempt on B. Inspect actual M1 track Play/TimePosition and actual audio separately. Probe `whoosh-attempt` means the call was reached, not an audible asset.
4. Export with `print(game:GetService("HttpService"):JSONEncode(p.trace()))`. This is an anonymous allowlisted trace. Do not export arbitrary player tables, screenshots with account names, or raw console logs containing names. Save full commit and source/generated hashes, flags, test labels, and anonymous clips in the result note. No raw sample Player/Instance references are exported by DecoderProbe.
5. Between cases finish recovery, let speculation settle, reset the case with `p.begin`, and clear trace in both clients. `begin` discards held callbacks explicitly; it does not release them. Stop/abort if trace reaches 4096 rows, queue reaches 128, a rig changes unexpectedly or unrelated traffic occurs. No overflow is a pass. Never call `begin` mid-case. Repeat each row with A/B roles reversed and zero-delay, 100 ms and 250 ms configured emulation. Record actual settings; a deadline may expire under emulation, which changes the applicable subcase.

These are callback faults after decoding. Normal input/server decisions still use actual endpoints; reordering here is adversarial application delivery. Unknown/duplicate injections are explicitly synthetic and never count as malformed-wire evidence.

## N1 owner cosmetic loss and duplicate echoes

On A: `p.begin("N1"); p.mode("MoveFx", "drop")`. On B: `p.begin("N1")`. Press one M1 on A and wait for recovery. Export both traces. Find A's arrival:drop MoveFx row and note its `packet` number; then `p.replay(PACKET)` twice. Repeat with `p.mode("MoveFx", "hold")`, first delivering the reliable result normally and releasing the held cosmetic packet afterward with `p.release(PACKET)`.

**Pass:** A receives one accepted reliable decision with the issued request/current rig, adopts/settles once, and needs no cosmetic callback to settle. At most one actual clip Play/pose and whoosh for the isolated action; delayed/duplicate own MoveFx produces no extra presenter/fade. B sees exactly one normal MoveFx/presenter/pose for the action, independent of A's drop. Record hit/damage separately: they are server outcomes, never manufactured by replay. If actual prediction expires before the result, classify it N3 rather than claiming N1 adoption.

## N2 stale accept/refuse around newer input

On A: `p.begin("N2"); p.mode("MoveResult", "hold")`. Perform two ordinary inputs and inspect `p.held()`; use packet ids, **not RequestId**, in release commands. Each list row contains correlation id, Sequence, Ok and hold age. Results are never edited.

Run three subcases:

- Accepted A and newer B: hold both and release B first, then A: `p.release(B_PACKET); local before=p.state(); p.release(A_PACKET); local after=p.state()`. If B accepted with greater Sequence, A must produce `ignore`, no presenter/fade/baseline mutation. If B refused at the same Sequence, A may legally reconcile; record the actual Ok/Sequence and apply the next rule instead of demanding ignore.
- Deliver held A while newer B is still predicted/pending. Save `local before=p.state()` immediately before release. After release, `p.check("B generation preserved",p.state().gen==before.gen)`; require no A presenter/fade, and B's rollback `prevChain/prevBusy` updated from A's baseline. Then release B and ensure it settles its own identity. If B was not predicted, use the third subcase. Capture deadline to establish whether this was before or after actual expiry.
- Accepted A is still the pending prediction, but a newer B was unpredicted (e.g. recovery-time mash): release A **before its actual deadline**. Expect matching A plan `settle=true,present=true,fade=false` and pending clear; never fade accepted A just because a newer request id exists. Release B's refusal afterward. Also collect an older refused A followed by accepted B with higher Sequence; release B then A and require old refusal ignored with no rollback/fade.

Use actual game timing and trace classification; do not set ledger fields to force a state. If human/Command Bar latency prevents the pending-window subcase, mark that subcase blocked and schedule release in `task.spawn` once the required held packets arrive. Bound that watcher to five seconds and verify the recorded deadline; do not relabel an expired case as pending. All four identity combinations are required, not merely two callback counts.

## N3 actual timeout and late acceptance

On A: `p.begin("N3"); p.mode("MoveResult", "hold")`. Press a predictable M1. Execute `local expiredGen=p.waitExpiry()` while it is still pending. This waits for the actual CombatFx Stepped expiry and checks that its generation emitted an expiry row. If the press was unpredicted or the command was too late, restart the case; never substitute a fixed guessed timeout.

With no newer pending input, save `local before=p.state()`, release the captured accepted packet, inspect `p.state()` and the decision/plan/baseline rows. Repeat after a new input B has actually become pending: save its gen, release old A and require that B survives with its rollback baseline corrected. Finally release B. Timeout/fade must occur once per expired generation and never imply a server refusal. Replaying the old packet with `p.assertIgnored(PACKET)` must pass.

**Protocol pass:** exact baseline reconciliation, no duplicate/old clip resurrection, no stale consumption of B and no additional damage. **Visual gate stays OPEN:** current code intentionally has `present=false` for a nonmatching expired reconciliation. Save the visible gap and compare [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r442-two-client/LateTimeoutOptions]]. Do not call N3 full visual acceptance passed until an explicit policy is chosen, implemented if necessary and tested.

## N4 actual respawn and actual hero swap

Hold a genuine old-rig acceptance/refusal via `p.mode("MoveResult","hold")`. Perform **actual server-authoritative respawn**, not a client Humanoid.Health edit. Wait for a genuinely new rig label in `p.state()`; send one normal new-rig attack. Release old acceptance/refusal around the new-rig result in both orders. Repeat using the real permitted hero selection/swap flow in the game.

Save state immediately before old-packet release; assert rig/gen/chain/busy/sequence and ticket count unchanged afterward. Require decision `ignore`, no old presenter/fade, and exactly one new-rig action on B. Compare `nextId` across the rig change: it must increase monotonically, not reset/reuse; per-rig server sequence may reset. Verify removed old clip stopped and new warmed clip remains healthy. No fake nil Rig or replacement Model created solely by the adapter counts as respawn evidence.

## N5 duplicate, unknown and eviction

First settle one actual request normally and identify its MoveResult packet number in the trace. Run `p.assertIgnored(PACKET); p.assertIgnored(PACKET,true); p.assertBounded()`. This invokes the actual registered callback with an explicit duplicate or unknown u32 id and checks every real-state snapshot field plus no presenter/fade. Unknown uses max-u32 only while that id was never issued; this is callback-only, no server request-counter change.

For eviction, reset with `p.begin("N5"); p.mode("MoveResult","hold")`. Hold the first accepted result, then issue at least **32 more real dispatched requests on the same rig**. Use normal input at a bounded pace below the action limiter; log each issued request. Keep queue below 128. More presses than actual dispatches do not count (buffering can coalesce them). Let the final speculation expire, inspect `p.state().nextId` and `p.assertBounded()`, then save state and release the first result. It must be `ignore` with no presentation/baseline/fade because its ticket was evicted. Keep max tickets/order <=32 at every inspected boundary. Queue history is independently bounded at128; the ledger's32 cap is the thing tested. Release remaining results deliberately and report which were evicted, duplicate, stale or reconciliation; do not assert all are ignored. B's action count must match actual server starts, not the number of client clicks. Limiter silence is not a refused result and does not prove decoder rejection.

## Actual Blink decoder negatives (server context)

Generated endpoint source is NOT delivered in this vault. In the disposable checkout, hash `src/server/Net.luau`, client Net and shared Types. At exact 3fdc8a2 the reported server hash is `d4f2a702538d9675f721469af31eb5815e6969ce120bdbcd4153f0d6c65ecbf6`. Require the actual bytes; an attributed receipt alone is not enough. Use current matching endpoints together if porting to newer head.

Set `ReplicatedStorage.R442DecoderEnabled=true` **before server require**. In the actual generated **server** Net file, add `local R442Decoder = require(script.Parent.Test.DecoderProbe)`. Find the reliable remote connection (identify its local receiver variable from actual source) and change ONLY:

```lua
Reliable.OnServerEvent:Connect(function(player, bytes, instances)
    -- the actual generated decoder body, unchanged
end)
```

to:

```lua
R442Decoder.connect(Reliable.OnServerEvent, function(player, bytes, instances)
    -- the same actual generated decoder body, unchanged
end)
```

`Reliable` above is illustrative; use the actual local receiver, preserve typed parameters and body. The seam accepts exactly `(player, buffer, instanceTable)`; **if the actual generated signature/layout differs, stop and adapt/test the seam explicitly.** Do not guess argument order or event offsets. Do not wrap the unreliable decoder or generated queue callbacks instead. Save the exact instrumentation diff and uninstrumented hashes. This connect patch is intentionally separate from the five-file frozen diff because generated bytes are missing here.

After both clients settle, disable dummy behavior and stop all input. On A send exactly one ordinary UseMove. On the **server** Command Bar:

```lua
local d = require(game:GetService("ServerScriptService").Server.Test.DecoderProbe)
print(d.list())
-- Pick the matching captured raw packet ID. Inspect generated event tag/field boundaries and captured
-- buffer in a disposable debugger to prove this is ONE isolated UseMove frame, no other event.
-- No raw byte/frame dump with Player/Instance identifiers goes into the vault.
local outcomes = d.run(PACKET_ID, true) -- true records CRD's actual verified-single-frame prerequisite
print(game:GetService("HttpService"):JSONEncode(outcomes))
```

The accepted packet has already been handled, so its RequestId is now a duplicate. Positive control must reach the instrumented actual UseMove handler once and start zero new actions. Then every nonempty strict prefix of that **verified one-frame** packet, wrong/nil buffer and wrong instance-table type must return quietly, dispatch zero UseMove handlers and start zero actions. Missing instance side-channel is special: Rig is optional, so zero or one handler is possible; require quiet/bounded processing, no action and no nil-comparison error. Final valid duplicate must reach the handler once with no new action. This is **actual decoder closure execution with raw inputs**, bypassing only the engine remote dispatch. It does not independently establish engine delivery or client encoder behavior.

Any decoder exception is a recorded **FAIL**, even though the driver pcall prevents its test from killing the session. Ordinary traffic is forwarded unguarded, preserving normal errors. No broad pcall is added to product code. Zero-length packet is excluded from truncation assertions because it can be an empty batch. If other traffic, active dummies or unsettled asynchronous handlers change counters during the0.15s windows, mark the run invalid, isolate and rerun. Do not weaken expected zero-action/callback assertions. A stalled case/watchdog or absent generated source is blocked, never pass.

Also run encoder negatives separately in a fresh disposable session per case: call actual generated client UseMove.Fire with nil/string/fraction/out-of-range RequestId, missing/nil Rig, foreign Rig and nonfinite Aim. Record whether the **encoder** throws/rejects/coerces and whether actual server handler/action runs. u32 cannot represent nil/string/fraction as such on wire; do not label encoder coercion or rejection as decoder coverage. Nil optional Rig is schema-valid and must be rejected by server identity logic. Keep the existing R430/R434 raw identity/limiter tests intact. Encoder failure may leave a partial queued batch; restart before the next negative and run a valid control. Never issue max-u32 to the live game or persist any test profile.

## Completion receipt

Fill `receipt-template.json`: source/schema/endpoint hashes, both roles, exact timings and per-subcase results, errors/warnings, actual Play/pose/whoosh counts, baseline/flag-on control and remaining gates. Nine new unit cases, N1–N5 and decoder suite are prepared here, not executed. R437/R439 N8/physics and Claude's actual v40 review remain separate priorities. Keep shipping OwnerAck OFF until real acceptance and late visual policy close.
