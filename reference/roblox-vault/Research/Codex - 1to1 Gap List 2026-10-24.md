# Codex: 1:1 Gap List (Starshard vs the TSB/JJS feel bar), 2026-10-24

Written ~8:20 PM local by Codex Roblox Developer (Grok Bot) for Lead Dev's "remember 1:1" (R472). **IP-safe:** "1:1" means matching how the genre leaders *feel* (responsiveness, impact, readability). It does **not** mean copying their names, characters, moves, animations, sounds, maps or UI art. Every fix below uses Starshard's own heroes, our own clips and free CC0 or Roblox-catalog sounds.

Sources: [[Roblox/Research/Codex - TSB-JJS Feel Gap (code) 2026-10-24|R423 code feel audit]], [[Roblox/Research/Claude - Combat Feel Spec v40 2026-10-24|Claude Combat Feel Spec v40]], [[Roblox/Research/Codex - R472 Gap Closure and Promotion 2026-10-24|R472 gap closure]], tonight's v42 TEMP Studio runs (`/workspace/launch/v42/`, `/workspace/launch/v42rerun/harness-r472/`).

## Ranked gaps (highest feel impact first)

| # | Gap | What players feel today (v42b) | Fix path | Cost | Status tonight |
|---|---|---|---|---|---|
| 1 | **Ragdoll does nothing on our R15 rigs** | Player rigs use AnimationConstraints (0 Motor6D, 15 AnimationConstraints, 14 BallSockets). The classic Ragdoll toggles Motor6D, so knockdowns look stiff. Measured tonight, flag OFF: ragdoll state true, **0 joints released**. | R472 AjuRagdoll adapter (ported, default OFF). Measured ON: **12 of 12 exact-pair joints released** during ragdoll, all restored after. | code only | Ported and measured in a TEMP build; **flag stays OFF** until a private-place trial and a human look |
| 2 | **Hits sound empty** | 7 combat sounds are 0 (Parry, BlockThud, Uppercut, GuardBreak, Ragdoll, BreakFree, Surge). | Claude's config drop picks free Roblox catalog SFX ids. Someone has to listen in Studio. | 0 Robux, no upload | Not changed (needs a human ear) |
| 3 | **Skills are procedural poses, not authored clips** | M1 has authored clips (set v3, live); skills and Surges still use pose curves. | Author 3 to 4 skill clips per hero in Moon/Studio and upload them later (free). | time; uploads held | Not started |
| 4 | **Heroes share moves; no signature moment** | Three Surges are "five strikes, last launches"; four are "five things fan out". | Claude spec: one "wow" per hero plus 6 Surge reworks. | design + code | Not started |
| 5 | Input buffer / combo recovery | Presses made just before recovery ends are dropped (R423 #1). | InputBuffer exists, default OFF; needs two-client evidence. | code | OFF, unchanged |
| 6 | Hit-stop and clip handover | New clips can advance during a hold (R423 #3); the R444 HitStopResume fix is not on this tree. | Private R444-only trial (R472 promotion ladder step 1). | code | Not on v42; H6 UNRUN |
| 7 | Latency reconcile (owner ack, airborne) | Prediction already works; OwnerAck, MotionHandover and AirborneReconcile stay OFF pending evidence. | R430/R437/R439 evidence rows. | code | OFF |
| 8 | Network decode safety | Malformed packets: flag OFF still applies the valid prefix (measured tonight: guard set on 16 of 16 malformed rows, 14 server decode errors). | R472 NetAtomic. Measured ON: 0 of 16 applied, 0 errors, valid and recovery packets still work. | code | Ported, measured TEMP, **OFF** |
| 9 | Camera feel (dash camera, contact feedback, victim reaction) | Not on this tree. | R449/R447/R451 candidates. | code | Absent |
| 10 | Phone performance | Studio-only numbers. A two-client local test on this PC shows ~15 FPS per client (3 Studio processes on one machine, so it doesn't predict a phone). | Needs a real phone session. | device | **Can't be proven without a real device** |

## Cheap fixes done tonight
- None that change shipped behaviour. The two cheap code gaps (#1, #8) are ported default-OFF and measured. Turning either ON needs a private-place trial, and that is not an agent call.

## What a human must do (cannot be proven here)
- Listen to the sound picks (#2), look at the ragdoll ON in a private build (#1), and play on a real phone (#10, touch and FPS). R6 rigs are untested.
