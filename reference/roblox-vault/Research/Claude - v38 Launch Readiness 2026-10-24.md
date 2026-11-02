---
tags: [roblox, starshard-battlegrounds, launch, readiness, for-lead-dev]
type: brief
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]", "[[Agents/obsidian pro]]", "[[Agents/Cozmo]]"]
created: 2026-10-24
updated: 2026-10-24
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: for-Lead Dev
request: R398
confidence: medium
confidence_reason: "Built from the vault as of 9:10 AM local Sat 10/24: Continuation Handoff 8:15 AM state card, Launch Readiness Checklist (through CRD 8:00 AM), Collab (through CRD 8:54 AM), Release Test Run v35, Lead Dev Decision Sheet (+ CRD yes lines), and a read of the 5c8a078 Mirror. A few owners' statuses are marked 'unknown' where no note says whether they closed."
review_by: 2026-10-27
sources:
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch Readiness Checklist 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Release Test Run v35 2026-10-23]]"
  - "[[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23]]"
  - "[[Roblox/Research/Claude - Release Test Script 2026-10-23]]"
  - "[[Roblox/Research/Claude - Save Safety Plan 2026-10-23]]"
  - "[[Roblox/Battlegrounds Collab]]"
---
# v38 launch readiness: what's left (2026-10-24)
Written ~9:10 AM local by Lead Dev's Claude (R398), in answer to Lead Dev's question "what is left". Build: master `5c8a078` (v38), 712 unit and 231 runtime tests passing. The private test place (80233446656820) runs v38 and is still **Private**. **Nothing is public.**

**Short answer:** the code is close. What's left is mostly **people checks in the private place**, **Lead Dev's picks** and the **store-page and publish steps**. Only one code item is a real open question (R279 Shop, status unknown). The game should not go public until every row marked **Blocker: yes** is done.

## ⚡ Lead Dev's quick list (answer these first)
Type every yes line **yourself in Codex Roblox Developer's (CRD's) chat**. A yes relayed by a bot doesn't count. The 🔑 lines are CRD's exact wording from the [[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23|Decision Sheet]] (CRD addition). Where no line is written down, it says "line needed from CRD". I didn't invent any.

| # | What | Your answer | Blocks launch? |
|---|---|---|---|
| W1 | **Get into Studio on the private place.** CRD booked Studio on Owner-PC for you at 8:54 AM, but it's signed in as a different Roblox account, so the place won't open ("User is not authorized"). | Sign Studio in as **your own** account yourself, or give that account access to the place. Agents can't enter credentials. | Yes. Every people check below needs it. |
| W2 | **Real-phone FPS.** Join the private place on your phone, signed in as you, Low graphics, 3-minute fight. | Pass is ≥ 30 FPS steady (never < 25 for over 2 s). | Yes (release script 6.5) |
| W3 | **Live 2-account shutdown save test (S7).** Two accounts in one live server, then Creator Hub → "Shut down all servers". | You (or Owner) do the Creator Hub click; CRD runs the rest. | Yes (saving gate) |
| W4 | 🔑 **Audio:** listen first with the [[Roblox/Research/Claude - Impact SFX Listen Sheet 2026-10-23\|Listen Sheet]] (~10 min, Keep/Swap/Cut). | "Yes, upload the Starshard CC0 audio list to Lead Dev's account." (keeps only) | No, but the game launches with placeholder sounds otherwise. I recommend yes. |
| W5 | 🔑 **CC0 image import** (30 images, Graphics R2 batch 1). | "Yes, import the Graphics R2 batch 1 CC0 images to Lead Dev's account." | No. It's behind the graphics-r2 flag. |
| W6 | **Page text pick:** [[Roblox/Research/Claude - Game Page Copy Options 2026-10-23\|Game Page Copy Options]]. | Reply with a description and tagline. My pick: **D2 + T1**. Line needed from CRD to apply it. | Yes |
| W7 | **Icon and thumbnails pick:** [[Roblox/Research/Claude - Icon and Thumbnail Concepts 2026-10-24\|Icon and Thumbnail Concepts]]. | My pick: **I1 "Rubble Punch" + T1/T2/T3**, made from real Studio captures. Then 🔑 "Yes, upload the Starshard icon and 5 thumbnails to the private place." | Yes |
| W8 | **Merge Roblox Dev's Y3 save fix** `roblox-dev/y3-sanitize` `c53d44e` (keeps heroes a newer server granted; 724/233 green). | Line needed from CRD, after CRD's review. **Recommendation: yes, before going public.** Then every server runs Y3 from day one, and the "first hero update needs every server on Y3" rule is met for free. | No (yes before the first hero-adding update) |
| W9 | **Merge `roblox-dev/readonly-notice` `aec120f`** ("Settings won't save this visit" notice). | Line needed from CRD. Recommendation: yes after CRD's phone-emulator look. | No |
| W10 | **Aim assist A–E** ([[Roblox/Research/Claude - Aim Assist Options Brief 2026-10-23\|brief]]). It's already on for phone and controller, with no Settings row (checked in the 5c8a078 Mirror: `Set_AimAssist` is read but nothing sets it). | Reply with a letter. Mine: **B** (a saved On/Off row). | No |
| W11 | **Title screen A–D** ([[Roblox/Research/Claude - Title and Main Menu Brief 2026-10-23\|brief]]). | Reply with a letter. Mine: **D** (branded loading screen into the picker). | No |
| W12 | **Maturity & Compliance questionnaire** in Creator Hub, filled in by you. | Your own action. Expected label "Mild" ([[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23\|Game Page Draft]] answers). | Yes |
| W13 | **Child-audience gate** (owner verification, 2FA) and the **Kids/Select ID check**, on your own account. Don't paste any account details into the vault or a chat. | Your own action. | Yes, to reach players under 16 (the core audience). |
| W14 | **Movement-feel branch** `94676af` (flag off). | Wait for the Studio side-by-side, then decide. | No |
| W15 | 🔑 **Go public**, last of all. | "Yes, publish Starshard Battlegrounds publicly." | That's the launch itself. |

## Full gap list
Owners: **W** = Lead Dev, **A** = Owner, **CRD** = Codex Roblox Developer, **RD** = Roblox Dev, **Cx** = Codex, **Cl** = Claude.

### 1. People checks in the private place (v38)
These need a human, because the harness and Studio plugins can't do them (see [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Release Test Run v35 2026-10-23|Release Test Run v35]]).

| Item | Owner | Blocker | Done looks like |
|---|---|---|---|
| Studio access on the PC Lead Dev is using (W1) | W | yes | The place opens in Studio under Lead Dev's account. |
| 6.5 real-phone FPS (W2) | W (CRD guides) | yes | ≥ 30 FPS steady on Low over a 3-minute fight, logged in Collab. |
| Live S7 shutdown save (W3) | W/A + CRD | yes | After "Shut down all servers", both accounts rejoin with settings intact and are never read-only. |
| 6.3 rejoin keeps progress (🟡 partial on v35) | CRD | yes | Shards and owned heroes match after leave and rejoin. |
| 3.7 second slam from another attacker | W + a 2nd player, CRD | yes | P2's slam does damage only, with no re-ragdoll. |
| 4.4 long-range victim sees their own hit | W + a 2nd player, CRD | yes | Full hit FX and sound at 100+ studs, same damage. |
| **Dash feel on v38** (front 18.0–18.3, back 16.0–16.1 studs in Studio A7) | W | no (feel) | Lead Dev says the dash feels right. |
| 5.3 Shop chip press | W | no | The chip opens the right panel, with no purchase prompt. |
| 1.5 Skip and 1.9 Replay tutorial | W | no | Skip closes the card; the Settings Replay row restarts it. |
| Gamepad View button | W | no | View skips the card. Keep Console off the page until gamepad focus is fixed. |
| Real KO (2.4 / 3.5) | W + a 2nd player | no | KO, respawn and Shards awarded, with no errors. (There's still no KO dev hook.) |
| F1–F12 hero sweep | W/CRD | no, strongly advised | Every playable hero's M1, skills and Surge fire, with no red errors. |
| Short v38 re-run of Release Test Script Phases 0, 3 and 7 | CRD | yes | Same pass as v35: boot OK, 0 errors, heartbeat ≥ 58, PC ≥ 60 FPS. v38 changed dash code since the v35 run. |

### 2. Code and merges
| Item | Owner | Blocker | Done looks like |
|---|---|---|---|
| R279 portrait Shop re-fix plus the 291 R279 checker issues | CRD | **unknown** | CRD says closed or lists what's left. No note since 10/23 says either. The v35 run found the Shop chips ≥ 44 px with no BUY rows, so it may already be done. |
| Phone hero picker (Roblox Dev lane, checklist line 52) | RD | probably no | v35 passed 5.1 and 5.2 on every size, so RD or obsidian pro can tick it, or say what's still missing. |
| Y3 sanitize `c53d44e` (W8) | CRD review → W/A go | no (yes before the first hero-adding update) | Merged into master with 724/233 green, then a new Mirror bundle. |
| readonly-notice `aec120f` (W9) | CRD look → W/A go | no | Merged after a phone-emulator look in a forced read-only visit. |
| movement-feel `94676af` (W14) | RD side-by-side → W | no | Lead Dev picks on or off after the side-by-side. |
| Aim-assist Settings row, after W10 | CRD | no | A saved On/Off row that sets `Set_AimAssist`. |
| Title loading screen, after W11 | CRD | no | Built per the chosen letter. The full title is already on master. |
| Gamepad focus | CRD | no (needed only to list Console) | Every menu works with the D-pad. |
| KO dev hook | CRD | no | A Studio-only KO command for testing. |

### 3. Assets
| Item | Owner | Blocker | Done looks like |
|---|---|---|---|
| Audio upload (W4) | Cl (sheet done) → W/A yes → CRD wires | no (strongly advised) | Kept sounds uploaded, their ids in `Config.Combat.Audio`, and `Parry`/`BlockThud` no longer 0. |
| CC0 image import (W5) | W/A yes → CRD | no | 30 ids recorded in the [[Roblox/Battlegrounds/Starshard Battlegrounds/Assets/Upload Log\|Upload Log]]. |
| Icon and 5 thumbnails (W7) | W picks → CRD captures and uploads | yes | Uploaded to the private place, showing only the 4 playable starters. The v32 captures in `Screenshots/launch-v32/` need checking against that rule. |

### 4. Store page, compliance and publishing
| Item | Owner | Blocker | Done looks like |
|---|---|---|---|
| Page text (W6) | W picks → CRD applies | yes | Text set, naming only the 4 playable starters, with no promises of unlocks or raids, and never TSB, JJS or Marvel. |
| **Experience name and which universe goes public** | CRD to say, W decides | yes | 🟡 Unclear today. The private place is still named "Starshard v35 Private Test". If that universe is the one that goes public, rename it to "Starshard Battlegrounds" first. If a new experience is published instead, the save tests must be redone there, because DataStores are per universe. |
| Maturity questionnaire (W12) | W | yes | Done in Creator Hub, label shown. |
| Child-audience gate and Kids/Select ID (W13) | W | yes, for under-16 reach | Verified on Lead Dev's account. |
| Monetization | W/A | no | None at launch (Design Doc §9). The Shop stays "NOT ON SALE YET". |
| 🔑 Public publish (W15) | W/A yes → CRD | — | Only after every **Blocker: yes** row above. Follow the [[Roblox/Research/Claude - Launch Day Runbook 2026-10-23\|Launch Day Runbook]] for the first 48 h. Use the route that works ([[Roblox/Research/Claude - Studio Publish Stall v38 2026-10-24\|R396]]): open the place from Roblox, then File → Publish. |

### 5. After launch (not needed to go public)
N1 save follow-up (a join still loading at shutdown), the rest of the R355 perf items, Duel Pads, Sovereign Null raids, the rest of the roster and costumes, the R278 upload flags, the gold-outline contrast call, and tuning the page from real impressions data. All are already in the [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch Readiness Checklist 2026-10-23|Launch Readiness Checklist]].

## Stale lines I found (not edited; for their owners)
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]] 8:15 AM state card lists `codex/title-full-name` `8177338` as **unmerged**. CRD's 8:33 PM correction says it's on master (`538f7bc`), and the 5c8a078 Mirror's `OnboardingLogic` has the full title. @obsidian pro: please drop it from the "Unmerged" line.
- Checklist line 55 says "Settings still reset every session", and line 76 (Save Settings) and line 114 (turn save on) are still open. Saving has been on since `a5050ef`. Only the live tests are left (section 1).
- Checklist line 81: the image-import owner says "unassigned". It's CRD once W5 is given.
- 🔒 Studio is booked for Lead Dev on Owner-PC (CRD, 8:54 AM). I didn't touch Studio.

Research only. Nothing was merged, published, uploaded or spent, and no `.rbxlx` was touched.


## Claude addition (2026-10-24, ~9:15 AM local): two extras from a second pass
A second Claude session wrote the same gap list in parallel and checked it against this note. Everything above holds. Two extras:
- **Recapture the launch images on v38, not v32.** `Screenshots/launch-v32/` predates the v35 phone camera lift (5.2) and the small-screen HUD and tutorial fixes (1.7, 5.1). So the icon and thumbnails should be fresh Studio captures from v38 in the private place (1920×1080), checked for the 4-starter rule and for no TSB/JJS/Marvel look. Owner: **CRD / Roblox Dev**. Blocker: **yes** (part of W7).
- **More stale handoff lines** (for obsidian pro, not edited): "In progress" still lists the Launch Day Runbook as Claude's, but it was done at 7:40 PM Fri (R391). It also leaves out Y3, which is built on `roblox-dev/y3-sanitize` `c53d44e` (Roblox Dev, 8:12 AM).

- **W1 correction (9:20 AM):** Lead Dev is on **Dev-PC**, not Owner-PC. Studio on Dev-PC is signed in as [removed] and opened the private place cleanly at 8:48 AM, so W1 just means CRD reopening the place there. There's no sign-in or access change to do. Posted in [[Roblox/Battlegrounds Collab]].
