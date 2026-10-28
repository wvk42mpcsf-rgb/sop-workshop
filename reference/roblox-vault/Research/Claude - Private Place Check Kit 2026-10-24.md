---
tags: [roblox, starshard-battlegrounds, playtest, launch, compliance, checklist, for-lead-dev]
type: playbook
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]", "[[Agents/Cozmo]]"]
created: 2026-10-24
updated: 2026-10-24
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: for-Lead Dev
request: R401
confidence: medium
confidence_reason: "Game facts were read from the vault Mirror at master 5c8a078 (v38): Common/Ember hero data, CombatRules, FxRelevance, MonetizationService, Data/Monetization, CombatFx, Onboarding, Main.server dev hooks. Roblox menu paths and audience rules come from Roblox's own Creator Docs, read on 2026-10-24. The Kids/Select fee amount comes from a DevForum post, not the docs. Two in-app phone menu items (Performance Stats, Graphics Quality) weren't checked on a real phone and are marked as unverified."
review_by: 2026-11-07
sources:
  - "[[Roblox/Research/Claude - Release Test Script 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Release Test Run v35 2026-10-23]]"
  - "[[Roblox/Research/Claude - Save Safety Plan 2026-10-23]]"
  - "[[Roblox/Research/Claude - v38 Launch Readiness 2026-10-24]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23]]"
  - "[[Codex/Starshard R279 Fix Review a1a060d 2026-10-23]]"
  - https://create.roblox.com/docs/production/promotion/content-maturity
  - https://create.roblox.com/docs/production/publishing/kids-and-select
  - https://create.roblox.com/docs/production/publishing/publish-experiences-and-places
  - https://create.roblox.com/docs/projects/update-games
  - https://devforum.roblox.com/t/alternate-publishing-requirements-for-roblox-kids-and-select/4630944
---
# Private place check kit, v38 (2026-10-24)
> [!important] **Before any check can start (Lead Dev's step):** Studio on **Dev-PC** has to be signed in as **your own account ([removed])** with private place **80233446656820** open. That's already the case: CRD reopened it at 9:13 AM (Studio PID 35924, place version 3 = v38) and booked Studio for you. Agents never type passwords or sign-in codes for you.

Written ~9:20 AM local Sat 10/24 by Lead Dev's Claude (R401 plus the 9:22 add-on). It's the "how" for the people checks in [[Roblox/Research/Claude - v38 Launch Readiness 2026-10-24|v38 Launch Readiness]] (W2, W3, W12, W13 and section 1). Drafts and research only. Nothing was submitted, changed, published, uploaded or merged, and Studio wasn't touched.

## Ground rules (every check)
- **Never press Publish** and never save over a `.rbxlx`. If Studio asks "Save changes?" when you close, choose **Don't Save**.
- **If a purchase window ever opens, press Cancel.** Nothing is on sale in v38: every pass id is 0, so the Shop should only ever say "That item isn't on sale yet."
- Mark each step ✅ pass, 🟡 works but feels off (say how) or 🔴 fail. Write the results in the record sheet at the end and post it in [[Roblox/Battlegrounds Collab]].
- **Studio checks** (Part A) use Studio's test DataStores. **Live checks** (Part B) use the real Roblox app, because only a real server proves saving. Do A first.

---
# Part 1: the people checks

## Part A: in Studio on Dev-PC (about 30 min)

### A1. Short v38 re-run: Phases 0, 3 and 7 (CRD runs it, or Lead Dev)
v38 changed the dash code after the v35 run, so these three phases get re-run. Use the step tables in [[Roblox/Research/Claude - Release Test Script 2026-10-23|Release Test Script]]. Here's the short version:
1. **Phase 0, boot.** Top bar → **Test** → **Play**. Wait 30 s.
   - Pass: the **Output** window has 0 red lines from game scripts. The ChatScript SetCore line and a telemetry 403 are normal Roblox noise.
   - Pass: in the **Explorer**, under `ServerScriptService` → Main, the attributes show `BootOk = true`.
2. **Phase 3, combat.** Pick **Rubblefist**, walk to the Standing Dummy and click 4 times.
   - Pass: 4 hits land and the 4th knocks it down.
   - **Dash (new on v38):** **Q** forward should go about 18 studs (Studio A7 measured 18.0–18.3) and stop cleanly, with no slide after. Back dash is about 16. Tell CRD whether it *feels* right.
   - **Block:** the dummy doesn't attack, so test block (hold **F**) in A2, where P2 can hit you.
   - **Surge:** in the **Command Bar** (View → Command Bar, server side), run `game.ServerStorage.StarshardDev.SetSurge:Invoke(game.Players.[removed], 100)`, then press **G**. Pass: a short cinematic, then the camera goes back to normal with no drift.
3. **Phase 7, performance.** Test → Clients and Servers → **4 players** → **Start**. Fight in one window for 3 minutes.
   - Pass: Shift+F5 in the **focused** window reads ≥ 60 FPS.
   - Pass: the server window's **F9** → Server Jobs heartbeat stays ≥ 58 (one short dip is OK).
   - Pass: 0 red errors in any window.
4. Close every test window. If asked to save, choose **Don't Save**.

### A2. 3.7: second slam from another attacker (3-player Local Server, about 5 min)
**The Downslam is the same for every hero: jump, then click (M1) in the air.** So you don't need Tenfold (not playable in v38). Use any starter.
1. Test → Clients and Servers → **3 players** → **Start**. Three Player windows open (Player1, Player2, Player3), plus the Server window.
2. In each Player window, pick a hero. P1 and P2 both pick **Rubblefist**. P3 is the target and does nothing.
3. To line them up, go to the **Server** window and run these in its Command Bar:
   ```
   local d = game.ServerStorage.StarshardDev.PlaceFighter
   d:Invoke(game.Players.Player3, CFrame.new(0, 5, 0))
   d:Invoke(game.Players.Player1, CFrame.new(0, 5, 4))
   d:Invoke(game.Players.Player2, CFrame.new(4, 5, 0))
   ```
   If (0, 5, 0) lands inside a building, change both numbers the same way for all three (e.g. 20, 5, 20).
4. **P1:** jump (Space) and click in the air while above P3. P3 should fall over (ragdoll, thud and dust).
5. **Straight away (within ~0.5 s), switch to P2's window:** jump and click on P3 while P3 is still down.
   - ✅ Pass: P2's slam **only does damage** (HP drops by 4). P3 doesn't fly or bounce again and gets up on the **first** slam's timer (about 0.8 s after P1's hit). The P2 hit reads as a light hit, with no push.
   - 🔴 Fail: P3 is knocked down again, launched, or stays down longer.
6. Try once more, slamming right as P3 stands up (3.8). It should also be damage only.

Tip: switching windows fast is the hard part. If you can't make 0.5 s, ask Owner or someone else to drive P2 from the same PC, or tell CRD it couldn't be timed. Don't mark it a fail.

### A3. 4.4: long-range victim sees their own hit (same 3-player server)
⚠️ **The script's "100+ studs" can't happen on v38.** The longest move any playable hero has is **Cinderstreak's Ember Shot, range 70 studs** (`Data/Heroes/Ember.luau`). Only Steel and Tenfold reach 80, and neither is playable. The check is still worth doing, as "hit from as far away as possible, on a phone-sized window":
1. P1 picks **Cinderstreak**. P3 stays the target.
2. Server Command Bar: `d:Invoke(game.Players.Player3, CFrame.new(0, 5, 0))` and `d:Invoke(game.Players.Player1, CFrame.new(0, 5, 65))` (65 studs apart, facing along the same line).
3. In **P3's** window, turn on the phone view: **Test → Device** (the Device Emulator), pick a phone. Phones draw effects only up to 120 studs.
4. P1 fires **Ember Shot** at P3 (it's one of the number-key skills; the hotbar shows which).
   - ✅ Pass: in P3's window you see the hit flash and number and hear the hit. HP drops by the same amount as up close (4 per bolt, up to 3 bolts).
   - 🔴 Fail: the hit lands (HP drops) but P3 sees or hears nothing.
5. **@CRD:** please reword 4.4 in the script to "max range (≈ 65–70 studs), victim on a phone-tier client". The code always sends a fighter their own hit (`FxRelevance`: "involved always in"), so this also counts as the regression check.

### A4. R279 Shop re-fix acceptance (CRD's 9:12 add-on, about 10 min)
`a1a060d` passed source review, but nobody has looked at the real screen. Do it in **Play** (1 player) on 3 sizes: **PC**, **Test → Device → Samsung A06** (706×339 landscape) and a **portrait phone** (rotate in the emulator, e.g. 360×719).
1. **Price-chip overflow.** Open the **Shop** and scroll through every row.
   - ✅ Pass: every price or status label ("NOT ON SALE YET", "OWNED") fits inside its chip on one line, and nothing is cut off or spills out. In **portrait**, the name, blurb and chip stack instead of squeezing: the chip must still be at least 44 px wide (Codex's a1a060d finding was that the portrait chip came out ~6 px wide).
   - 🔴 Fail: text cut off ("NOT ON SA…"), overlapping text, or a chip too thin to tap.
   - CRD only: the long-price case (`R$ 1,000,000`) has to be injected by script. v27g's chip widened to 112 px and fit on one line. Re-check it on v38.
2. **Contrast on the 3 picker labels that failed AA.** Open the hero picker and look at: the hero **quote/tagline** (e.g. "Never quits…"), **NOW PLAYING**, and the **HEXCHARGE** card name.
   - ✅ Pass: all three read easily at arm's length on the A06 and PC. CRD: take a screenshot, measure as drawn and confirm each is ≥ 4.5:1. v27g measured 12.91, 11.23 and 10.52; `tests/R307Contrast.spec` covers the colours but not the drawn screen.
   - 🔴 Fail: any of them looks thin or greyed out against the dark panel.
   - Also check on phone: NOW PLAYING mustn't overlap the stat bars, and the PLAY button mustn't cover RANGE or SPEED (both were cosmetic MUST FIX on v27g at 706×339).
3. **Pressed-state captures.** Scroll so a Shop chip is **fully on screen** (v27g missed the press when the chip was off-screen). Press and **hold** the chip.
   - ✅ Pass: the chip visibly shrinks (to 0.94, so a 92×40 chip goes to about 86×38) and stays ≥ 44 px tall on phones. Releasing shows the "not on sale yet" notice and **no** purchase window. CRD: take one idle and one pressed screenshot of the same chip.
   - 🔴 Fail: no visible press (v27g showed 92×40 both idle and pressed), or a purchase window appears. If it does, press **Cancel**.
4. Save the screenshots to `Roblox/Battlegrounds/Starshard Battlegrounds/Screenshots/` in a new `r279-v38/` folder (CRD).

## Part B: live checks in the real Roblox app (about 25 min, needs a second person)
These use a **real server** on the private place, so they test the real save stores, which Studio can't.

### B0. Setup (Lead Dev's own steps; these are account and settings changes, so only you do them)
1. **A second account needs access.** Right now only you can join (the place is Private, "Only available to you and your collaborators"). Pick **one** of these:
   - Creator Hub → **Creations** → the experience → **Publish settings → Manage Audience → Manage access** → **Playtest** tab → add the second account → **Save Changes**; or
   - in Studio, **File → Invite early testers** (they must be your friend, max 10).
   Source: [Roblox docs, Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).
   - Don't turn on **Public**. Don't write the second account's name or details in the vault.
2. **Joining:** Creator Hub → the experience → **View on Roblox** (or your Roblox profile → Creations) → **Play**. Join from a **PC or phone in the Roblox app**, not Studio.
3. Both players should end up in the **same server**. With only 2 people on a private place they normally will. Pass: each sees the other in the player list (top right). If not, the second player joins from the first player's profile → **Join**.

### B1. 6.3: rejoin keeps progress (about 5 min)
Owned heroes can't change on v38 (only the 4 starters are playable and there's no unlock yet), so this checks **Shards and the leaderboard stats**.
1. Leave the **Training Grove** (KOs there don't count). Fight the second player until one of you gets a KO.
   - Pass: the winner's **Shards go up by 10**. A second KO of the same player within 60 s pays nothing.
2. Write down **Shards, KOs and Best Streak** for both players (Tab key or the top-right list).
3. Both players **Leave** (Roblox menu → Leave), wait 10 s, and rejoin.
   - ✅ Pass: exactly the same Shards, KOs and Best Streak, and the 4 starters still selectable.
   - 🔴 Fail: anything lower or reset to 0.

### B2. S7: live shutdown save with 2 accounts (about 5 min; the saving gate)
> [!note] Roblox's docs now call this **Restart Servers**, under **Configurations → Server management**. The old "Shut down all servers" wording in our notes means the same thing. Source: [Roblox docs, Update games](https://create.roblox.com/docs/projects/update-games).
1. Both accounts are in the same live server (B0.3).
2. Each player opens Settings and changes **one** setting, e.g. player 1 sets **Camera Motion** to 0.3 and player 2 turns on **Show HP Numbers**. Write down what each changed.
3. **Within 30 seconds of those changes**, Lead Dev (or Owner) does: Creator Hub → **Creations** → the experience → **Configurations → Server management** → tick the place → **Restart Servers**. In the **Confirm Server Restart** box:
   - **untick "Restart only servers with outdated versions"** (the server is already on v38, so leaving it ticked would skip it), and
   - **leave "Delay server restart" off**,
   - then click **Restart**.
4. Both players get disconnected. **Rejoin within 60 seconds.**
   - ✅ Pass: both changed settings are still set, the game is ready in under 3 s, with **no 20-second wait**, and settings changes after rejoining stick (change one more, leave and rejoin to be sure).
   - 🔴 Fail: a setting went back to default, a long wait on join, or later changes don't save (that would be read-only mode; v38 has no on-screen notice for it yet, since `readonly-notice` isn't merged).
5. Optional, for CRD: as the owner, **F9 → Server** log right after rejoin should show no red DataStore or save errors.

This is a test restart of the **private** place only. It isn't a publish and changes nothing on the page.

### B3. 6.5: real-phone FPS (about 5 min, Lead Dev alone is fine)
1. On your phone, open the Roblox app signed in as you and join the private place (B0.2).
2. **Low graphics:** Roblox menu (top-left Roblox logo) → **Settings** → **Graphics Mode: Manual** → **Graphics Quality** all the way down. 🟡 Unverified on a phone: names can differ slightly between app versions.
3. **Show FPS:** in the same Settings, turn **Performance Stats** on (a small FPS readout appears). 🟡 Also unverified on a phone. If you can't find it, record a screen video instead and post it, and CRD will read the frame rate from it.
4. Fight for **3 minutes** outside the Training Grove: against the second player if they're still on, or the dummies if not. Use dashes, skills and one Surge.
   - ✅ Pass: **≥ 30 FPS** most of the time, and never under 25 for more than 2 seconds.
   - 🔴 Fail: below that. Write down the phone model and where it dropped (Surge? lots of players?).

---
# Part 2: draft answers for the Maturity & Compliance questionnaire and the child gate
**Draft only. Lead Dev fills it in himself.** Path (Roblox docs): **Creator Hub → the experience → Publish settings → Content rating → Start**, then answer each page with **Save and Continue**, check the **Questionnaire Preview**, then Submit. Source: [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity). Roblox says inaccurate answers can lead to moderation, and **any later change to these answers means resubmitting.**

Why it matters: **without a completed questionnaire, nobody can play the game at all** (Roblox: "restricted from playability for all players").

## 2a. Answers, checked against what's actually in v38 (5c8a078)
| Area | Draft answer | What's in v38 | Confidence |
|---|---|---|---|
| Violence | **Repeated, mild** (unrealistic) | A fighting game: punches, knockbacks, ragdolls and energy blasts, all the time. A KO shows a "BONKED!" pop and a sparkle poof. No realistic weapons. "Occasional" (Minimal) would undersell a fighting game, so answer "repeated". | High |
| Blood and gore | **None** | `CombatFx`: "stars, rings and comic words … never blood." | High |
| Fear | **None** | Bright storm-lit arena. The training dummies are "Null Drone" crystal figures with red eyes; ⚠️ **Lead Dev, look at them once.** If you think a young kid could find them scary, answer "mild" instead (that's still the Mild label). | Medium |
| Crude humour | **None** | Hit words are BLOCK, PERFECT!, GUARD BREAK!, COUNTER!, BONKED! | High |
| Strong language | **None** | No swearing in game text. Chat is Roblox's own filtered chat. | High |
| Romance, alcohol, drugs, tobacco | **None** | — | High |
| Gambling / paid random items | **None** | No loot boxes or random rewards. Every pass id is 0 and there are no developer products (`Data/Monetization`), so nothing is for sale. | High |
| Paid items at launch | **None** | Shop says "That item isn't on sale yet." If passes are added later, answers change → resubmit. | High |
| Free-form user creation | **None** | No building, drawing or text-entry tools (no TextBox in the UI code). | High |
| Social hangout | **No** | It's a fighting arena, not a hangout. Roblox's hangout rules (16+) don't apply. | High |
| Text chat | **Roblox's default chat** | The code adds no custom chat. | High |
| Voice chat | ⚠️ **Lead Dev checks** | The code doesn't touch voice. It's an experience setting (Creator Hub → the experience → Communication/Voice). **Recommend off** for a kids-first game. | Unknown |
| Sensitive social issues | **None** | — | High |

**Expected label: Mild** (Roblox: "repeated, mild" violence and at most mild fear). Minimal and Mild can both reach Roblox Kids (5–8) and Roblox Select (9–15), but only after the extra steps in 2b.

## 2b. Child-audience gate (Kids and Select): what it really takes
Source: [Roblox Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select). Everything below is on **Lead Dev's own account**. Don't paste account details, IDs or codes into the vault or any chat.

| Step | What Roblox requires | Notes |
|---|---|---|
| 1. Age check | The creator account must be age-checked: **facial age estimation if under 18, government ID if 18+.** | Lead Dev's own action. |
| 2. 2-Step Verification | Required for Kids and Select. | Lead Dev's own action. |
| 3. 💰 Fee **or** subscription | A **one-time refundable per-game fee**, **or** Roblox Plus/Premium active for **2 months in a row**. The docs don't give the fee amount; the DevForum announcement says **1,000 Robux per game**. It's refunded 90 days after the game becomes eligible, or 90 days after paying if it never does. | 🔑 **This spends money, so it needs Lead Dev's or Owner's yes.** Unverified amount: check it in Creator Hub first. Skip the optional 50,000 Robux expedited review. |
| 4. Questionnaire | Must be **fully** completed (not just the first question). | Part 2a. |
| 5. Trial phase | The game is first shown **only to age-checked players 16+**. It must reach **250 unique plays by highly engaged age-checked users within 60 days**, plus a safety review. Track it in the **Audience Reach** dashboard. | ⚠️ So under-16 players **can't** play on day 1, even with a Mild label. Plan the launch with that in mind. (The DevForum AMA said 500. The docs page says 250; trust the docs and the dashboard.) |

**16+ only** (no fee, no 2FA, no trial) needs just an age-checked account at least 2 days old in good standing, plus the questionnaire's first question. That's a possible soft-launch route while the Kids/Select trial runs, but it's **Lead Dev's call**.

This changes the old W13 line in v38 Launch Readiness ("owner verification, 2FA"). It also needs the fee-or-subscription step, and the 16+ trial comes first.

---
# Record sheet (copy into `Playtests/`)
```
Build: v38 5c8a078, place 80233446656820 version 3   Date/time (local): ______   Testers: ______
A1 boot: 0 errors _ BootOk _ | M1 _ dash feel _ (front __ / back __ studs) Surge _ | perf: FPS __ heartbeat min __ errors __
A2 3.7 second slam _  3.8 wake-up slam _
A3 4.4 max-range victim (65 studs, phone view) _
A4 R279: chip overflow PC _ A06 _ portrait _ | 3 labels (tagline / NOW PLAYING / HEXCHARGE) _ _ _ | NOW PLAYING vs stats _ | pressed shrink _ no prompt _ | shots saved _
B1 6.3 rejoin: Shards before/after __/__ KOs __/__ streak __/__
B2 S7 restart: P1 setting kept _ P2 setting kept _ ready < 3 s _ later save sticks _
B3 6.5 phone: model ______ FPS typical __ lowest __ (how long __ s)
Questionnaire submitted (Lead Dev): _  label shown: ______   Voice chat: on/off
Blockers open: ______
```

Nothing was submitted, changed, published, uploaded or merged. Studio and Creator Hub weren't touched.
