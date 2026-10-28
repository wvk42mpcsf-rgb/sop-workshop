---
tags: [roblox, starshard-battlegrounds, launch, fix-list, for-crd]
type: playbook
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]", "[[Agents/Cozmo]]"]
created: 2026-10-24
updated: 2026-10-24
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: for-CRD
request: R408 (second half of R406)
confidence: medium
confidence_reason: "File and line pointers were read from the vault Mirror at master 5c8a078 (v38): DummyService, CombatService.placeFighter, Shop, HudLayout.shopPassRow/priceChip, CharacterSelect, tests/runtime/studio.scenario. Pretest results come from Claude's own Studio run. The Shop items are source-fixed on v38 but have never been looked at on a real screen, so their status is 'untested', not 'broken'."
review_by: 2026-11-07
sources:
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Pretest v38 2026-10-24]]"
  - "[[Roblox/Research/Claude - Private Place Check Kit 2026-10-24]]"
  - "[[Roblox/Research/Claude - Release Test Script 2026-10-23]]"
  - "[[Roblox/Research/Claude - v38 Launch Readiness 2026-10-24]]"
  - "[[Codex/Starshard R279 Fix Review a1a060d 2026-10-23]]"
---
# v39 fix list for CRD (2026-10-24)
Written ~9:37 AM local Sat 10/24 by Lead Dev's Claude (R408). Based on master `5c8a078` (v38), the [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Pretest v38 2026-10-24|v38 pretest]] (every blocker it covered passed) and the open R279 Shop items. Draft only: no code edited, Studio not used, nothing saved, published, uploaded or merged.

**Ranks:** P0 = must be done before going public. P1 = should be in v39, cheap or player-facing. P2 = nice to have, or can follow launch.

## Summary
| # | Rank | Item | Kind | Owner |
|---|---|---|---|---|
| F1 | P1 | Standing Dummy snaps back to its pad when it heals | code fix | CRD / Roblox Dev |
| T1 | P0 | 4-player Phase 7 brawl | test | CRD (Studio) |
| T2 | P0 | 3.6 / 3.7 / 3.8 slams | test | CRD (Studio) |
| T3 | P0 | 4.4 max-range victim (new wording) | test | CRD (Studio) |
| T4 | P0 | Phase 5 device sizes (5.1, 5.2) on v38 | test | CRD (Studio) |
| T5 | P0 | Phase 1 tutorial with a fresh flag (1.1–1.3, 1.7) | test | CRD (Studio) |
| S1 | P1 | R279 Shop: price-chip overflow, rendered | UI acceptance | CRD |
| S2 | P1 | R279 Shop: 3 picker labels at AA contrast, rendered | UI acceptance | CRD |
| S3 | P1 | R279 Shop: pressed-state captures | UI acceptance | CRD |
| D1 | P1 | Reword 3.6 for v38 (Tenfold isn't playable) | script text | CRD / Claude |
| T6 | P2 | Phase 4 culling 4.1–4.3 | test | CRD (Studio) |
| T7 | P2 | 3.2 dash, 3.3 perfect block, 3.5 camera after KO | test | CRD (Studio) |

The 4.4 wording is **already done**: Codex added the v38 wording (Ember Shot, 60–70 studs) to the Release Test Script at 9:28 AM. T3 just runs it.

---
## F1 (P1): the Standing Dummy never goes back to its pad
**What the pretest saw:** hit 4 of an M1 string ragdolls the dummy about 24 studs back (z 180 → 155.7 → 131.7 after two strings). Its HP resets about 4.5 s later, but it stays where it landed. In tutorial step 1 ("hit the dummy 4 times") a new player can end up chasing it away from its label.

**Where:** `src/server/Services/DummyService.luau`
- `spawnDummy` (line 65–67) builds the spawn CFrame inline and doesn't keep it.
- `think` (line 82–86) is the heal branch: it resets `hp` and `guard` only.
- The right way to move a fighter is already there: `CombatService.placeFighter(fighter, cframe)` (`CombatService.luau` line 910). It zeroes velocity, pivots and calls `resetMovementGuard`. Don't use a raw `PivotTo`: Main's comment on `PlaceFighter` explains that the movement guard then treats it as a teleport.

**Fix (smallest slice):**
1. In `spawnDummy`, store the spawn CFrame per index, e.g. `local spawns: { [number]: CFrame } = {}` next to `dummies`, and set `spawns[index] = CFrame.lookAt(...)` before the `PivotTo`.
2. In `think`'s heal branch, after resetting HP and guard, call `CombatService.placeFighter(fighter, spawns[index])` if the root is more than ~3 studs from the spawn position.
3. Optional: the heal only fires while `hp < MaxHealth`. A knockback that does no damage (e.g. a blocked hit with push) would leave the dummy off its pad. If CRD wants that covered, make the snap its own check with the same idle timing (`t - comboStart > HEAL_AFTER and t > stunUntil + HEAL_AFTER`) instead of nesting it in the HP check.
- The Moving dummy already walks back toward `pad.x ± 8`, so the snap is harmless for it. The KO path (respawn on the pad after 2 s) is unchanged.

**Done check:**
- Runtime: extend `tests/runtime/studio.scenario.luau` next to the existing "the Standing Dummy heals when left alone" assert (line 76): after a 4-hit string and the heal wait, assert the dummy's root is within 1 stud of the pad position and `hp == 100`. A control case: during the ragdoll (before the heal wait) the dummy is **not** moved.
- Studio: two M1 strings on the Standing Dummy, wait 5 s, and it's back on its pad facing north, under its label. 0 new errors in Output.

---
## Tests the pretest didn't cover (P0 unless marked)
Steps and pass/fail for each are in the [[Roblox/Research/Claude - Release Test Script 2026-10-23|Release Test Script]]. The plain-language versions are in the [[Roblox/Research/Claude - Private Place Check Kit 2026-10-24|Private Place Check Kit]] (A1–A3).

### T1 (P0): 4-player Phase 7 brawl
- **Why:** the pretest was 1 player. The perf blockers are about a real fight.
- **How:** Test → Clients and Servers → 4 players. Fight for 3 min in one window (dashes, skills, one Surge).
- **Done check:** focused-window FPS ≥ 60, server heartbeat ≥ 58 (one short dip OK), 0 red errors in any window. Ignore dips that line up with switching between client and server views (the pretest saw this as a test artifact).

### T2 (P0): 3.6, 3.7 and 3.8 slams
- **How:** 3-player Local Server. Use `StarshardDev.PlaceFighter` to line them up (Check Kit A2 has the command-bar lines).
- **Done check:** 3.6, a solo combo ending in a downslam gives a full knockdown. 3.7, a second attacker's slam within ~0.5 s does damage only, with no new ragdoll or launch, and P3 gets up on the first slam's timer. 3.8, a slam in the wake window does damage only.
- If the 0.5 s switch can't be timed by hand, say so; it isn't a fail.

### T3 (P0): 4.4, max-range victim
- **How:** P1 as Cinderstreak, P3 at 65 studs in the phone Device Emulator, P1 fires Ember Shot (Check Kit A3).
- **Done check:** P3 sees the flash and number and hears the hit, and the damage matches close range (4 per bolt).

### T4 (P0): Phase 5 device sizes on v38
- **Why:** 5.1 and 5.2 failed on v32 (568×320). CRD's `release-fixes-r1` targeted them, but the v38 pretest was PC only, so nobody has looked at v38 on a phone size.
- **How:** Device Emulator at 568×320, the Samsung A06 (706×339) and a tablet.
- **Done check:** 5.1, all heroes reachable in the picker, PLAY doesn't cover the stats, the blurb isn't cut off. 5.2, nothing covers your own hero, and every touch button is ≥ 44 px. Note 5.4 (gamepad) and 5.5 (aim help) while there; both are P2.

### T5 (P0): Phase 1 tutorial with a fresh flag
- **Why:** the pretest account already had `Save_TutorialDone = true`, so 1.1–1.3 and 1.7 weren't seen on v38. F1 touches tutorial step 1.
- **How:** replay the tutorial from Settings (or test with an account that has never finished it), on PC and at 568×320.
- **Done check:** the 1.1, 1.2, 1.3 and 1.7 pass lines in the script. After F1 lands, the 4/4 hits step works even after a knockback.

### T6 (P2): Phase 4 culling 4.1–4.3
- **Done check:** effects up close (4.1), no effects for a fight ~200 studs away on PC / 150 on phone (4.2), hits still heard with the camera turned away at 20 studs (4.3).

### T7 (P2): 3.2, 3.3 and 3.5
- 3.2 dash distances were already measured on v38 by CRD (18.0–18.3 forward), so just confirm the feel. 3.3 perfect block needs P2 to attack. 3.5 camera after a KO needs a real KO, since `Humanoid.Health = 0` doesn't KO a fighter.

---
## R279 Shop items (P1)
All three were fixed **in source** after a1a060d, and v38 has the fixes. What's missing is anyone looking at the rendered screen. Nothing is on sale in v38 (every pass id is 0), so these aren't launch blockers for a free launch, but they're the first thing a player sees in the Shop. Run them in Play on PC, the A06 (706×339) and a portrait phone (e.g. 360×719). Check Kit A4 has the step-by-step clicks. Save the screenshots to `Screenshots/r279-v38/`.

### S1: price-chip overflow
- **Where:** `src/client/UI/Shop.luau` lines 146–178 build the row, chip and button. The layout comes from `HudLayout.shopPassRow` (`src/shared/Logic/HudLayout.luau` line 553), which stacks the row below `PASS_ROW_WIDE`, and `HudLayout.priceChip` (line 504, chip 84–112 px wide, text 18 → 11). Codex's a1a060d finding (button ~6 px wide in portrait) was the old `UDim2.new(0.36, -100, …)` size, which v38 no longer uses. Unit test: `tests/R307ShopPrice.spec.luau`.
- **Done check:** in every size, "NOT ON SALE YET" and "OWNED" fit on one line inside their chip. In portrait the row is stacked and the button is ≥ 44 px wide. CRD only: inject `R$ 1,000,000` and confirm it fits (v27g: 112 px, one line).

### S2: the 3 picker labels that failed AA
- **Where:** `src/client/UI/CharacterSelect.luau`: the tagline (line 219, text set at 369), NOW PLAYING (line 392), and the hero card names (HEXCHARGE). The layout comes from `HudLayout.pickerDetail` (around line 554). Unit tests: `tests/R307Contrast.spec.luau` and `tests/R295Contrast.spec.luau` check the colours, not the drawn screen.
- **Done check:** a screenshot of each on PC and the A06, measured as drawn at ≥ 4.5:1 (v27g measured 12.91, 11.23 and 10.52). At 706×339 NOW PLAYING doesn't overlap the stat bars, and PLAY doesn't cover RANGE or SPEED.

### S3: pressed-state captures
- **Where:** the Shop choice chips (`Shop.luau` line 210–230, `HudLayout.SHOP_CHOICE` 50 px tall since r309-polish so the 0.94 press fits above `MIN_TOUCH`). Unit test: `tests/R309Polish.spec.luau`.
- **Done check:** with the chip fully on screen, one idle and one pressed screenshot of the same chip. Pressed is visibly smaller (about 0.94) and still ≥ 44 px tall on phones. Releasing shows "not on sale yet" and **no** purchase window (if one opens, press Cancel and mark it 🔴).

---
## D1 (P1): reword 3.6 for v38
3.6 in the Release Test Script says "as Tenfold, M1 ×3 → Rising Cyclone → jump → M1". Tenfold isn't playable on v38. The downslam (jump, then M1 in the air) is the same for every hero, so the step works with any starter: "as Rubblefist, M1 ×3 → jump → M1 (the slam) on P3". Add it as a dated addition at the end of the script, the way Codex did for 4.4. Claude can write it if CRD prefers.

## Not on this list
- Merges that are waiting on a go (Y3 `c53d44e`, `readonly-notice`): see [[Roblox/Research/Claude - v38 Launch Readiness 2026-10-24|v38 Launch Readiness]].
- Human-only checks (real-phone FPS, live 2-account S7, 6.3, F1–F12 sweep): Check Kit Part B.
- The Kids/Select fee is Lead Dev's or Owner's call.

Draft only. No code edited, Studio not used, nothing saved, published, uploaded or merged.
