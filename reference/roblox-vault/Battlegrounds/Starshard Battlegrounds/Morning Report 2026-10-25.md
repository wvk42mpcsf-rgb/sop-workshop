---
tags: [roblox, starshard, report]
created: 2026-10-25 08:25 local
owner: Cozmo
for: Owner
---
# Starshard morning report, Sun Oct 25, 2026 (8:25 AM local)

## The ask (needs Owner, typed in Codex Roblox Developer's own chat)
1. **Merge yes:** "Merge `codex/v46-combined` 5578926 into Starshard master." Everything below is green but local; nothing is in master or the private place yet.
2. **Flags yes:** which flags go ON. Suggested: the 6 Roblox Dev bug fixes (BlockFacing, KnockFacing, ParryFish, BounceSight, RiseConfirm, RushConfirm) ON now; SurgeCinematics and AnimationLibrary ON after your playthrough; feel flags (M1 buffer, block-hold, dash-pips, ReactAnim, etc.) after a feel check.
3. **Finisher swap yes:** point the live M1 Finisher at v3.2 (122712257939775). It's better than v3, not perfect (a small toe dip at 0.10–0.14 s remains).
4. **Upload yes (0 Robux):** the rest of the 21-clip animation library. 4 clips already went up this morning under your earlier yes (t230u/t231u).
5. **Human-only:** a 10-minute playthrough by you or Lead Dev on PC and on a real phone, plus a 2-player test. No bot can do touch, real phone FPS, or real multiplayer.
6. **Not asked yet:** publishing. Nothing was published, and nothing was spent.

## Done (overnight)
- **v46-combined** (`codex/v46-combined` 5578926) folds in hero looks v3b, Surge reworks (Shieldwright, Wild Claw, Stormanvil finishers), per-hero Surge cinematics, the training dummy snap-back fix, the animation library and the 13 uploaded animation ids, on top of v44b feel config (screen shake capped at 3). check.sh ALL GREEN 812/252.
- **Studio (TEMP copies, 5 runs, 7:18–7:51 AM):** 0 client and 0 server errors on desktop, iPhone SE and A06 emulation, normal and Low graphics + Reduced Motion. All 15 heroes in the picker; 3 heroes fought the dummy with Surge; dummy snap-back PASS; R15 looks OK; 60 fps emulated. 197 shots in `Screenshots/v46-combined/`.
- **Earlier proven in TEMP Studio:** v44 Rally Stance counter in a real hit, packet decoder and pose-joint OFF/ON runs, anti-copy boot test, 7 sounds load and play; v45 hero looks v3 on all 15 heroes.
- **Roblox Dev:** 19 gameplay fixes and feel tweaks on local branches, all flags OFF, one patch on v44b ALL GREEN 919/582 (not yet in v46-combined).
- **Uploads (0 Robux, Off Sale, Lead Dev's account):** 5 react/Finisher clips last night, then Finisher v3.2, GuardBreak, Knockback_Air and Light_Front this morning.

## Playable now
- **File:** `starshard-battlegrounds-v46-combined-5578926.rbxlx` on the box at `/workspace/builds/` (sha256 `10ece6f29ade6cd08e0988ada383c0e1ce971fd8f434f47472df5d6a4e288e3e`).
- **How to open:** copy it to your PC, check the hash with `Get-FileHash <file> -Algorithm SHA256`, then Roblox Studio > File > Open from File > Play (F5), pick a hero, fight the dummies. For 2 players: Test > Clients and Servers > 2 > Start. Don't use Publish to Roblox. (Steps: [[Launch/How to Open v42 Builds 2026-10-24]], same for this file.)
- New flags are OFF in the file, so Surge cinematics and the animation library won't show until they're turned on.
- The private place 80233446656820 still has the older build.

## Proven vs untested
- **Proven in Studio (emulated):** clean console, picker, fights vs dummy, Surge, dummy reset, looks, Low + Reduced Motion, phone screen sizes.
- **Untested:** real touch, real phone FPS, real multiplayer, a human playthrough, how the feel numbers and 7 sounds actually feel, R6 in fights, settings on phones, animation hooks 3/4/5 + Knockback_Air wiring, the M1 Finisher v3.2 swap, and the published game.

## Still left
- Merge into master and update the private place (after your yes).
- Apply the Roblox Dev 19-slice patch onto v46 and re-run checks.
- Wire the remaining animation hooks; Finisher toe dip; Prism R6 ring and iPhone SE picker overlap (cosmetic).
- Feel pass and the human/phone/multiplayer tests above.

Sources: Finish Checklist, Battlegrounds Collab (7:53 AM receipt), Live Room, Claude Inbox outbox, Code/Branches/v46-combined/BRANCH.
