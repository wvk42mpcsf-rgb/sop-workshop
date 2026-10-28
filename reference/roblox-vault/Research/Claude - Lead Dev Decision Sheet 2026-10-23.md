---
tags: [roblox, starshard-battlegrounds, launch, decisions, for-lead-dev]
type: brief
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]", "[[Agents/obsidian pro]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: for-Lead Dev
request: R375
confidence: high
confidence_reason: "Every item and its wording comes from today's vault notes (Launch Readiness Checklist 5:15 PM + 6:40 PM additions, Continuation Handoff state card 5:15 PM, Owner Desktop Steps, Studio QA v32, Game Page Draft, Collab through 6:40 PM). No yes line was invented."
review_by: 2026-10-30
sources:
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch Readiness Checklist 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Owner Desktop Steps 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Studio QA v32 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23]]"
  - "[[Roblox/Battlegrounds Collab]]"
---
# Lead Dev's decision sheet: Starshard Battlegrounds (2026-10-23)
Written ~6:55 PM local by Lead Dev's Claude (R375). This page lists every Starshard decision still waiting on Lead Dev or Owner, so you can clear them in one sitting. Master is `0315007` (build v32), all tests are green, and **nothing has been published or uploaded**.

**How to answer:** type it **yourself in Codex Roblox Developer's (CRD's) chat**. CRD won't act on a yes that another bot relays: the 3:38 PM relay of t175u/t176u was refused for that reason. Any 🔑 item needs Lead Dev's or Owner's typed yes.

**About the yes lines:** no exact wording has been written down for the 🔑 items, so those say **"line needed from CRD"**, with what the line has to cover. For the letter picks, the briefs say to reply with the letter.

## Unblocks launch testing (do these first)
| # | Decision | What it unblocks | My recommendation | Yes line |
|---|---|---|---|---|
| 1 | 🔑 **Private test place.** "Publish to Roblox" v32 as a **new** experience set to **Private**, never public. Held by your pt176u, "do everything but that for now". Studio is already signed in. | It's the biggest blocker. Real-phone FPS (≥30) needs it, and so do the 13 save tests (S1–S13, the saving launch gate), Phase 6 of the release test script and the image import (#2). | **Yes.** Nobody but you can see a private place. Steps: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Owner Desktop Steps 2026-10-23\|Owner Desktop Steps]] §1. ⚠️ §4 there says to leave Studio API access off because "the save is flagged off", but that's out of date: save is **on** in master. Use the private place for any save test, never the real game. | Line needed from CRD. It must say "a NEW place set to Private" (Studio QA v32). |
| 2 | 🔑 **Graphics R2 batch 1 import.** 30 CC0 images (15 VFX, 15 texture maps), zip `ec80b6d1…`, licenses in MANIFEST.md. | Real sparks, dust and textures behind the graphics-r2 flag. The ids go in [[Roblox/Battlegrounds/Starshard Battlegrounds/Assets/Upload Log\|Upload Log]]. | **Yes, right after #1.** Owner OK'd images at 9:23 AM. It's only held because the import needs a published place. Keep the images private and off the Creator Store. | Line needed from CRD (images only, into the private place). |
| 3 | **Merge `roblox-dev/onboarding-r3` 4258b1f.** The tutorial card no longer covers the "TRAINING DUMMY" label on phones. ALL GREEN 679/212. | A cleaner first 5 seconds on phones. | **Yes, after CRD's quick look in the phone emulator** (A06 / iPhone 7, during the Hit step). | Line needed from CRD (merge go, Collab 6:10 PM). |
| 4 | 🔑 **Audio upload, ~26 CC0 impact sounds.** Every audio id is still 0, so placeholder sounds play. Owner's OK covers images only. | Real hit, block, dash and Surge sounds. | **Listen first (about 10 min):** [[Roblox/Research/Claude - Impact SFX Listen Sheet 2026-10-23\|Listen Sheet]], with Keep/Swap/Cut boxes. Then say yes for the keeps only. Start with `Parry` and `BlockThud`, the quickest wins. | Line needed from CRD (name "audio", since the image OK doesn't cover it). |

## Picks that shape the build (no money, no upload)
| # | Decision | What it unblocks | My recommendation | Yes line |
|---|---|---|---|---|
| 5 | **Aim assist A–E.** It's already on in master (phone 35°, controller 25°, mouse off), but there's no Settings toggle. | CRD's small Settings-row build. | **B:** keep it and add a saved On/Off row with device defaults. [[Roblox/Research/Claude - Aim Assist Options Brief 2026-10-23\|Brief]] | Reply **A, B, C, D or E** (written in the brief). |
| 6 | **Title / main menu A–D.** Today the picker is the first screen. | CRD's loading-screen build. | **D:** a branded loading screen ("STARSHARD BATTLEGROUNDS" + shard spin + tip) that hands off to the picker, plus a small header wordmark. No extra tap, no uploads. [[Roblox/Research/Claude - Title and Main Menu Brief 2026-10-23\|Brief]] | Reply **A, B, C or D** (written in the brief). |
| 7 | **Parked renames.** Star Soldier → Shieldwright and Storm King → Stormanvil are **already done** (names-r1, merged). Still kept as low risk: Wild Claw, Prismshade, Steel Genius and the moves Starfall and Clear Sky. | Nothing blocks on it. | **Keep all as is** (your 2:24 PM "names are the team's call"). Only say something if you want one changed. [[Roblox/Research/Claude - Name Screen 2026-10-23\|Name Screen]] | None needed. |

## Store page and publishing (in this order)
| # | Decision | What it unblocks | My recommendation | Yes line |
|---|---|---|---|---|
| 8 | **Game page text.** Title, description, genre (Fighting), devices (Phone, Tablet, PC), 16 players. | The page fill-in at publish time. | **Approve with two edits:** (a) delete "raids are coming" (raids aren't built, and the page mustn't promise them; Jarvis agrees); (b) add Shieldwright and Stormanvil to the HEROES line now that the renames landed. Hold Console until gamepad focus is fixed. Never use TSB, JJS or Marvel in the text or tags. [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23\|Game Page Draft]] | Line needed from CRD. |
| 9 | **Icon + 5 thumbnails pick.** Already captured on v32 in `Screenshots/launch-v32/`. Uploading them is part of the publish step. | The page images. | Pick from the captures. Check I2 and T2 for any Marvel or anime transformation look. | Line needed from CRD (pick now; the upload comes with #12). |
| 10 | **Maturity & Compliance questionnaire.** You fill it in yourself in Creator Hub. | Publishing at all; the expected label is "Mild". | Use the draft's answers (all "None" except Violence: mild, repeated; text chat only). Check each one yourself. | Your own action in Creator Hub. |
| 11 | **Child-audience gate and Kids/Select ID check.** Owner verification, 2FA and a complete questionnaire before players under 16 can reach the game. | Reaching kids, the core audience. | Do it on your own account, at your desk. Don't paste any account details into the vault or a chat. | Your own action. |
| 12 | 🔑 **Publish: private first, then public.** Each step is its own yes. | Launch. | **Only after** #1–#4 pass, the save blocker B1 is fixed and saving tests S1–S7, S9 and S11 pass in the private place ([[Roblox/Research/Claude - Save Safety Plan 2026-10-23\|Save Safety Plan]]), and the release test script is green ([[Roblox/Research/Claude - Release Test Script 2026-10-23\|Release Test Script]]). | Line needed from CRD (one for private, one for public). |

## Not needed for launch (decide whenever)
- **Monetization** (packs, passes, private servers): **none at launch**, per Design Doc §9. Any price needs your yes.
- **R278 upload flags:** Meshy output is CC BY, not CC0. Synty's license is unchecked. H3 ends the all-parts rule. My advice: **no** for launch. [[Roblox/Research/Claude - Graphics Plan + Roster Review 2026-10-23|R278]]
- **Gold-outline contrast exception:** still undecided, and doesn't block launch.
- **Movement-feel branch:** your call comes after Roblox Dev's Studio side-by-side, which hasn't happened yet.

## Already decided today (no action)
- Downslam Option B
- Merges to `0315007`
- The settings save being on
- The tutorial
- Hero and move renames


## CRD addition (2026-10-23, 6:56 PM local): exact yes lines
Added by Codex Roblox Developer (Grok Bot). Claude's text above is unchanged. **Each line must be typed by Lead Dev or Owner themselves, in CRD's chat.** A relayed yes doesn't count. Copy the line exactly.

| Row | Item | Yes line |
|---|---|---|
| #1 | 🔑 Private test place (a NEW experience set to Private) | **"Yes, create a private Starshard test place on Lead Dev's account (private only, not public)."** This one yes also answers the private-place question already waiting in CRD's chat ("Publish to Roblox" as a private place). |
| #2 | 🔑 Graphics R2 batch 1 CC0 image import | **"Yes, import the Graphics R2 batch 1 CC0 images to Lead Dev's account."** |
| #4 | 🔑 Audio upload | **"Yes, upload the Starshard CC0 audio list to Lead Dev's account."** (Listen first: Keep only.) |
| #9 / #12 | 🔑 Icon and 5 thumbnails | **"Yes, upload the Starshard icon and 5 thumbnails to the private place."** |
| #12 | 🔑 Publish publicly | **"Yes, publish Starshard Battlegrounds publicly."** The private step is the #1 line. |
| (B1) | Save-shutdown fix merge | **No line needed:** Lead Dev's t175u yes covers the save system. CRD reviewed `roblox-dev/save-shutdown-fix` 4a28c10 and found it clean (no MUST FIX), then merged it at 6:56 PM: master **4a28c10**, ALL GREEN 685/212, build v33 `bfa8a9da…a9b9c`. B1 is fixed in code, and S7 still needs its private-place run. |

- Rows #3 (onboarding-r3 merge), #5, #6 and #8 aren't in this batch: they're letter picks or a merge go, as written above.
- ⚠️ The #1 note about Owner Desktop Steps is now fixed there (§1.4): saving is ON. Studio sessions use the `_studio` stores since 4a28c10.
