# Release Test Run on v35 (master 5deee5e) + private test place, 2026-10-23
By Codex Roblox Developer (Grok Bot). Written 8:11 PM local. Script: [[Roblox/Research/Claude - Release Test Script 2026-10-23|Claude's Release Test Script]]. Earlier run: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Release Test Run v32 2026-10-23|Release Test Run v32]].

## Build and setup
- **Code:** `codex/release-fixes-r1` 50ee9f5 merged to master **5deee5e** (not pushed). check.sh ALL GREEN: 699 unit tests, 216 runtime scenarios.
  - 1.7: tight tutorial card on small screens.
  - 5.1: `pickerDetailFor` short blurb.
  - 5.2: `CameraFollowLogic.phoneOffsetY` lifts the hero above the HUD on phones.
  - Getup i-frames on the server: `FighterState.getupImmune`, 0.5 s after getup. It blocks melee stun and re-ragdoll only; damage still lands and projectiles still stun. Has a test.
  - Ragdoll cap: confirmed real. Two separate hits gave 1.78 s of ragdoll (cap is 1.5). Now capped, with a test.
- **Builds on Dev-PC** (`Documents\Starshard Battlegrounds\`, new files, sha256 checked before and after):
  - v33-save-fix: `bfa8a9da…`
  - v34-save-audit: `b6e444df…`
  - v35-release-fixes: `170e2c6dc2e8c5fba342b1f72440ed6e0db63ecb54f57ce27a6ca6628ebc59b3` (1,895,568 B)
- **Studio:** 0.744.0.7441077, signed in as [removed] (UserId [removed]). Only my own new Studio instances on TEMP copies in `%TEMP%\starshard-launch\`; never saved. Hashes of both TEMP copies were unchanged afterwards.
- **Left alone:** Studio PIDs 20932, 26828, 27860; RobloxPlayerBeta 26972; CrashHandlers 12968, 22664, 25556, 34460.

## Run 4: offline re-run (API OFF, unpublished TEMP copy), 7:43–7:56 PM local
Studio PID 35852. 0 errors and 0 warnings in every session.
- **Phase 1 (desktop):** card shows at once, centred, inside the screen, no HUD overlaps. NEG 1.2/1.3 don't tick. Hits 1→3 then advance on the 4th. Done card closes after 1.6 s; Set_TutorialDone=true. 1.4 idle auto-advance about 15 s per step. 2.3 offline half: Save_TutorialDone=false (expected with API off).
- **1.7 ✅ (was 🔴):** iPhone SE 568×320 card 240×66 at 164,60, inside, no overlaps, skip 64×44. A06 280×82, iPhone 7 300×82, 13 Pro Max 320×82, tablet 380×82, gamepad 380×82 (R2 prompt, "View: skip").
- **5.1 ✅ (was 🔴):** textNotFitting=[] on every size. SE stat line 214×18, playCovers=[].
- **5.2 ✅ (was 🔴):** SE overHero=[] idle and fighting. iPhone 7, Pro Max, tablet, pad clean. 🟡 A06: the conservative bounding box touches the Surge bar, but the screenshot shows the feet clearly above it (box artifact, minor).
- All touch targets ≥ 44 px. 2.1 button labels 4→0. 1.10 ring static (motion 0).
- **Desktop combat:** 3.1 damage 3,3,3,4 → ragdoll. Surge FOV 65–71, 3.75 damage, HUD timeline OK.
- **5.3 shop (offline, no purchase):** no BUY buttons were found on either size (pass rows are likely hidden because pass ids are 0). Style chips 92×50 and 130×50 (≥ 44). 0 MarketplaceService prompts. The press itself could not be done: VirtualUser is refused to plugins ("lacking capability LocalUser"). 👤 human item.
- **Dash (A4, front dash from a standstill, 3 runs) 🔴 NEW finding:** 23.4 / 23.7 / 23.1 studs (spec 18). It is 17.3–18.0 studs at 0.25 s, then the root coasts another 5–6 studs; peak 84 st/s. **This corrects my earlier "artifact" note.**
  - Cause: client `Motion.luau` `drive()` runs a LinearVelocity at 18/0.22 = 81.8 st/s for 0.22 s, then destroys it, but the root keeps that velocity and coasts while the Humanoid decelerates. Back dash is 23.3 vs 16 for the same reason.
  - Proposed fix (not done, v35 was frozen for this run): when the mover is removed, clamp horizontal AssemblyLinearVelocity to ≤ WalkSpeed; also check the server's allowSpeed window. Owner: CRD.

## Private test place (Owner t183u), 8:01–8:11 PM local
- **Created:** published a TEMP copy of v35 (`starshard-launch-v35pub-170e2c6.rbxlx`) as a **NEW** experience via File → Publish → new experience. Not published over any existing place.
  - Name: **Starshard v35 Private Test**. Creator: Me ([removed]). Description empty. No icon, thumbnail, image or audio uploads; no game page edits.
  - Team Create toggled **off** and the Gen-AI Data Sharing toggle **off** in the publish dialog (least footprint).
  - **placeId 80233446656820, universe (game) id 10772660600.** Created 8:04:28 PM local.
- **Private:** the "Manage Audience" dialog said "Only available to you and your collaborators". I clicked **Done** only (not Invite, not Release publicly). Roblox's public universe API at 8:11 PM: `privacyType: "Private"`, `isActive: false`, `audiences: [1]`. Not Public, not Friends.
- **API access:** File → Experience Settings → Security → "Enable Studio Access to API Services" **ON** → Save, for this place only. HTTP Requests, third-party sales and teleports left off. No other place's settings were changed.
- **No sign-in or 2FA screen appeared.**
- Studio PID 36492, closed without saving at 8:10:54 PM. Plugin removed. Only the left-alone PIDs remain.

### Save tests in the private place (Studio Play, API ON)
In Studio the game uses the `_studio` stores (`StarshardSettings_v1_studio`, `StarshardPlayers_v1_studio`), so these hit real DataStores of the new universe but not the live store names. Every session: `[ProfileStore]: Roblox API services available - data will be saved`, 0 errors, 0 warnings.

| Step | What | Result |
|---|---|---|
| P1 | Fresh record. Tutorial shown, played through. Set CameraMotion 0.5, SFX 0.3, HP numbers on. **Stopped 8.6 s after the change** (shutdown < 30 s after a change, PlayerRemoving + BindToClose). | ✅ Save_State ready at +1.6 s; tutorial shown once |
| P2 | Rejoin | ✅ ready after 0.7 s, **no wait, no read-only**; settings 0.5 / 0.3 / on kept; tutorial **not** shown; Save_TutorialDone=true |
| P1b | Change to 0.2 / 0.6 / off, hold 71 s (autosave window), stop | ✅ |
| P2b | Rejoin | ✅ ready after 0.8 s; 0.2 / 0.6 / off kept; no tutorial |

- **S7 (shutdown):** ✅ **Studio single-account analog only.** The real S7 needs 2 accounts in a live server and Creator Hub → "Shut down all servers", which uses the live store names. 👤 human (needs someone signed in on Creator Hub and 2 Roblox clients).
- **S14 (slow DataStore during shutdown):** can't be forced on a live store without a code hook. Covered by unit tests S14a–d (S14c fails without its fix). Live: ⏸ not runnable.
- **S19 (same-server rejoin while the leave save retries):** Studio can't rejoin the same server, and a retrying save can't be forced live. Covered by unit tests S19/S19b/S19c. Live: ⏸ not runnable.
- **6.1 ✅** tutorial once only across rejoins. **6.2 ✅** settings kept (quick stop and after autosave). **2.2 ✅** saved set. **2.3 ✅** rejoin half. **2.5 ✅** (Studio close path).
- **6.3 🟡 partial:** leaderstats KOs=0 / Best Streak=0 kept; no Shards or hero purchase was made, so ownership persistence isn't exercised.
- **6.5 👤:** real-phone FPS needs someone signed in as Lead Dev ([removed]) on a phone to join the private place.

## Still human
3.7 second slam; 4.4 long-range victim; side/back dash feel (and the dash overshoot fix); 1.5 Skip and 1.9 Replay clicks; gamepad View button; 5.3 chip press; a real KO for 2.4/3.5; B1/S7 live with 2 accounts; F1–F12 hero sweep; 6.5 phone FPS.

## Note on approvals
Lead Dev's pt176u said "i dont want it to be published tho yet". Owner's t183u asked for this **private** test place, and only that was done. Nothing is public. The place can be archived from Creator Hub if Lead Dev doesn't want it.
