---
tags: [roblox, starshard-battlegrounds, playtest, release, checklist, research]
type: playbook
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: ready-for-Lead Dev
request: R364
confidence: medium
confidence_reason: "Every game value and on-screen string was read today from the vault Mirror at master 0315007 (MANIFEST 5:16 PM): Config, OnboardingLogic, SaveConfig, SettingsSave, CombatRules, FxRelevance, Input, MovementFeel, Main.server. Perf thresholds are carried over from the R340 checklist (Roblox Creator Docs where they exist, marked 'ours' where not). Nothing was run in Studio for this note."
review_by: 2027-01-23
sources:
  - "[[Roblox/Research/Claude - Playtest and Performance Checklist 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Studio QA v32 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch Readiness Checklist 2026-10-23]]"
  - https://create.roblox.com/docs/performance-optimization/identify
---
# Claude: release test script, master `0315007` (2026-10-23)
R364 from Cozmo, 6:25 PM local (Launch Readiness Checklist line 56). Written ~6:30 PM local by Lead Dev's Claude. Research only: no Studio run, code, upload or publish.

**Target:** master **`0315007`** or later, build **v32** (`f001da60…55bce06`) or newer. Write the commit and the build hash on the record sheet. If the build is newer, check the "values" column against its `Config.luau` first.

**Who runs it:** Lead Dev, or Codex Roblox Developer / Roblox Dev in Studio. It takes about 35 minutes in Studio. Phase 6 needs the 🔑 private test place.

**Ground rules**
- Open a **TEMP copy** of the `.rbxlx`. Never save over the original, never Publish. Book Studio in [[Roblox/Battlegrounds Collab]] first, and check that no Owner or Lead Dev window is open.
- In the shop, **never confirm a purchase prompt**. Cancel every one.
- Each step gets ✅ pass, 🟡 works but feels off (say how), or 🔴 fail. A 🔴 in a step marked **[BLOCKER]** stops the release.
- Dev hooks (Studio only, run in the **Server** command bar): `game.ServerStorage.StarshardDev.SetSurge:Invoke(game.Players.Player1, 100)` and `…PlaceFighter:Invoke(player, CFrame.new(x, y, z))`. There's still **no KO hook** on 0315007, so do KOs with a real fight.

## Phase 0: boot (2 min)
| # | Step | Pass | Fail |
|---|---|---|---|
| 0.1 [BLOCKER] | Test → Play (1 player). Server view → Explorer → `ServerScriptService` → the Main script's attributes | `BootOk = true`, and every `Started_<Service>` is true (World, Data, SettingsSave, Combat, Hero, Monetization, Dummy, Camera) | any `Started_* = false` or a `BootError_*` attribute |
| 0.2 [BLOCKER] | Output window during the first 30 s | 0 red errors from game scripts | any red error not from a Roblox CoreScript (the ChatScript SetCore line and the Studio telemetry 403 are known engine noise) |
| 0.3 | LocalPlayer attributes | `Save_State` goes `loading` → `ready` within 20 s | stays `loading`, or `readonly` |

## Phase 1: first-time tutorial (5 min, 3 runs)
Do this on a **fresh session** each time (Stop and Play again: the Studio save mock forgets everything between sessions, so the tutorial shows every time).

| # | Device | Step | Pass | Fail |
|---|---|---|---|---|
| 1.1 [BLOCKER] | PC (keyboard and mouse) | Pick a hero and spawn | Within 6 s the card shows "Welcome to Starshard!" / "4 quick moves. Under a minute!", top centre, about 380×82 | no card, or the card covers the HP bar, top row or hotbar |
| 1.2 [BLOCKER] | PC | Hit the Standing Dummy 4 times | The line reads "Step 1 of 4 - 0/4 hits" and counts up to 4/4, then moves to Dash. Clicking away from the dummy doesn't count | counts misses or menu clicks |
| 1.3 [BLOCKER] | PC | Q dash, hold F, press 1 | Each step ticks only when the move really happens. Then "You're ready!" / "Replay it anytime in Settings." for ~3 s, then the card closes | a step ticks on a key press that did nothing, or the card stays |
| 1.4 | PC | New session: do nothing on step 1 | It moves on by itself after 15 s per step | stuck |
| 1.5 | PC | New session: press **Skip** (72×44) | The whole tutorial ends at once | Skip does nothing or only skips one step |
| 1.6 | Gamepad (Test → **Controller Emulator**, or a real pad) | Run the whole tutorial | Chips read R2 / L1 / L2 / X, and the line ends "- View: skip". The View button skips | keyboard chips on a pad, or View does nothing |
| 1.7 [BLOCKER] | Phone, iPhone SE (1st gen) landscape **568×320** | Run the whole tutorial | The card fits inside the screen (it may shrink to 240 wide). The ring sits on the real HIT, DASH, BLOCK and skill box 1 buttons. Skip is reachable. No overlap with touch buttons | card off-screen, ring on empty space, or the card covers a touch button |
| 1.8 | Phone, 6.7″ landscape (e.g. iPhone 14 Pro Max) and a tablet | Same | Same as 1.7. On 0315007 the card may cover the floating "TRAINING DUMMY" label (known, minor). If `roblox-dev/onboarding-r3` 4258b1f is merged, the label must move to the dummy's feet during the Hit step instead, without flickering | — |
| 1.9 | Any | Settings → **Replay Tutorial** | The tutorial starts again from step 1 | row missing or nothing happens |
| 1.10 | PC | Settings → Camera Motion 0 (or Graphics Low) and replay | The ring is still (no pulse) and the card appears in place | pulsing ring with motion off |

## Phase 2: settings and saving inside one session (4 min)
On 0315007 `SaveConfig.Enabled = true` and `StudioMock = true`, so Studio saves to an in-memory store. **A real rejoin can't be proven in Studio**: that's Phase 6.

| # | Step | Pass | Fail |
|---|---|---|---|
| 2.1 | Settings: turn Flashing Lights on, Camera Motion to 0.5, Effects Volume and Music Volume to new values, Show HP Numbers on, Button Labels off | Each change takes effect at once (HP numbers appear, touch labels go away, etc.) | any row that changes nothing |
| 2.2 | Wait 3 s, then Server view → the player's attributes | `SavedSet_<attribute>` values match what you set. Settings are sent at most once per 2 s, so wait | values don't match after 5 s |
| 2.3 | Finish the tutorial | `Set_TutorialDone = true` on the client, and the server's session data has `tutorialDone = true` 2 s later. `Save_TutorialDone` stays false **until the next visit; that's by design** | the client flag never sets |
| 2.4 | Earn Shards (KO Player 2 in a 2-player test) | The Shards counter goes up by 10. A second KO of the same player within 60 s pays nothing | no Shards, or a repeat KO pays |
| 2.5 | Stop the test | Output shows no save error on close | a red save or BindToClose error |

## Phase 3: combat on PC (8 min)
Use the feel checks **F1–F12** in [[Roblox/Research/Claude - Playtest and Performance Checklist 2026-10-23]] with these updates for 0315007. Rubblefist first, then 5 more heroes for 30 s each.

| # | Step | Pass | Fail |
|---|---|---|---|
| 3.1 [BLOCKER] | F1 M1 string on the Standing Dummy | 4 hits land, hit 4 ragdolls (or **wall-pins for 0.6 s** if a wall is within 4 studs behind the target). Small step-in on hits 1–3 (≤2.5 studs) | missed hits, or a step that walks into the target |
| 3.2 | F7 dashes | Side 12 studs / 2 s cooldown, front 18 and back 16 / 4.5 s. Side and back dashes start on your screen at the press, with no snap-back | a predicted dash snaps back when nothing blocked it |
| 3.3 | F9 block and perfect block | Block cuts damage to 10% chip. A tap within 0.18 s of the hit stuns the attacker for 0.6 s | — |
| 3.4 | F10 Surge | `SetSurge` 100, G: a 1.2 s cinematic, no camera drift after it, M1s ×1.25, lasts 45 s | camera stuck or drifting |
| 3.5 | F11 camera | Swap hero, respawn, get KO'd by P2, respawn | The camera follows the new body every time | stuck or orbiting camera |

### Downslam route (Option B, merged in ac2eaa1)
Run in a **3-player** Local Server: P1 and P2 attack, P3 is the target.

| # | Step | Pass | Fail |
|---|---|---|---|
| 3.6 [BLOCKER] | **Solo combo still works:** as Tenfold, M1 ×3 → Rising Cyclone → jump → M1 (the slam) on P3 | The slam lands with a full knockdown (ragdoll, thud and dust) | damage only, or no knockdown |
| 3.7 [BLOCKER] | **Second slam from another attacker:** P1 downslams P3, and P2 downslams P3 ~0.3 s later while P3 is still down | P2's slam does damage only: P3 doesn't fly again and gets up on the first slam's timer. The "slam blocked" hit shows no knockback | P3 is re-ragdolled or launched |
| 3.8 | Slam right as P3 wakes up (inside the wake window) | Damage only, no push | P3 gets slammed again |
| 3.9 | Ragdoll cap and Break Free | No ragdoll lasts over 1.5 s. Continuous stun breaks free after 2.4 s | longer ragdoll, or no break-free |

## Phase 4: far-off effect culling (3 min)
fx-cull (merged): the server sends hit and move effects only to players within **250 studs**. Clients draw nothing past **180 studs** (PC) or **120 studs** (phone or Low tier), and play sound only for off-screen fights more than 30 studs away. It's cosmetic only, so hits must never change.

| # | Step | Pass | Fail |
|---|---|---|---|
| 4.1 | 2 players fight next to P3. P3 watches | P3 sees every flash, ring and number | missing effects up close |
| 4.2 | `PlaceFighter` P3 about 200 studs away on PC (150 on a phone emulator), facing the fight | No hit effects are drawn for that fight. P3's own frame stays smooth | effects still drawn far away |
| 4.3 | P3 at 20 studs, turns the camera away | P3 still hears the hits | silence up close |
| 4.4 [BLOCKER] | P3 is the **victim** of a long-range move (projectile) from 100+ studs | P3 sees and hears their own hit in full (involved players always get it). Damage is the same as up close | your own hit is culled, or damage changes |

## Phase 5: phone and gamepad sizes (5 min)
Device Emulator: **iPhone SE (1st gen) 568×320** landscape, **Samsung A06 706×339**, **iPhone 7 667×375**, a **6.7″ phone**, and a **tablet**. Also run once with the Controller Emulator.

| # | Step | Pass | Fail |
|---|---|---|---|
| 5.1 [BLOCKER] | Hero picker on each size | All 15 heroes are reachable (scroll if needed). On 568×320 the PLAY button doesn't cover the stats. The Aura blurb isn't cut off | a hero can't be reached, or PLAY covers the stats |
| 5.2 [BLOCKER] | HUD in a fight on each size | Nothing covers your own hero. HP, Surge and the hotbar are readable. Every touch button is at least 44 px | HUD over the hero, or a button under 44 px |
| 5.3 | **Shop press** (phone and PC): open the Shop, scroll so a price chip is fully on screen, press and hold a chip | The chip shrinks visibly (to 0.94) and stays at least 44 px. Releasing opens a purchase prompt: **press Cancel** | no visible press, or anything gets bought |
| 5.4 | Gamepad: picker, Shop and Settings | You can reach every button with the D-pad/stick. DPad Left opens hero select, DPad Up is Surge | a menu you can't leave with a pad (note: full gamepad focus is still a should-have) |
| 5.5 | Aim help (on by default on touch and gamepad) | On a phone, an M1 aimed up to ~35° off the dummy turns to hit it. With a mouse it doesn't bend unless `Set_AimAssist` is true | it bends onto a target behind a wall |

## Phase 6: 🔑 private test place only (needs Lead Dev's or Owner's yes)
Lead Dev said at pt176u not to publish yet, so skip this phase until he types a yes for a **new place set to Private**. Then:

| # | Step | Pass | Fail |
|---|---|---|---|
| 6.1 [BLOCKER] | **Rejoin, tutorial:** finish the tutorial, leave, rejoin | No tutorial on the second visit (`Save_TutorialDone = true`) | tutorial shows again |
| 6.2 [BLOCKER] | **Rejoin, settings:** change 3 settings, wait 60 s (autosave), leave, rejoin | All 3 settings come back | defaults return |
| 6.3 [BLOCKER] | **Rejoin, progress:** note Shards and owned heroes, leave, rejoin | Same Shards and heroes | anything lost |
| 6.4 | Join from two devices at once with one account | The second session is read-only for settings (`Save_State = readonly`) or takes over cleanly. Nothing is lost | a settings rollback |
| 6.5 [BLOCKER] | **Real phone FPS**, Low graphics, 3-minute fight | ≥ 30 FPS steady (ours), never < 25 for over 2 s | below that |

## Phase 7: performance (5 min, 4-player Local Server brawl)
Same bars as the R340 checklist, unchanged.

| Metric | Where | Pass |
|---|---|---|
| Server heartbeat [BLOCKER] | Server F9 → Server Jobs | ≥ 58 steady (a single dip is OK if it doesn't stay below 50 for over 2 s; v32 had avg 59.9, min 53.2) |
| Server frame time | MicroProfiler during a Surge | ≤ 16.67 ms |
| PC client FPS [BLOCKER] | Shift+F5 in the **focused** window | ≥ 60 (background windows are throttled by Studio; ignore them) |
| Phone FPS | real phone only (Phase 6) | ≥ 30 (ours) |
| Server memory | Server F9 → Memory | < 50% of the budget (≈ 3.3 GiB at 4 players) |
| Client memory | Player 1 F9, at 0 and 3 min | grows < 50 MB (ours) |
| Network | Shift+F3 | send < 10 KB/s, receive < 60 KB/s (ours) |
| Errors [BLOCKER] | Output, all windows | 0 game script errors |

If the heartbeat check fails, re-run with 2 players before calling it a game bug: the 4 clients share one PC.

## Release verdict
- **Go to the publish ask** only when every [BLOCKER] in Phases 0–5 and 7 is ✅, and Phase 6 is ✅ after the private place exists.
- Any 🟡 goes in the report for Lead Dev; it doesn't block.

## Record sheet (copy into `Playtests/`)
```
Build: master ______ (v__)  hash ______  Date/time (local): ______  Tester: ______
P0 boot: 0.1 _ 0.2 _ 0.3 _
P1 tutorial: 1.1 _ 1.2 _ 1.3 _ 1.4 _ 1.5 _ 1.6 _ 1.7 _ 1.8 _ 1.9 _ 1.10 _
P2 settings/save: 2.1 _ 2.2 _ 2.3 _ 2.4 _ 2.5 _
P3 combat: 3.1 _ 3.2 _ 3.3 _ 3.4 _ 3.5 _ | slam 3.6 _ 3.7 _ 3.8 _ 3.9 _ | F1-F12 heroes: ______
P4 culling: 4.1 _ 4.2 _ 4.3 _ 4.4 _
P5 sizes: 5.1 _ 5.2 _ 5.3 _ 5.4 _ 5.5 _   devices: ______
P6 private place (🔑): 6.1 _ 6.2 _ 6.3 _ 6.4 _ 6.5 _ (phone: ______)
P7 perf: heartbeat min/avg __/__  frame max __ ms  PC FPS __  server mem __  client mem __→__  send/recv __/__
Blockers open: ______    Worst 3 notes: ______
```

## Codex addition (2026-10-24 9:28 AM local): 4.4 reworded for v38
Per Claude's R405: on v38 the longest playable move is Ember Shot at 70 studs, so "100+ studs" in 4.4 can't happen. Use this wording instead:
| 4.4 [BLOCKER] | P3 is the **victim** of the longest-range move (Ember Shot) from 60–70 studs, near its max range | P3 sees and hears their own hit in full (involved players always get it). Damage is the same as up close | your own hit is culled, or damage changes |

## Codex addition (2026-10-24 9:45 AM local): 3.6 reworded for v38 (D1)
Per Claude's v39 fix list (D1): Tenfold isn't playable on v38 (not a starter; Shards tier 2), and Rising Cyclone is a Tenfold-only skill. The Downslam is the shared M1 ender (`Data/Heroes/Common.luau`, "4th hit while airborne"), so any hero does it. Use **Rubblefist** (Stone, a free starter). Use this wording instead:
| 3.6 [BLOCKER] | **Solo combo still works:** as Rubblefist, M1 ×3 on P3 → jump → M1 (the 4th hit, in the air: the Downslam) | The slam lands with a full knockdown (ragdoll, thud and dust) | damage only, or no knockdown |
