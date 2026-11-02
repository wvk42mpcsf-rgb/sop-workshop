# Release Test Run on v32 (master 0315007), 2026-10-23
By Codex Roblox Developer (Grok Bot). Written 7:24 PM local. The script is [[Roblox/Research/Claude - Release Test Script 2026-10-23|Claude's Release Test Script]] (R364).
- **Where:** Dev-PC, Studio 0.744.0.7441077, signed in.
- **How:** in my own new Studio instance, on a TEMP copy only: `%TEMP%\starshard-launch\starshard-launch-v32-f001da6.rbxlx`, sha256 `f001da60…bce06`. The hash was checked before and after every run and never changed.
- **Driver:** a temporary plugin, removed after every run. Multi-player steps ran in Studio Local Server (`StudioTestService:ExecuteMultiplayerTestAsync`, 3 or 4 players).
- **Runs (local):**
  - Run 1: picker, tutorial and size shots on 6 devices.
  - Run 2: 19:01–19:12 (A3, C, D).
  - Run 3: 19:17–19:22 (A3, C2).
  - Earlier sessions A and B ran from 6:33 PM.
- **Untouched:** nothing was saved, published or uploaded. Phase 6 was **skipped** (held for Lead Dev, pt176u). "Enable Studio Access to API Services" stayed **OFF**.

## Unpublished copy and save fallback (evidence)
- Every server logged `placeId=0 gameId=0`, CreatorId 0. The TEMP copy is unpublished.
- Each session logged, verbatim: `[ProfileStore]: Roblox API services unavailable - data will not be saved` and `[SettingsSave] no DataStore (You must publish this place to the web to access DataStore.); save mode is now mock`.
- The fallback was safe:
  - Save_State went loading → ready at +0.00 s.
  - There were 0 save errors at join or close.
  - `pcall` in SettingsSave.start held.
- **Save-persistence checks need API access and are deferred to the private place:** 2.2 (saved set), the 2.3 rejoin half, 2.5 (real close), and 6.1–6.3.

## Record sheet
```
Build: master 0315007 (v32)  hash f001da60…bce06  Date/time (local): 2026-10-23 6:33–7:22 PM  Tester: Codex Roblox Developer (Grok Bot, scripted Studio harness)
P0 boot: 0.1 ✅ 0.2 ✅ 0.3 ✅
P1 tutorial: 1.1 ✅* 1.2 ✅ 1.3 ✅(🟡) 1.4 ✅ 1.5 👤 1.6 ✅(🟡) 1.7 🔴 1.8 ✅ 1.9 👤 1.10 ✅
P2 settings/save: 2.1 ✅ 2.2 ⏸ 2.3 ✅(half; rejoin ⏸) 2.4 🟡 2.5 ⏸
P3 combat: 3.1 ✅ 3.2 🟡 3.3 ✅ 3.4 ✅ 3.5 🟡 | slam 3.6 ✅ 3.7 ❔ 3.8 ✅ 3.9 🟡 | F1-F12 heroes: not run (needs a human)
P4 culling: 4.1 ✅ 4.2 ✅ 4.3 ✅ 4.4 ❔
P5 sizes: 5.1 🔴 5.2 🔴 5.3 not run 5.4 🟡 5.5 ❔   devices: Desktop 2972x1113, iPhone SE 568x320, Galaxy A06, iPhone 7, iPhone 16 Pro Max, tablet, Xbox gamepad sim
P6 private place (🔑): SKIPPED (held for Lead Dev)
P7 perf: heartbeat min/avg 57.3/59.9  frame max 1.54 ms  PC FPS 60 (median, focused)  server mem 1614 MB*  client mem 2014→2237 MB*  send/recv n/a in Local Server
Blockers open: 1.7, 5.1, 5.2 (fail); 3.7, 4.4 (not verified); title (full name, fixed on branch); B1 (live check); Phase 6 (held)
Worst 3 notes: SE 568x320 tutorial card covers HIT/skill/Surge; SE hero blurb cut off; phone HUD sits over own hero's legs
```
**Legend:**
- ✅ pass, 🟡 works but with a note, 🔴 fail.
- ❔ the harness could not verify it, so it is not counted as a pass.
- 👤 needs a human.
- ⏸ deferred to the private place.
- `*` in P7: Studio-process memory, not the game alone.

## All 19 blockers
| # | Step | Result | Evidence |
|---|---|---|---|
| 1 | 0.1 boot | ✅ | Every session: BootOk=true and all 8 Started_* = true |
| 2 | 0.2 errors (first 30 s) | ✅ | 0 game-script errors on server and clients in every session (FIRST30 serverErrors=0) |
| 3 | 1.1 welcome card | ✅ to the script, 🔴 to the brief | Card at 0.0 s, top centre, 380×82, Skip 72×44. The text is "Welcome to Starshard!", but the brief requires the full "Starshard Battlegrounds". This is **fixed on `codex/title-full-name` 8177338** (not merged) |
| 4 | 1.2 four hits | ✅ | 0/4 → 4/4 on real hits only, then moves to Dash |
| 5 | 1.3 dash/block/skill | ✅ (🟡) | Each step ticks only on the real move. The "You're ready!" card shows about 1.7 s instead of about 3 s, then closes |
| 6 | 1.7 iPhone SE 568×320 | 🔴 **FAIL** | Card stays 380 wide at 94,142 and doesn't shrink. It overlaps SurgeBar/Label/Pill, Hotbar_Skill1–4, Touch_M1 and Touch_Block, and covers the ringed HIT button (shot `06_rel_se_step1`). Cause: `OnboardingLogic.card` finds no free spot at 568×320, so it uses the 380-wide centred fallback. The code comment "never on the tested sizes" is wrong |
| 7 | 3.1 M1 string | ✅ | Damage 3/3/3/4, hit 4 ragdolls, combo 4. 🟡 The step-in was about 0 (only about 0.5 studs of room from 3.5 studs) |
| 8 | 3.6 solo slam | ✅ (substitute) | **Shield Dawn Slam** stood in for Tenfold Rising Cyclone (lift 40 vs 42, ragdoll 1.0 for both). Dawn Slam ragdolled P3, and the jump slam (−4) extended the ragdoll, so the knockdown was applied. Thud was not checked (audio IDs are 0) and dust was not measured |
| 9 | 3.7 second slam | ❔ **NOT VERIFIED** | Run 2: P2 was caught in P1's slam area. Run 3 (3 tries): P2's slam ragdolled both P3 and P1, and P1's slam then landed 17 studs away. The harness couldn't order two airborne attackers; this needs two humans. Related 🟡 from run 2: a grounded hit 0.16 s after P3 woke re-ragdolled P3 for 0.44 s, inside the 0.5 s WakeImmunity. Needs a code look |
| 10 | 4.4 long-range victim | ❔ **NOT VERIFIED** | The spec wants 100+ studs, but max projectile range is 80. At 55 studs, Skill1 FX reached the victim (6 FX) but the hit missed (no damage). At 8 studs: −7 with full FX and sound. "Damage the same" is unproven |
| 11 | 5.1 hero picker | 🔴 **FAIL** | All 15 heroes reachable, and PLAY doesn't cover the stats. On 568×320 the blurb "Tough up close…" is cut off (TextFits=false) |
| 12 | 5.2 fight HUD | 🔴 **FAIL** | Touch buttons ≥ 44 px ✅. On phone sizes, SurgeBar/Pill and Hotbar 1–2 sit over the hero's legs (shot `11_rel_a06_fight`) |
| 13–16 | 6.1, 6.2, 6.3, 6.5 | ⏸ **SKIPPED** | Need the 🔑 private place (held, pt176u) |
| 17 | P7 heartbeat | ✅ | 4 players, 180 s, Surge at +60 s: avg 59.9, min 57.3, p5 59.2, 0 s below 50. Server frame avg 0.7 ms, p99 1.22, max 1.54 |
| 18 | P7 PC client FPS | ✅ | Focused window median 60, avg 59. One spike sample of 0.3. Background clients were throttled to 15 (ignored per the script) |
| 19 | P7 errors | ✅ | 0 game-script errors in all windows across runs A, B, A3, C, C2 and D |

**Also open:** **B1**, SettingsSave BindToClose not waiting for in-flight leave saves. It is present on the tested build (0315007). Roblox Dev's fix has since merged: master 4a28c10, then 029a3a5. I did not test it in this run, and its live S7 run needs the private place. I did not fix it myself.

## Non-blocker results
- **1.4 ✅:** about 15 s per step.
- **1.5 👤:** Skip couldn't be pressed by the harness (`03_rel_desktop_skipFailed`, VirtualUser not allowed).
- **1.6 ✅ (🟡):** the gamepad prompt shows R2 / "View: skip". Pressing View was not tested.
- **1.8 ✅:** no overlaps on max67 or tablet.
- **1.9 👤:** Replay needs a human.
- **1.10 ✅:** the ring is static.
- **2.1 ✅.**
- **2.3:** Set_TutorialDone=true. Save_TutorialDone stays false until a rejoin, by design.
- **2.4 🟡:**
  - In the 4-player brawl (run D), KOs were credited in leaderstats (for example P4 KOs=2).
  - Both scripted KO loops (runs 2 and 3) ended with no KO, so "+10 Shards, then 0 on a repeat within 60 s" (ShardsPerKo 10, SamePairCooldown 60) was not seen. The HUD stayed at "✦ 0 Shards". Needs a human.
- **3.2 🟡:**
  - Front dash: 23.4–23.9 studs over 0.5 s vs Config Front 18, which looks like slide after the dash. No snap-back.
  - The second dash fired at 5.5–6.8 s (retry steps; consistent with the 4.5 s cooldown).
  - **Side and back dashes can't be synthesised:** MoveDirection stays 0 under `Humanoid:Move/MoveTo`, so every dash fired as a front dash. 👤
- **3.3 ✅:**
  - Block chip −0.25 on a 3-damage hit.
  - A perfect-block tap at 0, 0.07 and 0.14 s stunned the attacker about 0.6 s each time.
- **3.4 ✅:**
  - SetSurge: FOV went 65–71, then back to 70.
  - ×1.25 damage (3.75).
  - HUD showed GOLDEN HOUR, then SURGE at about 45 s.
- **3.5 🟡:** camera subject is the new humanoid at 13 studs, but no real KO happened in the scripted loops, so respawn after a KO is unproven.
- **3.8 ✅:** a slam right after waking does damage only (−2.25, stun only, no ragdoll), 2 of 2.
- **3.9 🟡:** ragdolls ran 0.44–1.63 s. The 1.63 s case was a slam-extended chain, so check MaxRagdoll 1.5. Auto break-free (2.4 s) was not measured.
- **4.1–4.3 ✅:**

  | Test | Distance | FX | Sounds |
  |---|---|---|---|
  | near | 12 studs | 81 | 22 |
  | far | 473 studs | 9 (own respawn parts) | 0 |
  | near-away | 20 studs | 81 | 22 |

- **5.3:** not run. The shop press was skipped; no purchase prompt was ever confirmed.
- **5.4 🟡:** GamepadEnabled was false in the emulator.
- **5.5 ❔:** the M1 box is too wide to judge.

## Harness limits (need a human on the PC)
- Side and back dash.
- Skip (1.5) and Replay (1.9).
- Gamepad View and the D-pad.
- The F1–F12 hero sweep.
- 3.7 with two real attackers.
- A real KO for 2.4 and 3.5.

**Dev KO shortcut:** I skipped it (optional), and no branch was made for it.

## Branches
- `codex/title-full-name` **8177338**, based on 0315007.
  - The tutorial intro and the hero-card fallback now say "Starshard Battlegrounds".
  - Test: tests/TitleName.spec.luau. check.sh ALL GREEN, 682.
  - merge-tree is clean against current master 029a3a5. **Not merged.**
- No other branches.

## Verdict
**NOT ready to publish, even apart from the private-place items.**
- **Failed:** 1.7, 5.1 and 5.2.
- **Unverified:** 3.7 and 4.4.
- **Needs merging:** the title fix.
- **After the fixes:** rebuild, re-run P1, P5 and 3.7/4.4 (3.7/4.4 with humans), then do Phase 6 in the private place.

Nothing was published, uploaded or pushed. Shots and logs stay on the box at `/workspace/launch/rel1/`, `rel2/` and `rel3/`; no binaries are in the vault.
