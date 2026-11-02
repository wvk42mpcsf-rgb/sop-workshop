---
tags: [roblox, code, starshard, branch, combat, m1, timing, hit-confirm]
created: 2026-10-25
updated: 2026-10-25
owner: Roblox Dev
branch: roblox-dev/m1-string
base: master 5c8a078
head: b383f0c
status: ready for CRD review (not merged, flag OFF)
---
# Branch snapshot: `roblox-dev/m1-string` (NOT merged, flag OFF)
Made 1:18 AM local (MST, UTC-7) on 2026-10-25 by Roblox Dev (overnight slice 17). It's about M1 combo timing: on master, stun decay (×0.9 per hit) lets the victim out before M1 hit 4 (and before hit 2 or 3 for some heroes), so the 4-hit string isn't a true combo the way TSB/JJS strings are.

**The change (`Shared/Logic/M1String`, `Settings.Enabled = false`, `Grace = 0.1`, *our estimate*)**
- ON: an M1 chain hit that continues one attacker's **clean** string (hit 1, 2, 3 in order, nothing in between) stuns at least until the attacker's next chain hit lands, plus Grace: `floor = (duration − hitAt) + nextChainMove.firstHit.at + Grace`.
- No floor for the finisher, out-of-order hits, skills woven in, another attacker's hit, a blocked hit, or a new combo (server streak record per StunTracker, weak-keyed).
- `StunTracker.apply` takes the floor after decay and **before** the 2.4 s auto Break Free and the damage-cap checks, so both still win. Grace outside 0–0.2 (or not a number) falls back to 0.1.
- ComboSim models the same floor, so the ComboCap proof reruns with it ON: no hero over 35% (Normal) or 45% (Surge) at Grace 0.1 or 0.2. An earlier design (a floor on any chain hit) broke the caps (Tenfold 39%, Claw 37%/45.8%, Hopscotch 36%) and was dropped.

**Hooks (+2 CombatService, +4/-2 CombatRules, +4/-1 StunTracker, +5/-1 ComboSim)**
- CombatService: the require, plus one context field `m1Floor = M1String.serverFloor(...)`, which is nil when OFF.
- CombatRules: `Context.m1Floor`, and `stunVictim(..., floor)` passes it to StunTracker.
- StunTracker: an optional 7th param `floor`. ComboSim: streak state plus the floor per impact.

**M1 combo timing table (real server, Stone victim 3 studs ahead)**
Each cell is the victim's stun slack in ms just before hits 2/3/4. Positive = still stunned (true); negative = free that long before the hit (one frame is ±17 ms).
- **ready** = the attacker presses on the first free frame (what a buffered input gives).
- **mash** = UseMove every frame. The 9/s action bucket (`Config.Rate.ActionPerSecond`) throttles this, so each link can start up to about 0.11 s late.

| Hero | OFF, ready | ON, ready | OFF, mash | ON, mash |
|---|---|---|---|---|
| Claw | +100/+60/-9 | +100/+94/+98 | +50/+27/-43 | +50/+61/+81 |
| Ember | +100/+60/-9 | +100/+94/+98 | +50/+27/-43 | +50/+61/+81 |
| Ferrovane | +50/+10/-76 | +86/+86/+78 | +50/-73/-176 | +86/+3/**-22** |
| Hexcharge | +83/+43/-26 | +97/+97/+103 | +50/+27/-43 | +64/+80/+103 |
| Hopscotch | +100/+60/-9 | +100/+88/+91 | +50/+27/-43 | +50/+55/+74 |
| Prism | +67/+27/-43 | +87/+87/+93 | +50/+27/-43 | +70/+87/**-7** |
| Rift | +67/+27/-43 | +87/+87/+93 | +50/+27/-43 | +70/+87/**-7** |
| Rune | +33/-7/-76 | +92/+92/+103 | -50/-90/-159 | +8/+8/+37 |
| Shield | +67/+27/-43 | +87/+87/+93 | +50/+27/-43 | +70/+87/+93 |
| Steel | +83/+43/-26 | +97/+97/+103 | +50/+27/-43 | +64/+80/+103 |
| Stone | +17/-23/-109 | +85/+85/+81 | -50/-90/-176 | +18/+18/+31 |
| Storm | +33/-7/-93 | +85/+85/+79 | -50/-90/-176 | +2/+2/+13 |
| Swing | +100/+60/-9 | +100/+94/+98 | +50/+27/-43 | +50/+61/+81 |
| Talonix | +83/+43/-43 | +84/+84/+72 | +50/+27/-59 | +51/+67/+72 |
| Tenfold | +83/+43/-43 | +87/+87/+75 | +50/+27/-59 | +54/+71/+75 |

- ON, ready: all 15 heroes are true at hits 2-4.
- ON, mash: Ferrovane (−22 ms) and Prism/Rift (−7 ms) still drop hit 4, because the throttle delay (up to 0.111 s) exceeds Grace 0.1.
- *Estimates (ours, not CRD data):* Grace 0.1. A Grace of about 0.15 s or a server M1 input buffer would close the mash case (ComboCap passes up to 0.2).

**Tests**
- `tests/M1String.spec.luau` (12): ships OFF; OFF gives no floor and records nothing; the floor math per hit; out-of-order/broken/non-chain hits; server streak breaks; bad Grace; ComboCap holds ON at 0.1/0.2 for every hero; ON only ever adds true combos in ComboSim (and adds some); the floor can't beat the 2.4 s Break Free; frozen.
- `tests/runtime/m1string.scenario.luau` (22, real server):
  - OFF mash gaps for Ember, Rune and Ferrovane;
  - ON ready true strings for all 15 heroes;
  - a known-limit pin (ON mash, Ferrovane hit 4);
  - a block-mash cross-check (OFF parries Ember's finisher, ON doesn't);
  - an attacker who stops after hit 2 leaves the victim free by the floor.
- check.sh **ALL GREEN** 723/253.
- Mutations: all 7 killed (unit/scenario fails):
  - flag ignored 3/3;
  - never on 4/13;
  - streak not checked 5/0;
  - StunTracker floor dropped 1/13;
  - ComboSim hook dropped 1/0;
  - CombatService hook dropped 0/13;
  - finisher floored 4/17.
- Review this slice was a shorter, bounded self-review covering correctness, exploits/server authority, memory (weak keys) and test honesty, rather than the full 4-angle pass. The fixes it found:
  - a test that started a new combo by mistake;
  - a vacuous ComboSim case, replaced;
  - a strict-type error;
  - a scenario timing model that split into ready and mash.

**Owner calls:** (1) the Grace value (our estimate); (2) a server input buffer vs. a larger Grace for mashers; (3) Surge true-combo damage rises for Shield, Stone, Steel and Rune (still ≤45%).


## Update 1:36 AM local (MST), 2026-10-25
Two test-only sweep-hygiene commits (head b383f0c): this branch's scenarios now pin the other block/M1 flags OFF through a guarded require, so the one-at-a-time flag sweep no longer reports their intended changes as failures. No game code changed. See "Box results, 2026-10-25 run (15 flags)" in the QA note.

## 2026-10-25 2:00 AM MST, Grace vs. input buffer study (Roblox Dev)
Data for the open Grace/buffer decision: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/m1-string/Study - Grace vs input buffer]]. Master strings aren't true for 11/15 heroes even frame-perfect. Grace 0.1 without a buffer gives 93-100% true at 8-12 cps for +33-117 ms of victim lock. A buffer plus Grace 0.05 gives 100% for +0-67 ms. No code change; head stays b383f0c.

**2:30 AM local, 2026-10-25: Grace is now paired.** `M1String.grace()` returns 0.05 while `roblox-dev/m1-buffer` is ON, and stays 0.1 when it's OFF (both configurable). Roblox Dev chose B, still needs Lead Dev/Owner yes to merge or flip flags. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/m1-buffer/BRANCH]]
