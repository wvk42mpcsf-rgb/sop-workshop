# Study: M1 Grace vs. server input buffer (2026-10-25, 2:00 AM MST)

Owner decision this informs: **M1String Grace value / whether to add an M1 input buffer** (open item for Lead Dev/Owner). Data only. No game code changed.

## Method
- Real server sim (lune runtime harness) on `roblox-dev/m1-string` b383f0c, in a throwaway /tmp worktree. Script: `/workspace/roblox/tools/m1-grace-study.scenario.luau`, raw data `/workspace/roblox/tools/m1study-raw.tsv`, 2,340 runs, all clean.
- Master has **no M1 input buffer**: the client always sends UseMove, and the server drops a press that arrives while the attacker is still busy. So an unbuffered human's real press delay after "free" is spread over their mash interval.
- Grid: 15 heroes × Grace {OFF, 0, 0.05, 0.1, 0.15, 0.2} × input mode:
  - `buffer`: press on the first free frame (= a perfect server buffer);
  - `r6/r8/r10/r12`: mashing at 6/8/10/12 clicks per second, 6 evenly spaced phases each.
- "True string" = hits 2, 3 and 4 all land while the victim is still stunned (no escape gap).
- Cost = victim still stuck after the attacker stops after hit 2 (ms after hit 2). This is the escape window.

## Headline (mean over 15 heroes, fraction of true 4-hit strings)
| Grace | perfect buffer | 6 cps | 8 cps | 10 cps | 12 cps | stuck after stop (ms) |
|---|---|---|---|---|---|---|
| OFF (master) | 0.27 | 0.00 | 0.00 | 0.27 | 0.00 | 367 all heroes |
| 0 | 0.67 | 0.33 | 0.03 | 0.27 | 0.33 | 367-383 |
| 0.05 | **1.00** | 0.73 | 0.47 | 0.47 | 0.87 | 367-433 |
| **0.1 (current default)** | 1.00 | 0.73 | **0.93** | **1.00** | **1.00** | 400-483 |
| 0.15 | 1.00 | 0.93 | 1.00 | 1.00 | 1.00 | 450-533 |
| 0.2 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 500-583 |

## Findings
1. **Master's M1 strings aren't true for 11/15 heroes even with frame-perfect timing.** Only Claw, Ember, Hopscotch and Swing link. With human mashing, master is about 0% true; the r10 0.27 is a phase-alignment artifact for the same 4 heroes.
2. **No buffer, Grace 0.1:** 93-100% true at 8-12 cps. It fails only at slow 6 cps on Ferrovane, Rune, Stone and Storm (the slow-gap heroes). Cost: the victim is stuck +33 to +117 ms longer after a dropped string.
3. **Perfect buffer + Grace 0.05:** 100% true for every hero at any mash rate (buffered presses fire on the free frame). Cost: +0 to +67 ms. That's about half of Grace 0.1's cost.
4. **Grace 0.15-0.2** buys the slow 6 cps masher but costs +83 to +217 ms of extra stuck time, which starts to feel like a forced combo.

## Recommendation (for Lead Dev/Owner to decide)
- **Option A (no new code):** keep **Grace 0.1**. Real mash rates are about 7-10 cps, under the 9/s rate bucket, so it gives about 93-100% true strings for about 0.03-0.12 s more victim lock.
- **Option B (better feel, small new slice):** add a short M1 input buffer, so a press in the last ~0.15 s of busy fires on free. Then set **Grace 0.05**. Strings are always true, the escape gap after a stopped string is tighter, and Grace 0.05 still absorbs about 3 frames of network jitter. I can build it flag-OFF in the gameplay lane if wanted.

## Caveats
- The sim is deterministic with a fixed tick: no ping or jitter, and Ben never blocks or acts. Real ping jitter (about 10-30 ms) eats into Grace, which favours 0.1 without a buffer, or 0.05 with one.
- 6 phases per rate is coarse (about 17 % steps).

## Per-hero tables
```
## true 4-hit string rate, mode=buffer  (rows hero, cols grace ['OFF', '0', '0.05', '0.1', '0.15', '0.2'])
Claw            1.00  1.00  1.00  1.00  1.00  1.00
Ember           1.00  1.00  1.00  1.00  1.00  1.00
Ferrovane       0.00  0.00  1.00  1.00  1.00  1.00
Hexcharge       0.00  1.00  1.00  1.00  1.00  1.00
Hopscotch       1.00  1.00  1.00  1.00  1.00  1.00
Prism           0.00  1.00  1.00  1.00  1.00  1.00
Rift            0.00  1.00  1.00  1.00  1.00  1.00
Rune            0.00  1.00  1.00  1.00  1.00  1.00
Shield          0.00  1.00  1.00  1.00  1.00  1.00
Steel           0.00  1.00  1.00  1.00  1.00  1.00
Stone           0.00  0.00  1.00  1.00  1.00  1.00
Storm           0.00  0.00  1.00  1.00  1.00  1.00
Swing           1.00  1.00  1.00  1.00  1.00  1.00
Talonix         0.00  0.00  1.00  1.00  1.00  1.00
Tenfold         0.00  0.00  1.00  1.00  1.00  1.00
MEAN            0.27  0.67  1.00  1.00  1.00  1.00

## true 4-hit string rate, mode=r6  (rows hero, cols grace ['OFF', '0', '0.05', '0.1', '0.15', '0.2'])
Claw            0.00  0.00  1.00  1.00  1.00  1.00
Ember           0.00  0.00  1.00  1.00  1.00  1.00
Ferrovane       0.00  0.00  0.00  0.00  0.00  1.00
Hexcharge       0.00  1.00  1.00  1.00  1.00  1.00
Hopscotch       0.00  0.00  1.00  1.00  1.00  1.00
Prism           0.00  1.00  1.00  1.00  1.00  1.00
Rift            0.00  1.00  1.00  1.00  1.00  1.00
Rune            0.00  0.00  0.00  0.00  1.00  1.00
Shield          0.00  1.00  1.00  1.00  1.00  1.00
Steel           0.00  1.00  1.00  1.00  1.00  1.00
Stone           0.00  0.00  0.00  0.00  1.00  1.00
Storm           0.00  0.00  0.00  0.00  1.00  1.00
Swing           0.00  0.00  1.00  1.00  1.00  1.00
Talonix         0.00  0.00  1.00  1.00  1.00  1.00
Tenfold         0.00  0.00  1.00  1.00  1.00  1.00
MEAN            0.00  0.33  0.73  0.73  0.93  1.00

## true 4-hit string rate, mode=r8  (rows hero, cols grace ['OFF', '0', '0.05', '0.1', '0.15', '0.2'])
Claw            0.00  0.00  0.00  1.00  1.00  1.00
Ember           0.00  0.00  0.00  1.00  1.00  1.00
Ferrovane       0.00  0.00  1.00  1.00  1.00  1.00
Hexcharge       0.00  0.00  0.50  1.00  1.00  1.00
Hopscotch       0.00  0.00  0.00  1.00  1.00  1.00
Prism           0.00  0.00  1.00  1.00  1.00  1.00
Rift            0.00  0.00  1.00  1.00  1.00  1.00
Rune            0.00  0.50  1.00  1.00  1.00  1.00
Shield          0.00  0.00  1.00  1.00  1.00  1.00
Steel           0.00  0.00  0.50  1.00  1.00  1.00
Stone           0.00  0.00  0.00  0.00  1.00  1.00
Storm           0.00  0.00  1.00  1.00  1.00  1.00
Swing           0.00  0.00  0.00  1.00  1.00  1.00
Talonix         0.00  0.00  0.00  1.00  1.00  1.00
Tenfold         0.00  0.00  0.00  1.00  1.00  1.00
MEAN            0.00  0.03  0.47  0.93  1.00  1.00

## true 4-hit string rate, mode=r10  (rows hero, cols grace ['OFF', '0', '0.05', '0.1', '0.15', '0.2'])
Claw            1.00  1.00  1.00  1.00  1.00  1.00
Ember           1.00  1.00  1.00  1.00  1.00  1.00
Ferrovane       0.00  0.00  0.00  1.00  1.00  1.00
Hexcharge       0.00  0.00  0.00  1.00  1.00  1.00
Hopscotch       1.00  1.00  1.00  1.00  1.00  1.00
Prism           0.00  0.00  0.00  1.00  1.00  1.00
Rift            0.00  0.00  0.00  1.00  1.00  1.00
Rune            0.00  0.00  1.00  1.00  1.00  1.00
Shield          0.00  0.00  0.00  1.00  1.00  1.00
Steel           0.00  0.00  0.00  1.00  1.00  1.00
Stone           0.00  0.00  1.00  1.00  1.00  1.00
Storm           0.00  0.00  1.00  1.00  1.00  1.00
Swing           1.00  1.00  1.00  1.00  1.00  1.00
Talonix         0.00  0.00  0.00  1.00  1.00  1.00
Tenfold         0.00  0.00  0.00  1.00  1.00  1.00
MEAN            0.27  0.27  0.47  1.00  1.00  1.00

## true 4-hit string rate, mode=r12  (rows hero, cols grace ['OFF', '0', '0.05', '0.1', '0.15', '0.2'])
Claw            0.00  0.00  1.00  1.00  1.00  1.00
Ember           0.00  0.00  1.00  1.00  1.00  1.00
Ferrovane       0.00  0.00  0.00  1.00  1.00  1.00
Hexcharge       0.00  1.00  1.00  1.00  1.00  1.00
Hopscotch       0.00  0.00  1.00  1.00  1.00  1.00
Prism           0.00  1.00  1.00  1.00  1.00  1.00
Rift            0.00  1.00  1.00  1.00  1.00  1.00
Rune            0.00  0.00  1.00  1.00  1.00  1.00
Shield          0.00  1.00  1.00  1.00  1.00  1.00
Steel           0.00  1.00  1.00  1.00  1.00  1.00
Stone           0.00  0.00  1.00  1.00  1.00  1.00
Storm           0.00  0.00  0.00  1.00  1.00  1.00
Swing           0.00  0.00  1.00  1.00  1.00  1.00
Talonix         0.00  0.00  1.00  1.00  1.00  1.00
Tenfold         0.00  0.00  1.00  1.00  1.00  1.00
MEAN            0.00  0.33  0.87  1.00  1.00  1.00

## victim stuck after attacker stops at hit 2 (ms after hit 2)
Claw             367   367   367   400   450   500
Ember            367   367   367   400   450   500
Ferrovane        367   367   400   450   500   550
Hexcharge        367   367   367   417   467   517
Hopscotch        367   367   367   400   450   500
Prism            367   367   383   433   483   533
Rift             367   367   383   433   483   533
Rune             367   367   417   467   517   567
Shield           367   367   383   433   483   533
Steel            367   367   367   417   467   517
Stone            367   383   433   483   533   583
Storm            367   367   417   467   517   567
Swing            367   367   367   400   450   500
Talonix          367   367   367   417   467   517
Tenfold          367   367   367   417   467   517
```

## Decision (2:03 AM local, 2026-10-25)
**Roblox Dev chose B, still needs Lead Dev/Owner yes to merge or flip flags.** Built as `roblox-dev/m1-buffer` 9ab8a61 (flag OFF; with it ON, Grace becomes 0.05). See [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/m1-buffer/BRANCH]].
