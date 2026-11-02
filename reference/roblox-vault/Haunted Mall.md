---
tags: [roblox, haunted-mall, project-log]
---
# 13 Nights in the Haunted Mall

Repo: `/workspace/roblox/haunted-mall` (Rojo). Related: [[Game Quality Playbook]]

## Pitch
Co-op survival horror (spooky, not gory). Scavenge by day; barricade doorways and keep the generator on by night. The mannequin freezes while you look at it. Survive 13 nights.

## Log
### 2026-10-16: First playable version
- Core loop, mannequin AI, scavenging, barricades, generator, downed and revive, DataStore saving, HUD and effects, graybox map, purchase stubs. Rojo build passed.

### 2026-10-20: Applying the playbook (commits 2343d34, dcbcff1, 1ae847e and later)
- **First-time experience:** guided tutorial with arrows and highlights; Day 1 shortened to 35s; mannequin spawns in view; onboarding funnel analytics.
- **Mobile, gamepad and touch:** ContextActionService buttons, UIScale with a 0.6–1.4 range, safe-area insets, 48–60px buttons.
- **Return reasons:** daily streak (20→75 Tokens over 7 days), 3 daily quests that don't reroll on rejoin, cosmetic shop with fixed prices, character unlocks at nights 3, 6 and 10.
- **Social:** invite prompt, friend-joined toasts, mid-run joining.
- **Fair money:** passes are side-grade characters, self-revive capped at 1 per night (lesson from DOORS), team supply drop. Prices looked up live. Purchases are banked rather than lost. No paid random items, no urgency wording.
- **Feel:** client-side pose tweens, footsteps, synthesized heartbeat, gradient vignette, scripted-camera jump-scare, end-of-run stats count-up.
- **Performance:** StreamingEnabled, persistent monster streaming, unreliable remotes, no per-frame server loops, shadows off.
- **Review pass fixes (all bugs, exploits and edge cases found):**
  1. A stale bleedout timer could knock out a revived player who was downed again. Fixed with a token check.
  2. Eliminated players' characters stayed in the mall. They now go to the lobby and respawn at dawn.
  3. After a win or loss, characters stayed in the mall. Everyone now returns to the lobby.
  4. A self-revive bought while not downed returned NotProcessedYet forever. It's now banked.
  5. A supply drop bought in the lobby was wiped by the run reset. It's now delivered at run start.
  6. The monster could hit players through barricades. Attacks now need line of sight.
  7. The monster grinded against walls when its target was in a barricaded shop. It now paths to the barricade and smashes it.
  8. The monster wandered outside the map bounds. It's now clamped to the mall.
  9. MonsterNear was sent 4 times a second to every client. It's now sent only on change, with a 2s refresh.
  10. Client sprint code overwrote the downed crawl speed. Fixed.
  11. The shelf jiggle tween could drift the shelf's size. It now restores the base size.
  12. Shelf cooldowns weren't reset at dawn. Fixed.
  13. Barricade planks were destroyed and recreated on every hit. They're now pooled.
  14. `DataService.waitFor` could hang. It now polls with a timeout.
  15. ProcessReceipt was only idempotent within one server. Purchase IDs are now saved in the profile.
  16. Per-remote rate limits added, and all client arguments are type and range checked.
  17. Players resetting in the lobby triggered "You were caught". Fixed.
  18. Revive prompts showed on your own character. They're now hidden locally.
  19. Saved settings overwrote local slider edits. Fixed.
  20. Tutorial steps had to be done strictly in order. Any order now works.
  21. The vignette image asset didn't exist. Replaced with gradient frames.
- **Checks:** rojo build ✔, luau-compile ✔ (all files), luau-lsp analyze ✔ (0 diagnostics), selene ✔ (0 errors, 0 warnings).

### 2026-10-20 evening (America/local): v1.0 "ready to roll" (commits 1ac1b48 → final)
- **Part A (launch-ready code):**
  - Session-locked saving: `{v=2,data,lock}` with UpdateAsync, 300 s stale steal, 60 s autosave, release on leave/BindToClose, kick on lock loss, v1 migration.
  - 6 verified free Creator Store sounds (APMOfficial, ProSoundEffects, Roblox).
  - Placeholder-safe passes and products: buttons are hidden, no errors.
  - Help panel (how to play, controls, credits) and a lobby title card.
  - Live-server review fixes:
    - analytics event names now fixed, with custom fields (100-name cap)
    - a receipt is acked only after a successful save
    - only night hides count toward progress
- **Part B (store assets in `marketing/`):** icon_512.png, 5 thumbnails (1920×1080), a 31.5 s labeled concept trailer (manual review: PASS for off-platform use only), STORE_PAGE.md (972/1000 chars, Survival genre, expected Mild maturity), UPLOAD_STEPS.md (checked against the docs), LIVEOPS.md, TRAILER_REVIEW.md.
- **Part C (depth):**
  - Special nights: Fog 3/9, Blackout 6/11 with a breaker, Swarm 13.
  - Toy Drummer sound-hunter from night 5, with a server-side Noise hub.
  - 10 themed stores, 10 hiding spots, 9 lore notes and flickering signs.
  - 6 achievements/badges (placeholder IDs).
  - XP and levels (up to 50) with level cosmetics, and a weekly challenge.
  - Reduced flashing, captions and a colorblind palette.
  - Balance table for nights 1–13 (`tools/balance.sh`, `docs/BALANCE.md`).
- **Part D:** `CLAUDE.md` and `CLAUDE_PROMPT.md` (playtest pass first, then 14 ranked add-ons, with build-on-top rules). These notes are copied into the repo at `docs/vault/`.
- **Checks:** luau-compile ✔ (all files), luau-lsp ✔ (0 diagnostics), selene ✔ (0/0), rojo build ✔.
- **Not tested in Studio yet.** Everything is statically checked and code-reviewed only.

## Before publishing (Owner)
- [ ] Playtest in Studio: solo, then 2–3 clients, then the phone emulator. Have Claude Code run the Step 1 checklist in `CLAUDE_PROMPT.md`.
- [ ] Publish privately (File → Publish), then turn on API Services for saving.
- [ ] Create 3 passes, 2 products and 6 badges (5 badges are free per day; make the 6th the next day). Paste the IDs into `Config.luau`. You set the prices.
- [ ] Upload the icon and thumbnails. Record a real gameplay video for the video thumbnail; don't use the concept trailer there.
- [ ] Description, genre (Survival) and the maturity questionnaire, all from `marketing/STORE_PAGE.md`.
- [ ] Release publicly when happy. Saturday drops per `marketing/LIVEOPS.md`.

## Next ideas
See the ranked add-on list in `CLAUDE_PROMPT.md`: spectate, ping, ready-up/private servers, weekly mutator, tutorial replay, mobile profiling, anti-exploit, lore set 2, leaderboards, seasons, trails and FX, update gift, ProfileStore (only if needed), Experiments.

## 2026-10-22 UI pass 1 (Roblox Dev)
Merged `feat/ui-tokens-v1` to master (`3b78e48`): Theme tokens and Spring ported from Lantern Keepers, fixed-size body text with a step-down fit, spring button feedback, blur and dim behind menus, Okabe-Ito colour-blind colours, a no-loss daily streak, and the TextChatService chat version pinned. Done items from the upgrade list: #1, #2, #3, #5, part of #18, #25, #27. Next: #4 shadows, #6 screen transitions, #9 UI sounds, #8 count-up numbers, #7 staggered lists. Not yet checked in Studio. Code: `/workspace/roblox/haunted-mall`, lite zip `/workspace/roblox/haunted-mall-lite.zip`.

## 2026-10-22 UI pass 2 (Roblox Dev, ~7:30 AM local)
Merged `ui-pass-2` to master (`da460e0`, `93eacf7`, `b72cdd7`). It adds soft layered UIShadow depth (panels, tutorial, HUD box, toasts), panel enter and exit (fade plus rise or sink springs), staggered rows in every menu and the run summary, and count-up Tokens and summary numbers (FredokaOne, "1,234"). There's also a UI sound set (hover, click, open, close, reward) on the existing verified Roblox UI ids. Reduce flashing & motion now also turns off UI motion. The new modules are `ui/Motion`, `ui/Depth`, `ui/UiSounds`, `shared/UiMath` and `shared/UiSoundSpec`. A new Lune test setup has 12 tests. No server, save or gameplay changes. Upgrade-list items done: #4, #6 (lite, no Router yet), #7, #8, #9. Next: screen Router, button states, icons. Not yet checked in Studio; the checklist is in the repo's CLAUDE.md section 12. Code: `/workspace/roblox/haunted-mall`, lite zip `/workspace/roblox/haunted-mall-lite.zip`.
