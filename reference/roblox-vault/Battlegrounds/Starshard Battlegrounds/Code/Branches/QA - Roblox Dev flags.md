# QA cards: Roblox Dev flags (all ship OFF)

Written 2026-10-24, 11:27 PM local (MST, UTC-7) by Roblox Dev, slice 8 of the overnight finish order. For Claude and CRD: a fast Studio check for each flag. Box-side tooling and results are at the end.

**Rules:** nothing here merges or publishes anything. Do flag flips in a **throwaway Studio session** (don't save over any .rbxlx) or in a local Rojo checkout of `scratch/rd-on-v44`. Merging to master still needs Lead Dev's or Owner's direct yes.

## How to turn a flag ON
- Every flag is the first `Enabled = false,` in its module's `Settings` table. Change it to `true` **before** pressing Play, either in the Rojo source on disk or in Studio's script editor.
- Most modules are shared (client and server each require their own copy), so flipping one from the command bar mid-game reaches only the server copy. Don't do that. Edit, then Play.
- Box shortcut: `/workspace/roblox/tools/rd-flag-sweep.sh [ref]` forces each flag ON in a temp worktree and runs every test (see the end).

| Flag | Module | Side | Numbers |
|---|---|---|---|
| DashCurve | `src/shared/Logic/DashCurve.luau` | client prediction | Exponent 2.2, Floor 0.3 |
| BlockedEndlag | `src/shared/Logic/BlockedEndlag.luau` | server | Multiplier 2, MaxExtra 0.35 s |
| RagdollSteer | `src/shared/Logic/RagdollSteer.luau` | client | Speed 5 studs/s, MaxDistance 5 studs |
| BlockHold | `src/shared/Logic/BlockHold.luau` | server | AfterGuardBreak false |
| M1Cancel | `src/shared/Logic/M1Cancel.luau` | server and client | Delay 0.06 s (OUR ESTIMATE), Finisher false |
| M1Arc | `src/shared/Logic/M1Arc.luau` (filter: `src/server/Combat/ArcFilter.luau`) | server | HalfAngle 75° and Contact 2 studs (OUR ESTIMATES) |
| DashPips | `src/shared/Logic/DashPips.luau` | client HUD | 6×28 px pills, 4 px gap |

## Cards
Each card: ON → do → PASS if → FAIL if. Try PC and a phone emulator where it says so. Also run one pass on **Low graphics** and one with **Reduced Motion** on.

### 1. DashCurve (`roblox-dev/dash-curve`)
- **Do:** side-dash left and right, then back-dash, on open ground and into a wall. PC and phone.
- **PASS:** a burst out that eases into the stop. Same distance as OFF (about 12 studs at full HP). No stutter or snap-back at the end. A dash into a wall stops at the wall, not inside it.
- **FAIL:** a rubber-band at the end (prediction refused), a visibly shorter or longer dash than OFF, or a jitter at the peak.
- Forward dash and M1 steps are not curved (by design).

### 2. BlockedEndlag (`roblox-dev/blocked-endlag`)
- **Do:** set a dummy to Blocking. M1 it once, then try to M1 or dash again right away. Then M1 an unblocking dummy and do the same.
- **PASS:** after a blocked M1 the next action comes about 0.35 s later than OFF (a punishable window). Against an unblocked target nothing changes. Parried and skill hits are unchanged.
- **FAIL:** the attacker is stuck noticeably longer than 0.35 s extra, or the extra applies on clean hits.
- **Note for CRD:** 3 existing scenarios (combat "guard break: an M1 into an empty guard…", guard "S13 gap 3: guard break clears Guarding…", guard "S13 gap 3: a Blocking-mode dummy stays guarded…") press the next M1 0.36 s after a blocked one. With the flag ON that press is (correctly) refused. Apply `/workspace/roblox/handoff-patches/2026-10-24-roblox-dev-flag-flip-test-retimes.patch` when flipping. It is test-only and passes with the flag OFF and ON.

### 3. RagdollSteer (`roblox-dev/ragdoll-steer`, now 2a6411a)
- **Do:** get ragdolled (a ragdoll finisher from a second client or the dummy test tool), and hold A or D during the flight. Then do it with no keys held. Also: side-dash, then get ragdolled mid-dash.
- **PASS:** the body leans up to about 5 studs toward the held key, never more. With no keys, the same flight as OFF. No snap-back after a dash-then-ragdoll (R258/R437 still hold).
- **FAIL:** no lean at all. That means `Humanoid.MoveDirection` doesn't update in the Physics state, and the hook should read the ControlModule move vector instead (one line in `begin`). Also a fail: a lean over 5 studs, or a rewind after the ragdoll.
- **Sweep finding (fixed 2a6411a):** with the flag ON, `begin()` threw inside CRD's R437/R258 harnesses (no DataModel in the unit runner; the fake Humanoid has no MoveDirection). In a live game both exist, so players would never have hit it, but now it skips cleanly. Regression test added. With the fix, every R437/R258 case passes with the flag ON. The harness can't exercise the lean itself, so this card is the real check.

### 4. BlockHold (`roblox-dev/block-hold`)
- **Do:** M1 a dummy and hold F during the endlag. Take a stun while holding F. Then guard-break someone holding F.
- **PASS:** the guard comes up as soon as you're free, with no second press. After a stun, the guard comes up when the stun ends. After a guard break, it does NOT come back up (AfterGuardBreak false).
- **FAIL:** you have to re-press, the guard comes up during your own endlag or stun, or it auto-blocks after a guard break.

### 5. M1Cancel (`roblox-dev/m1-cancel`)
- **Do:** M1 a dummy once and press a skill right after the hit lands. Then whiff an M1 and press a skill.
- **PASS:** on a hit, the skill fires about 0.06 s after contact, before the swing ends. On a whiff, it waits for the normal endlag. The 4th (finisher) M1 can't be cancelled (Finisher false).
- **FAIL:** a cancel on a whiff or on the finisher, or the skill doesn't come out early on a hit.

### 6. M1Arc (`roblox-dev/m1-arc`)
- **Do:** stand a dummy directly beside you (90°) and M1, then behind you, then in front. Then hug a dummy (inside 2 studs) at an angle.
- **PASS:** front and the ±75° cone hit. Beside and behind miss. Inside 2 studs it always hits (contact).
- **FAIL:** a front hit is missed, or a side or behind hit still lands.

### 7. DashPips (`roblox-dev/dash-pips`)
- **Do:** look at the HUD at 1280×720, 1920×1080 and on a phone emulator. Side-dash and back-dash, and watch the two pills drain and refill. Open the picker, Shop and Settings.
- **PASS:**
  - two thin pills sit next to the bars stack, overlapping nothing;
  - the side pill refills in 2.0 s and the front/back pill in 4.5 s (a forward dash shares it);
  - a short outline flash when a pill is ready, with no flash under Reduced Motion;
  - the pills hide while any menu is open or before you pick a hero.
- **FAIL:** they overlap a button or bar, sit off-screen or under the notch, flicker, or show in menus.

### 8. M1Timing (`roblox-dev/m1-timing`, 52e0fb9)
- **Do:** flip `Settings.Enabled` in `ReplicatedStorage.Shared.Logic.M1Timing` before Play. M1 a dummy twice, wait 1.45 s, then M1 again. Then wait 1.6 s and M1 again. Finish a full 4-hit set and press M1 as fast as you can afterwards.
- **PASS:** after 1.45 s the chain continues (3rd hit), after 1.6 s it restarts at hit 1, and the next set starts about 1.2 s after the finisher (0.9 s with the flag OFF). The client swing preview matches the server (no double or missing swing).
- **FAIL:** the chain resets before 1.5 s, the predicted swing differs from the server's, or the downtime is still 0.9 s.

### 9. RushConfirm (`roblox-dev/rush-confirm`, e398091)
- **Do:** flip `Settings.Enabled` in `ReplicatedStorage.Shared.Logic.RushConfirm`. As Tenfold in Surge, use CycloneBarrage at a dummy 6 studs ahead, with a second dummy just behind and to the side of you. Repeat with Ember's MeteorLoop. Then GustDash with a dummy right behind you.
- **PASS:** the target takes every hit and the dummy behind takes none; GustDash doesn't hit behind.
- **FAIL:** the target drops later hits, or the dummy behind or on the old path is hit.
- Server only, so one Low and one Reduced Motion pass is enough.

### 10. SurgeLock (`roblox-dev/surge-lock`, a953c58)
- **Do:** flip `Settings.Enabled` in `ReplicatedStorage.Shared.Logic.SurgeLock`. Fill Surge, activate it and use skill 1. Press 2 during the countdown, then right after it clears. Check on desktop and a phone emulator, with Reduced Motion and with Low graphics.
- **PASS:** boxes 2–4 show a Surge-tinted plate counting down from 2.5 while box 1 shows its own cooldown. Pressing 2 does nothing until the plate clears, then works; there's a gold blink on clear (none under Reduced Motion). The overlay sits exactly on the boxes and taps still go through.
- **FAIL:** the plate is offset, blocks taps, shows outside Surge or in menus, or the box looks ready while the server still refuses.
- Known trade-off: during the 2.5 s the gamepad key chip is under the plate.

### 11. RiseConfirm (`roblox-dev/rise-confirm`, 0d8a203)
- **Do:** flip `Settings.Enabled` in `ReplicatedStorage.Shared.Logic.RiseConfirm` (server). As Jadewind, use Rising Cyclone on a standing dummy 4 studs ahead, then on nothing, then on a blocking dummy. With the flag OFF, try the standing dummy once first (it should whiff on master).
- **PASS (ON):** the standing dummy takes 11 and is launched, and Jadewind rises with it. A whiff stays on the ground. A block doesn't rise.
- **FAIL:** a whiff still launches Jadewind, the rise starts before contact, or the swing pose looks broken when grounded.
- Trade-off to judge: it no longer reaches a target 8 studs up (master did). Server only, so one Low and one Reduced Motion pass is enough.

### 12. BlockFacing (`roblox-dev/block-facing`, now 6fcc4b3)
- **Do:** flip `Settings.Enabled` in `ReplicatedStorage.Shared.Logic.BlockFacing` (server). Put a dummy on Blocking, facing you, 4 studs away. Use a projectile (Ember Shot), a rush (Blaze Dash) and a guard-break rush (Shield Charge). Then walk behind the dummy and repeat. With the flag OFF, try Ember Shot once first: on master it lands clean through the block.
- **PASS (ON):** from the front, the projectile and rush show the block FX and only chip damage, and Shield Charge guard-breaks. From behind, both land clean. Raising block right as Ember Shot leaves parries it.
- **FAIL:** a frontal block still eats clean hits from projectiles or rushes, a hit from behind gets blocked, or knockback goes the wrong way. Server only, so one Low and one Reduced Motion pass is enough.
- Owner call: blink/leap melee (BlinkChain, DawnSlam, ThunderHop) still goes through a front block by design.

### 13. KnockFacing (`roblox-dev/knock-facing`, 657d4e8; needs block-facing)
- **Do:** with the flag OFF, stand 4 studs in front of a dummy and use Rune Bolt, then Shield Charge. On master the dummy flies back TOWARD you. Flip `Settings.Enabled` in `ReplicatedStorage.Shared.Logic.KnockFacing` (server) and repeat. Then try Swing Tether Yank (pull) and an M1 combo ender.
- **PASS (ON):** projectiles and rushes knock the dummy away from you, along the shot or rush direction. Tether Yank still pulls it in. The M1 ender knockback is unchanged.
- **FAIL:** a projectile or rush still knocks the target toward you, a pull pushes away, or melee knockback changed. Server only, so one Low and one Reduced Motion pass is enough.
- Owner call: melee leaps (Dawn Slam, Sky Splitter, …) still knock toward your side, because you land past the target.

### 14. ParryFish (`roblox-dev/parry-fish`, 3617c08)
- **Do:** this is an exploit fix, so Studio play can't reproduce the bug with the real client (it only sends SetBlock on change). Check instead that nothing normal changed with `Settings.Enabled` ON in `ReplicatedStorage.Shared.Logic.ParryFish` (server): take an M1 combo while tapping and while holding F; then, from neutral, time F against a single M1 to parry it.
- **PASS (ON):** the combo plays out exactly as with the flag OFF (hits 1-3 land; with block-hold ON a held F still blocks from hit 4). A timed parry from neutral still works. The automated scenario covers the exploit itself (mashing clients never parry hit 4 ON; they do OFF).
- **FAIL:** a clean neutral parry stops working, or blocking/combos feel different from OFF. Server only, so one Low and one Reduced Motion pass is enough.
- Owner call: the M1 hit-4 stun gap (43-176 ms) itself is a CRD timing decision.

### 15. M1String (`roblox-dev/m1-string`, 8ee89c5)
- **Do:** set `Settings.Enabled` ON in `ReplicatedStorage.Shared.Logic.M1String` (server). As Ferrovane, Rune and Ember, M1 a dummy 4 times at a steady rhythm; then mash M1 as fast as you can; then stop after hit 2.
- **PASS (ON):** a steady 4-hit string never lets the dummy act or block between hits. Stopping after hit 2 frees it within about a quarter second. Combos still end by 2.4 s and at the damage cap.
- **Known (pinned in tests):** frantic mashing can still drop Ferrovane/Prism/Rift hit 4 by a few frames (the 9/s input throttle vs. Grace 0.1).
- **FAIL:** the victim stays stunned noticeably after you stop, combos run past Break Free, or skills woven between M1s become true when they weren't OFF. Server only, so one Low and one Reduced Motion pass is enough.

### 16. BounceSight (`roblox-dev/bounce-sight`, 151e572)
- **Do:** set `Settings.Enabled` ON in `ReplicatedStorage.Shared.Logic.BounceSight` (server). Put three dummies in a row 10 studs ahead: one in front of you, one about 8 studs to its side behind a wall or pillar, one about 15 studs to the other side in the open. Throw Shield's RicochetBuckler (and Hexcharge's BounceBurst) at the front dummy.
- **PASS (ON):** the bounce skips the hidden dummy and hits the open one. With no wall it still chains to the nearest first, the same as before.
- **FAIL:** a bounce curves into a wall toward someone you can't see, a bounce hits someone through a wall, or bounces stop chaining in the open. Server only, so one Low and one Reduced Motion pass is enough.

### 17. M1Buffer (`roblox-dev/m1-buffer`, 4b1f352; stacked on m1-string)
- **Do:** set `Settings.Enabled` ON in `ReplicatedStorage.Shared.Logic.M1Buffer` (server), and also M1String for the paired check (Grace becomes 0.05 while both are ON). As Ferrovane, Prism and Rift, M1 a dummy at a slow steady 6 presses/second, then mash as fast as you can. Then press M1 while stunned, while holding block and while ragdolled, and press M1 just as your target dies or leaves.
- **PASS (ON):** both rhythms give a true 4-hit string, and mashing still gives one swing per link, never extra swings. A press up to about 0.13 s early starts on the first free frame. A press made while stunned, blocking or ragdolled, or at a target that's gone, does nothing. Skills behave exactly as before.
- **FAIL:** an extra or "ghost" swing after you stop pressing, a swing coming out after a stun/block/ragdoll ends with no new press, M1s firing faster than about 9 a second, or a delay you can feel on normal presses. Server only, so one Low and one Reduced Motion pass is enough.

## Studio sheet: Low graphics / Reduced Motion / phone (box pass, 2026-10-25, 3:38 AM local)
Box-only pass on scratch 51f1ba5 so Claude's morning Studio check can skip what the code and tests already prove. **Done** = proved on the box. **Studio** = still needs Studio.
- **Server-only flags** (BlockedEndlag, M1Cancel server half, M1Arc, RushConfirm, RiseConfirm, BlockFacing, KnockFacing, ParryFish, M1String, M1Buffer, BounceSight): **Done.** Low graphics and Reduced Motion can't change them, since they draw nothing and never read either setting. On phones they get the same remotes as PC: touch M1 sends the same UseMove, and touch Block the same SetBlock press and release (`Controllers/Input.luau` 295, via the shared HeldInput, so opening a menu releases it once). **Studio:** only the feel per card, on one device.
- **BlockHold, phone:** **Done.** The touch Block button holds through the same `name == "Block", down` path as F and L2, so press and release both reach the server. **Studio:** on a phone emulator, hold Block through an M1 stun. The guard should rise when the stun ends without lifting your finger.
- **M1Buffer, phone:** **Done.** A tap is one UseMove, the same as a click, and the 6 cps and 60 cps scenarios cover tap speed. **Studio:** tap M1 just before the last swing ends. The next swing should come out without a second tap.
- **DashPips:** **Done.** Placement is pinned by `DashPips.spec` (phone landscape, portrait, 844x320 short, tablet, PC). Today's matrix over 10 sizes (667x375 to 2560x1440, touch and desktop) found it always placed. On iPhone SE + touch it sits right of the hotbar (444,341), and it never overlaps the stick, jump, buttons or bars. It uses plain frames, with no blur or particles, so Low costs the same. The 0.15 s ready flash is skipped under Reduced Motion (`DashPipsView` 123). **Studio:** look once on a phone emulator for 16x28 px readability, then toggle Reduced Motion and confirm no flash.
- **SurgeLock:** **Done.** Box rects equal the hotbar boxes (`SurgeLock.spec` "box rects sit exactly…"). On every size above all 4 boxes are on-screen, never cover a touch button (M1/Block/Dash/BreakFree) and never overlap the pips. It is non-interactive, so taps pass through. Plain frames on Low; the unlock flash is skipped under Reduced Motion (`SurgeLockView` 146, pinned by the spec's source test). **Studio:** in Surge on a phone, the lock box should sit exactly on the skill box.
- **RagdollSteer:** **Done.** It reads `Humanoid.MoveDirection` (`RagdollSteer` 117), which the stock touch thumbstick, gamepad and WASD all feed, so it is device-agnostic in code. It doesn't touch the camera, so Reduced Motion is not involved. **Studio (the one real unknown):** on a phone emulator, ragdoll yourself and push the thumbstick. MoveDirection must still change while ragdolled (it's the same open question as card 3).
- **DashCurve:** **Done.** It is movement physics only, with no camera, VFX or setting reads, so Low and Reduced Motion should NOT change it (equal speed for every player). **Studio:** dash once with the Dash touch button.
- **M1Timing:** **Done.** The client uses the same chain reset as the server (`CombatFx` 968), and nothing visual changes. **Studio:** none beyond card 8.

## Box results, 2026-10-25 run (17 flags + the M1String/M1Buffer pair)
Ran 3:14-3:34 AM local (MST) on scratch 8123a42 (`rd-flag-sweep.sh`, which now has M1Buffer, a pair run, and a stricter classifier). Baseline all OFF: 919 units / 582 scenarios, 0 failed. **0 REAL failures:** each of the 17 flags alone, **M1String + M1Buffer ON together (917/919, 582/582; only their two "ships OFF" pins)**, and ALL ON (902/919, 581/582; only the 17 ships-OFF pins plus DashCurve's client OFF scenario).
- **Earlier runs (sweeps 17-18) and what each failure turned out to be. All were cross-flag test pins, none a game bug:**
  - m1-string's spec expected Grace 0.1, but it's 0.05 when paired.
  - Its "known limit" Ferrovane mash case started passing, because the buffer closes it.
  - Its "OFF does parry" reference and parry-fish's two OFF (master) pins changed, because with the buffer ON a block-masher can't parry the finisher any more.
  - **Fix (test-only):** m1-buffer 4b1f352 (m1-string's tests pin M1Buffer OFF; the per-hero pair case also runs at 60/s) and parry-fish 4c59cdd (guarded M1Buffer pin).
- **Tool fix:** the classifier used to mark any "OFF (master)" failure as expected, so parry-fish's pins slipped through as "expected" under M1Buffer ON in sweep 18. Now a failure only counts as expected when it's in a file belonging to a flag that's ON (`<flag>.spec` / `<flag>.scenario`). Backup: `/tmp/rd-flag-sweep.sh.bak-0315`.

## Box results, 2026-10-25 run (16 flags)
Ran 1:37-1:50 AM local (MST) on scratch fd9183f (`rd-flag-sweep.sh`, BounceSight added). Baseline all OFF: 910 units / 538 scenarios, 0 failed. **All 16 flags flip clean, one at a time and ALL ON together: 0 REAL failures.** Each one fails only its own "ships OFF" pin (plus DashCurve's client OFF scenario). The cross-flag pins from the 15-flag run are fixed (see below).

## Box results, 2026-10-25 run (15 flags)
Ran 1:22-1:34 AM local (MST) on scratch 72247cf (`rd-flag-sweep.sh`, ParryFish + M1String added). Baseline all OFF: 906 units / 526 scenarios, 0 failed. 12 of 15 flags flip clean (only their own "ships OFF" pins fail). Three showed REAL failures. **All were cross-flag test pins, not game bugs:**
- **BlockHold ON:** parry-fish's 4 OFF pins, 3 of its ON pins, and m1-string's "OFF does parry" check. With BlockHold a spammed Down counts as a held button, so the victim *blocks* (Kind 1) as soon as stun lapses, and no parry happens at all. ParryFish's goal still holds; the pins just assumed the per-press block.
- **ParryFish ON:** m1-string's "OFF does parry" reference case.
- **M1String ON:** parry-fish's OFF pins (M1String closes the stun gap they exploit), and the M1String spec's ComboSim case, whose OFF baseline read the global flag.
- **Fix (test-only, 1:35 AM):** parry-fish 632c410 + 82f56a0 and m1-string e692c90 + b383f0c pin the other flags OFF through a guarded require (a no-op where a module is absent). The spec now sets its OFF baseline explicitly. The ALL ON run still covers the combined behavior. Scratch fd9183f ALL GREEN 910/538. The 16-flag rerun (with BounceSight) is in the section above: clean.
- **Owner note (gameplay, not a bug):** with BlockHold + ParryFish ON, mashing block during an M1 string turns into a block the moment stun lapses. With M1String also ON, a clean string stays true, so that's TSB-like. Without M1String, Ferrovane/Rune/Stone strings get blocked at hit 2-3 by a held button.

## Box results, 2026-10-25 run (13 flags)
Run Sun 2026-10-25, 12:57–1:07 AM local, on `scratch/rd-on-v44` before the parry-fish merge, retimes patch applied. **0 real failures.** It completed even though the agent run was interrupted around 1:13 AM. (The 12-flag run had stopped before its ALL-ON pass.)

| Run | Unit | Scenarios | REAL failures |
|---|---|---|---|
| all OFF | 889/0 | 491/0 | 0 |
| each single flag ON (13 runs) | 888/1 | 491/0 (DashCurve 490/1) | 0 (each failure is that flag's own "ships OFF"/OFF-pin case) |
| ALL ON together | 876/13 | 490/1 | 0 (13 expected) |

## Box results, 2026-10-25 run (11 flags)
Run Sun 2026-10-25, 12:31–12:39 AM local, on `scratch/rd-on-v44` **3b3e17e** (v44 + slices 1–13), retimes patch applied. **0 real failures.** The script labelled RiseConfirm's guard "the flag ships OFF" as REAL only because its name didn't match the expected pattern. At 12:44 AM the pattern was widened to include "ships OFF".

| Run | Unit | Scenarios | REAL failures |
|---|---|---|---|
| all OFF | 879/879 | 403/403 | 0 |
| DashCurve ON | 878/879 | 402/403 | 0 (2 expected) |
| each other flag ON alone (BlockedEndlag … RiseConfirm) | 878/879 | 403/403 | 0 (1 expected each) |
| ALL ON together | 868/879 | 402/403 | 0 (12 expected) |

## Box results, 2026-10-25 run (10 flags)
Run Sun 2026-10-25, 12:00–12:07 AM local, on `scratch/rd-on-v44` **18c8cd4** (crd/v44-feel-v40 8ee0e70 plus slices 1–11), retimes patch applied. **0 REAL failures.** The earlier 7-flag table below stays as history.

| Run | Unit | Scenarios | REAL failures |
|---|---|---|---|
| all OFF | 873/873 | 298/298 | 0 |
| DashCurve ON | 872/873 | 297/298 | 0 (2 expected) |
| BlockedEndlag, RagdollSteer, BlockHold, M1Cancel, M1Arc, DashPips, M1Timing, RushConfirm, SurgeLock ON (each alone) | 872/873 | 298/298 | 0 (1 expected each) |
| ALL ON together | 863/873 | 297/298 | 0 (11 expected) |

## Box results (Lune unit tests + runtime scenarios)
Run 2026-10-24, 11:26–11:31 PM local, on `scratch/rd-on-v44` 43b1d3f (crd/v44-feel-v40 8ee0e70 plus all 7 slices plus the ragdoll-steer fix), with the test retimes patch applied. Script: `/workspace/roblox/tools/rd-flag-sweep.sh [ref]`. It takes about 5 min, runs in a temp worktree it removes afterwards, and commits nothing. It sorts each failure into **expected** (that flag's own "ships OFF" guard) or **REAL**. Set `RETIMES=none` to skip the retimes patch.

| Run | Unit | Scenarios | REAL failures |
|---|---|---|---|
| all OFF | 851/851 | 287/287 | 0 |
| DashCurve ON | 850/851 | 286/287 | 0 (2 expected) |
| BlockedEndlag ON | 850/851 | 287/287 | 0 (1 expected) |
| RagdollSteer ON | 850/851 | 287/287 | 0 (1 expected) |
| BlockHold ON | 850/851 | 287/287 | 0 (1 expected) |
| M1Cancel ON | 850/851 | 287/287 | 0 (1 expected) |
| M1Arc ON | 850/851 | 287/287 | 0 (1 expected) |
| DashPips ON | 850/851 | 287/287 | 0 (1 expected) |
| ALL ON together | 844/851 | 286/287 | 0 (8 expected) |

**First sweep (before slice 8's fixes), and what each failure turned out to be:**
- **BlockedEndlag ON**, 3 guard-break scenarios: test timing. The 2nd M1 press at +0.36 s lands inside the (intended) longer blocked endlag. Fix: the retimes patch, which waits 0.36 + 0.35 s. With it, guard break still works with the flag ON and OFF.
- **DashCurve ON**, motion-handover "R258 controls: a matched echo is adopted": a test shortcut. The case echoed the mover's live velocity, which the curve front-loads. The real server Lunge echo is the flat velocity, and `MovementFeel.predict` records the flat one too, so live play still matches. Fix: echo the flat velocity (in the retimes patch; passes with the flag ON and OFF).
- **RagdollSteer ON**, 2 R437 specs and 2 R258 scenarios: a real robustness bug in my module (it threw without a DataModel or a MoveDirection). Fixed on the branch at 2a6411a, with a regression test that bites when the fix is reverted.

**For CRD when flipping:** apply `/workspace/roblox/handoff-patches/2026-10-24-roblox-dev-flag-flip-test-retimes.patch` (test-only; 3 files, +10/-4; applies cleanly on master, crd/v44-feel-v40 and codex/v43-assets), and delete or invert each flipped flag's "off by default" guard case.
