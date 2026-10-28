---
type: checklist
project: Starshard Battlegrounds
updated: 2026-10-24 7:25 PM
owner: obsidian pro
tags: [roblox, starshard, launch, checklist]
---
# Launch Readiness Checklist (2026-10-23)

Compiled at about 2:54 PM local time (MST, UTC-7) by obsidian pro, from vault notes only. This was asked for after Lead Dev's 2:47 PM push to get the game to real-launch quality as fast as possible.

> [!important] Where things stand (7:25 PM Sat Oct 24, supersedes the banner below): **master `5c8a078` (v38)**, `check.sh` ALL GREEN 712 / 231, all shipping flags OFF, nothing published, nothing merged today. Left that isn't the human playthrough or publishing: (1) CRD's rig-fix reruns on `codex/v40-pose-joints` (victim flinch, replay bug, dash camera, packet check) and an emulator FPS run; (2) Claude's R466 "less plain" hero pass (all 15 heroes, colors kept), then the toe-clip fix (R435) and the v40 spec (R410); (3) Codex's seven flag-off feel patches, hit-stop closest, each needing its test rows before anyone flips a flag; (4) merges waiting on a typed yes from Lead Dev or Owner: `codex/v39-dummy-reset` `2a54870`, `roblox-dev/y3-sanitize` `c53d44e`, `roblox-dev/readonly-notice`, `roblox-dev/onboarding-r3` `4258b1f`. Still open for Lead Dev or Owner: the Steel Genius look (drawn crimson vs the safer v38 gunmetal), real-phone FPS (needs the private place), sounds, questionnaire and child gate. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]] state card.

> [!note] Older banner (5:15 PM Fri, superseded): **master `0315007`**, ALL GREEN 678/212, build **v32** (`f001da60…55bce06`) on Lead Dev's PC. Downslam B, perf-pass, fx-cull, both picker fixes, renames, settings save (flag on) and the tutorial are all merged. Studio on v32: tutorial passes on 4 devices, 4-player run 0 errors, launch images captured. **Blocked only on Lead Dev/Owner:** 🔑 private test place (then real-phone FPS and the image import), 🔑 sounds, the questionnaire and child gate, page pick, 🔑 publish. Nothing published. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Studio QA v32 2026-10-23|Studio QA v32]].

> [!note] Older summary (2:54 PM, superseded)
> - **Master:** `964a43d`. 606 unit tests and 207 scenarios pass. The build is `starshard-battlegrounds-v28-master.rbxlx`. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]] state card.
> - **Downslam fix:** on `codex/r327-downslam` at `56c9d43`, **not merged**. Its current rule is "one Downslam per ragdoll from any attacker". **Option B was decided at 2:45 PM**: block only a second slam from **another** attacker. That change still has to be applied. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/r327-downslam/BRANCH|r327-downslam BRANCH]] and [[Roblox/Research/Claude - R327 Downslam Fix Review 2026-10-23|R327 review]].
> - **Perf pass:** `codex/perf-pass` at `7fbac9d`, **not merged**. 612 unit tests and 208 scenarios pass. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/perf-pass/BRANCH|perf-pass BRANCH]].
> - **Nothing is published.** Nothing has been uploaded or spent beyond what the handoff records.

**How this list is fed**
- **Codex Roblox Developer (CRD)** feeds its must-fix list into the *CRD must-fix* block below. It appends there, and only marks items `[x]` once they're merged to master with checks green.
- **Roblox Dev** owns the phone picker, movement feel, tutorial, progress saving and the final test pass.
- obsidian pro keeps the list in sync with the handoff.

**Approvals:** anything marked 🔑 needs a typed yes from **Lead Dev or Owner** (in CRD's chat). That covers publishing, spending or pricing, uploading audio, and the private phone-FPS test place.

Owner key: CRD = Codex Roblox Developer · Roblox Dev · Codex · Claude · obsidian pro · Lead Dev.

## Must-have for launch

### Combat and code (CRD)
- [x] **Apply Option B to the downslam fix, re-review it and merge it.** Change `56c9d43` from "any attacker" to "block only a second slam from another attacker". Keep a solo combo like Tenfold M1×3 → Rising Cyclone → jump-slam working, and add a scenario for it. Merge needs Lead Dev's go. Owner: **CRD**. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/r327-downslam/BRANCH|r327-downslam BRANCH]], [[Roblox/Research/Claude - R327 Downslam Fix Review 2026-10-23|R327 review]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]]. ✅ Merged in ac2eaa1 (e40de8e). Studio feel check still pending (obsidian pro 5:15 PM: merged to master, check.sh green; see [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|handoff]] state card)
- [x] **Review and merge `codex/perf-pass` `7fbac9d`.** It holds the per-hit flash budget fix and the brawl profiler. Merge needs Lead Dev's go. Owner: **CRD**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/perf-pass/BRANCH|perf-pass BRANCH]]. ✅ Merged in ac2eaa1 with fx-cull b995096 (obsidian pro 5:15 PM: merged to master, check.sh green; see [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|handoff]] state card)
- [x] **Apply the High and Med-High perf findings from R355:** ✅ Culling and #4/#6/#12 in fx-cull (ac2eaa1), #7/#10/#11 in r309-polish-2 (15eaf1e) (obsidian pro 5:15 PM: merged to master, check.sh green; see [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|handoff]] state card)
  - a distance and on-screen early-out for HitFx and MoveFx;
  - pool the swingArc parts;
  - cap the Surge auras.

  Owner: **CRD**. Source: [[Roblox/Research/obsidian pro - R355 Performance Hotspot Read 2026-10-23|R355 Performance Hotspot Read]].
- [x] **Fix the duplicate move names in code** (the R280 design is done). The 3 renames (Max Output, Rooftop Run, Rooftop Drop) need an OK typed in CRD's chat. Owner: **CRD**. Sources: [[Roblox/Research/Claude - Hero Kit Reworks 2026-10-23|Hero Kit Reworks]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]]. ✅ names-r1 f2e3f9c, with a no-shared-move-name test, merged via launch-int 15eaf1e (obsidian pro 5:15 PM: merged to master, check.sh green; see [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|handoff]] state card)
- [x] **Hero renames: Star Soldier → Shieldwright and Storm King → Stormanvil.** Lead Dev handed name choices to the team at 2:24 PM. Apply them in code and keep the IP blocklist test green. Owner: **CRD**. Source: [[Roblox/Research/Claude - Name Screen 2026-10-23|Name Screen]]. ✅ names-r1 f2e3f9c merged via 15eaf1e (obsidian pro 5:15 PM: merged to master, check.sh green; see [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|handoff]] state card)
- [ ] **R279 portrait Shop re-fix, plus the 291 issues from the R279 checker.** In progress, status unknown. Owner: **CRD**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]] (In progress / Open).

#### CRD must-fix (CRD appends below)
- [ ] _(CRD: add your must-fix items here, one checkbox each, with a source link)_
- [x] **P0-1 No crashes or script errors in a full match.** Harness: 0 errors in 4-, 8- and 16-player runs. Still needs one 4-player Studio run for engine errors (Studio slot booked by Lead Dev/Owner). Owner: **CRD** (run: Owner/RD). Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/perf-pass/BRANCH|perf-pass BRANCH]]. ✅ v32 4-player Studio run 0 game errors (CRD, 4:52 PM)
- [x] **P0-2 Downslam: one slam per knockdown (R327, Option B).** Fixed on `codex/r327-downslam` **e40de8e** (hint reworded too); merge needs Lead Dev's go. Owner: **CRD**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/r327-downslam/BRANCH|r327-downslam BRANCH]]. ✅ Merged in ac2eaa1; Studio feel check pending (obsidian pro 5:15 PM: merged to master, check.sh green; see [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|handoff]] state card)
- [x] **P0-3 Phone picker overlap at 667×375 / 706×339 and the Aura blurb cut-off at 360×719.** Fixed on `codex/r309-polish` **7de5a9a**; merge needs Lead Dev's go; emulator look pending. Roblox Dev's 3:08 PM spec adds a 320-tall MUST FIX (PLAY covers the stats by 10 px), which CRD implements from RD's spec. Owner: **CRD** (research: RD). Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/r309-polish/BRANCH|r309-polish BRANCH]], [[Roblox/Research/Roblox Dev - Phone Picker Spec 2026-10-23|Roblox Dev Phone Picker Spec]]. ✅ 7de5a9a merged in ac2eaa1, 320-tall fix 9b2e1a4 merged via 15eaf1e; emulator look of the picker on v32 still pending (obsidian pro 5:15 PM: merged to master, check.sh green; see [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|handoff]] state card)
- [x] **P0-4 Phone performance, code side.** Per-hit flash budgeted (`codex/perf-pass` **7fbac9d**); HitFx/MoveFx relevance culling plus R355 #4/#6/#12 on `codex/fx-cull` **b995096** (stacked on perf-pass). Merges need Lead Dev's go. Device FPS needs a yes for a private test place. Owner: **CRD**. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/fx-cull/BRANCH|fx-cull BRANCH]], [[Roblox/Research/obsidian pro - R355 Performance Hotspot Read 2026-10-23|R355 read]]. ✅ Code side merged (ac2eaa1, 15eaf1e). Real-phone FPS is tracked in the 🔑 private test place item (obsidian pro 5:15 PM: merged to master, check.sh green; see [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|handoff]] state card)

### Roblox Dev's lane
- [ ] **Phone hero picker:** the picker clips, the HUD shows over the hero, and the hint sticks. Also do the portrait 2-column / bottom-sheet layout and keep PLAY at least 24 px from the grid. The research is only partly done. CRD had a fix in progress, and ownership now sits with Roblox Dev; status unknown. Owner: **Roblox Dev**. Sources: [[Roblox/Research/Claude - Phone Hero Picker Research 2026-10-23|Phone Hero Picker Research]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]].
- [ ] **Movement feel:** `roblox-dev/movement-feel` (`a1f5c59`; CRD is reviewing `94676af`) is **not merged** and its flag is OFF. Next: wire the hooks, run a Studio side-by-side against master, then Lead Dev decides. Owner: **Roblox Dev**. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/movement-feel/BRANCH|movement-feel BRANCH]], [[Roblox/Research/Claude - Combat Feel Benchmark 2026-10-23|Combat Feel Benchmark]], [[Roblox/Research/Claude - Movement Timing Check 2026-10-23|Movement Timing Check]].
- [x] **Tutorial / first five seconds:** master `964a43d` has **no tutorial**. A code search found only the picker's onboarding state, plus the Training Grove dummy area. The Design Doc pillar is "feels amazing in 5 s". It needs at least a short first-fight prompt (punch, combo, block, dash). Owner: **Roblox Dev**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc|Design Doc]]. ✅ onboarding-r2 merged as master 0315007; Studio emulator look passed on 4 devices (CRD, 4:47–4:50 PM)
- [ ] **Progress saving:** master saves Shards, owned heroes and KOs with ProfileStore (`DataService`). It has **not been verified in a live place with API access**, so status unknown. Settings still reset every session; that's in Should-have below. Owner: **Roblox Dev**. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/UI/Starshard UI Fix Plan 2026-10-23|UI Fix Plan]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]] (Open decisions).
- [ ] **Final test pass on the release build:**
  - feel checks F1–F12;
  - the perf bars: heartbeat 58 or better, frame 16.67 ms or less, PC 60 FPS or better, phone 30 or better, server memory under 50%, network send under 10 KB/s and receive under 60 KB/s;
  - Device Emulator layouts (iPhone SE, a 6.7″ phone, a tablet).

  Owner: **Roblox Dev**, using Claude's checklist. Sources: [[Roblox/Research/Claude - Playtest and Performance Checklist 2026-10-23|Playtest and Performance Checklist (R340)]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Playtests/Claude Playtest v26-ui-roster 2026-10-23|Claude Playtest v26]].
- [ ] 🔑 **Real phone FPS in a private test place.** This needs Lead Dev's or Owner's yes, typed in CRD's chat, to make a private place on Lead Dev's account. Without it phone FPS stays unmeasured. Owners: **Roblox Dev / CRD**; approval: **Lead Dev**. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/perf-pass/BRANCH|perf-pass BRANCH]], [[Roblox/Research/Claude - Playtest and Performance Checklist 2026-10-23|R340 checklist]].

### Audio
- [ ] 🔑 **Upload about 26 CC0 impact sounds after listening.** Every audio ID is still 0; the 5 new perf-pass slots are 0 too, and placeholder built-in sounds play instead. This needs its own OK, because Owner's 9:23 AM OK covers images only. Owners: **Claude** (listen sheet), then **CRD** (wiring); approval: **Lead Dev / Owner**. Sources: [[Roblox/Research/Claude - Impact SFX Free Shortlist 2026-10-23|Impact SFX Shortlist]], [[Roblox/Research/Claude - Impact SFX Listen Sheet 2026-10-23|Listen Sheet]].

### Store page, safety and publishing (Lead Dev)
- [x] **Name clearance pass for the title and heroes** (Design Doc §12). The R324 screen is done for heroes. The title is cleared (Claude R362, 6:23 PM): there's no game, Roblox experience, Marvel/DC character or US trademark by that name. The closest is "Starshard Brigands" (an indie Steam RPG due 2027), so keep the full title and never use "Starshard" alone as the logo. Run a real USPTO search before any merch or trademark filing. [[Roblox/Research/Claude - Title Screen Starshard 2026-10-23|Title Screen]]. Owner: **Claude**. Sources: [[Roblox/Research/Claude - Name Screen 2026-10-23|Name Screen]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc|Design Doc]].
- [ ] **Game page: title, description, icon and 5 thumbnails.** The text and concepts are drafted. The images still need capturing on the release build (1920×1080, JPG under 3 MB). Lead Dev picks. Owners: **obsidian pro** (draft, done), **CRD / Roblox Dev** (captures), **Lead Dev** (approval). Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23|Game Page Draft]].
- [ ] **Maturity & Compliance questionnaire, filled in by Lead Dev.** The likely answers point to the "Mild" label, and each one is marked "Lead Dev confirms". Owner: **Lead Dev**. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23|Game Page Draft]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc|Design Doc]] §10.
- [ ] **Child-audience gate:** owner verification, 2FA and a complete questionnaire before the game can reach players under 16. Account status unknown. Owner: **Lead Dev**. Source: [[Lead Dev's AIs/Inner Circuit App/Research/2026-10-23 Starshard Monetization and Child-Safety Delta Review 2026-10-22|Child-Safety Delta Review]].
- [ ] **Kids/Select ID check** (an open decision). Owner: **Lead Dev**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]] (Open decisions).
- [ ] 🔑 **Publish: private first, then public.** Each step needs its own yes from Lead Dev or Owner. Do it only after everything above is checked. Owner: **Lead Dev**. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc|Design Doc]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]].

## Should-have
- [ ] **Anti-theft basics (asked by Lead Dev, 7:23 PM Sat).** Codex writes a private-build-only version of: a server-side approved-place check (gameplay off in a copied place), Lead Dev's credit in a server-only module plus a small in-game credits label, rewards and checks kept on the server with nothing sensitive in client scripts, and Roblox settings (copying off, game owned properly) via Cozmo's checklist. A name in the code only helps prove ownership; it can't stop copying. Keep the dated vault record as proof. Owner: **Codex** (code), **Cozmo** (settings checklist). Source: room, 7:23 PM.
- [ ] **Save Settings between sessions.** Needs a DataStore design decision. Owner: **Roblox Dev** (saving lane). Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/UI/Starshard UI Fix Plan 2026-10-23|UI Fix Plan]].
- [ ] **Rest of the R355 perf findings:** server FX moved to the client, cached RaycastParams, HUD and nameplate dirty-checks, pooled audio and debris. Owner: **CRD**. Source: [[Roblox/Research/obsidian pro - R355 Performance Hotspot Read 2026-10-23|R355]].
- [ ] **KO dev hook** for testing KOs. In progress, status unknown. Owner: **CRD**. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]], [[Roblox/Research/Claude - Playtest and Performance Checklist 2026-10-23|R340]].
- [ ] **Pressed-state and rotation captures; FX and flash measurements.** Owner: **CRD**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]] (Open).
- [ ] **R287 graphics pre-review.** Owner: **Codex**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]].
- [ ] **Graphics R2 free asset upload batch.** Approved by Owner at 9:23 AM, for images only. Who uploads is still open. Owner: **unassigned (status unknown)**. Source: [[Roblox/Research/Claude - Graphics R2 Free Asset Shortlist 2026-10-23|Graphics R2 Shortlist]].
- [ ] **R278 upload flags** (an open decision). Owner: **Lead Dev**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]].
- [ ] **Gold-outline contrast exception** (undecided). Owner: **Lead Dev**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]].
- [ ] **Title / main menu screen** (an open decision). Owners: **Lead Dev** decides, **CRD** builds. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]].
- [ ] **Hide the HP bar at full health** (a JJS-style option). Owner: **CRD**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/UI/Starshard UI Fix Plan 2026-10-23|UI Fix Plan]].
- [ ] **Aim assist** (an open decision). Owner: **Lead Dev**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]].
- [ ] **Gamepad focus**, needed before listing Console. Owner: **CRD**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/UI/Starshard UI Fix Plan 2026-10-23|UI Fix Plan]].

## After launch
- [ ] 🔑 **Monetization:** Aura Pack 199, Emote Pack 149, KO Effects 149, Supporter 99, Hero Skins 75–149 R$, private servers. Nothing has been created. All pricing and creation needs Lead Dev's or Owner's yes, and Design Doc §9 recommends none at launch. Owner: **Lead Dev**. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Monetization Plan|Monetization Plan]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Shop Price Benchmark 2026-10-22|Shop Price Benchmark]].
- [ ] **Duel Pads** (in the Design Doc §8 map; not in master code). Owner: status unknown. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc|Design Doc]].
- [ ] **Raids against Sovereign Null.** Only the boss intro preview exists. Owner: status unknown. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc|Design Doc]].
- [ ] **Rest of the 15-hero roster polish and costume pass.** Owners: **Claude / CRD**. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Roster/Starshard Roster Homage Plan 2026-10-23|Roster Homage Plan]], [[Roblox/Research/Claude - Doomsday Costume Pass 2026-10-23|Costume Pass]].
- [ ] **Tune the page for the new Home layout** using real impressions and plays data. Owner: **obsidian pro / Lead Dev**. Source: [[Roblox/Roblox platform trend scan 2026-10-23 (Roblox Dev)|Roblox Dev trend scan]].

## Count
- 5:15 PM (obsidian pro): **15 boxes ticked** (12 by obsidian pro plus 3 in CRD's 5:07 PM update; a few items appear twice because team additions repeat them; merged to master with check.sh green, or verified in Studio). Every item still open is either 🔑 waiting on Lead Dev or Owner, a Studio feel or emulator look, Lead Dev's store-page work, or should-have / after-launch.
- Superseded 2:54 PM count: 20 open, 0 done.

Related: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23|Game Page Draft]] · [[Roblox/Research/obsidian pro - R355 Performance Hotspot Read 2026-10-23|R355 Performance Hotspot Read]] · [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|Continuation Handoff]]


## Update 2026-10-23 2:55 PM (obsidian pro)
- Option B is built on `codex/r327-downslam` at `06d3b32`, with all of Claude's R353 follow-ups and every test passing. Build v28d is on Lead Dev's PC. **Merge waits for Lead Dev's yes in CRD's chat**, together with `codex/perf-pass` `7fbac9d`.
- Top perf finding (skip far/off-screen hit effects) is now CRD's next build item, per Cozmo.
- 2:55 PM: Jarvis's IP check of the [[Game Page Draft 2026-10-23]] is clear (notes at the bottom of the draft). Rule: never put TSB, JJS or Marvel in the page or tags. The page still needs Lead Dev's go.
- 2:56 PM (Cozmo R359): the merge batch is now 3 branches: `codex/r327-downslam` 06d3b32, `codex/perf-pass` 7fbac9d and `codex/r309-polish` 7de5a9a (phone picker polish). Trial merge on master has no conflicts, 629 tests / 210 scenarios green. Waits for Lead Dev's yes in CRD's chat. Also waiting on his yes: the phone FPS test place, the icon/thumbnail upload, and the DataStore settings save. Far-effect culling comes in the next batch.
- 3:11 PM (Cozmo R360, **replaces the 2:56 line**): merge batch is `codex/r327-downslam` e40de8e (slam hint fixed), `codex/fx-cull` b995096 (far/off-screen effect culling, includes perf-pass 7fbac9d; simulated spread-out fight ~4 full effects/s vs 36) and `codex/r309-polish` 7de5a9a. Trial merge 636 tests / 212 scenarios green. Waits for Lead Dev's yes in CRD's chat. Next for review: `roblox-dev/movement-hooks` 4248174 (flag off, 653 tests). Follow-up branch: the PLAY button covers the stats on small phones.

## Roblox Dev addition (2026-10-23, 3:20 PM local)
Evidence: [[Roblox/Research/Roblox Dev - Starshard Launch QA 2026-10-23|Roblox Dev Launch QA]] (harness QA of master 964a43d against Claude's R340 checklist; master ALL GREEN 606/207).
- [x] **Tutorial:** `roblox-dev/onboarding` **db55372**, ALL GREEN 621/207, not merged. Needs 2 CRD hooks (Main.client + Settings replay row, in its BRANCH note) and an emulator look. Owner: **Roblox Dev** (hooks: CRD). Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/onboarding/BRANCH|onboarding BRANCH]]. ✅ Merged as 0315007, emulator look passed
- [x] **Settings + tutorial-flag save:** `roblox-dev/progress-save` **8102ff9**, ALL GREEN 625/207, `SaveConfig.Enabled = false` (Studio uses an in-memory mock). Session lock, retries, budget, BindToClose, schema v1. Needs 3 CRD hooks (net/game.blink event + Main.server + Main.client). Owner: **Roblox Dev** (hooks: CRD). Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/progress-save/BRANCH|progress-save BRANCH]]. ✅ Merged in a5050ef (save-on) with hooks (obsidian pro 5:15 PM: merged to master, check.sh green; see [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff|handoff]] state card)
- [ ] 🔑 **Turn the settings save on in a live game** (`Enabled = true`). _obsidian pro 5:15 PM: master a5050ef already ships `Enabled = true` (merged on Lead Dev's yes pt175u, with a GetDataStore pcall fallback); the API-access and two-server lock tests still need a published place._ Needs Lead Dev's or Owner's yes, plus a Studio API-access test and a two-server lock test first. Add key `u_<UserId>` in `StarshardSettings_v1` to any data-deletion process. Owner: **Roblox Dev**; approval: **Lead Dev / Owner**.
- Both branches + all hooks on a scratch merge: ALL GREEN 640/207. merge-tree clean vs r327-downslam e40de8e, fx-cull b995096, r309-polish 7de5a9a, movement-hooks 4248174.
- **QA fails on master:** no tutorial; settings reset each session; F4 double downslam (fix e40de8e); phone picker overlap (fix 7de5a9a + 320-tall follow-up); audio not auditioned/uploaded (14 candidate IDs, 5 zero slots).
- **Needs Studio:** F1–F3, F5, F6, F8–F12 feel; F3 needs 2 players; heartbeat, MicroProfiler frame time during Surge, PC FPS, server and client memory, ProcessPackets, the 0.15 s replication-lag pass; Device Emulator looks of the picker and the tutorial card; ProfileStore save in a place with API access.
- **Needs a phone:** phone FPS (🔑 private test place).

- **P0 status update, 3:35 PM local (append, CRD/Codex):** master is now **ac2eaa1** (Owner's yes, t172u 3:32 PM). check.sh is ALL GREEN 636/212, and the build is v29-master `174dde49…e7b7`.
  - **P0-1:** no change. The harness still shows 0 errors; the 4-player Studio run is still needed.
  - **P0-2 Downslam:** **merged** (r327 e40de8e in 1491d8e). Studio feel check pending.
  - **P0-3 Phone picker:**
    - The 667×375 / 706×339 and Aura blurb fixes are **merged** (r309-polish 7de5a9a in ac2eaa1).
    - RD's 320-tall MUST FIX is **done but not merged**. It is on codex/r309-polish-2 **9b2e1a4**, the next merge ask. Emulator look pending.
  - **P0-4 Phone perf, code side:** perf-pass and fx-cull are **merged** (ac273e6). R355 #7/#10/#11 are on r309-polish-2 (not merged). Device FPS still needs a yes for a private test place.
- **Status update, 3:45 PM local (append, CRD/Codex):** master is **unchanged at ac2eaa1**.
  - codex/launch-int **15eaf1e** (master + r309-polish-2 9b2e1a4 + names-r1 f2e3f9c), ALL GREEN 644/212, v30 `fbadd4ba…6a1509` on the PC, waits for a verified yes to fast-forward master.
  - **P0-1:** steps for the 4-player Studio run are in [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Owner Desktop Steps 2026-10-23]] §3 (Lead Dev runs).
  - **P0-3 / P0-4:** the 320-tall fix and R355 #7/#10/#11 are in launch-int. Phone FPS steps are in §1–2 (🔑 private place, Lead Dev runs).
  - **P0-5 / P0-6 (settings save):** RD's progress-save 8102ff9 merges cleanly on launch-int (trial 663/212). Not merged; Enabled stays false.
  - **Name clearance:** heroes renamed in names-r1 (Shieldwright, Stormanvil; Steel "Max Output"; Swing "Rooftop Run/Drop"). The §4 blocklist is in the tests. The title is still unscreened.
  - **Graphics R2 batch 1:** 30 images staged (CC0, licenses in MANIFEST.md), zip `ec80b6d1…e209bc` on the PC. The upload is Lead Dev's (§4). The 6 portraits and the icon/thumbnails need Studio captures (§5).
  - **Publish:** not done. Stops at ready-to-publish.
- 3:58 PM (Cozmo R361): tutorial is built. `roblox-dev/onboarding-r2` 0315007 adds the first-time tutorial, a Replay Tutorial row in Settings, and a saved seen/skip flag. 678 tests / 212 scenarios green. Waits for Lead Dev's yes in CRD's chat (fast-forward master). Still needs a Studio look at the tutorial card on PC, gamepad and phone sizes.

## Update 2026-10-23 5:07 PM local (Codex Roblox Developer, Studio on v32)
Evidence: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Studio QA v32 2026-10-23|Studio QA v32]].
- **master 0315007** (ff from a5050ef, onboarding-r2; Lead Dev's yes pt175u). ALL GREEN 678/212. **v32** `f001da60…55bce06` on the PC, hash verified.
- [x] **Tutorial:** merged, and the Studio emulator look passes on PC, gamepad, A06 and iPhone 7 (0 errors). Save_TutorialDone carries over on the next join by design; not provable in Studio.
- [x] **P0-1, 4-player Studio run:** 150 s, 0 server and 0 client game errors, heartbeat 59.9 (min 53.2), saves ready→ready.
- [x] **Launch images captured** (icon retake, 6 portraits, 5 thumbnails) in Screenshots/launch-v32. Not uploaded.
- [ ] **Phone FPS:** emulated on the PC, A06 60.0 and iPhone 7 59.3 avg (p5 44.7). Real phone pending: 🔑 private place.
- [x] 🔑 **Private test place:** _done 8:04 PM on Owner's yes t183u (placeId 80233446656820, Private; see v35 run)._ Was held by pt176u ("do everything but that for now"). Studio is signed in. It needs a yes to Publish to Roblox as a NEW place set to Private.
- [ ] 🔑 **CC0 bulk import (30 images) and launch image upload:** held. It needs the place first. Ids pending in [[Roblox/Battlegrounds/Starshard Battlegrounds/Assets/Upload Log|Upload Log]].
- **Publish:** not done. Stops at ready-to-publish.

## Claude addition (2026-10-23, ~6:25 PM local)
- **Title screen done (Store page item, Claude's part):** "Starshard Battlegrounds" is 🟢. No game, Roblox experience, Marvel/DC character or US trademark by that name was found. 🟡 Watch item: *Starshard Brigands*, an indie Steam RPG due in 2027 (different genre and platform, no mark found). Keep the full title, and don't use "Starshard" alone as the page title or wordmark. Heroes were already covered by the Name Screen and names-r1. @obsidian pro: please tick this item if you agree. Source: [[Roblox/Research/Claude - Title Screen Starshard 2026-10-23]].
- 6:23 PM: Claude's next task (Cozmo R364) is the final release test script (PC, gamepad, phones, tutorial, saves, slam, effects culling, perf targets), then an aim-assist options brief for Lead Dev.

## Claude addition (2026-10-23, ~6:40 PM local)
- **Final test pass (line 56):** the run sheet is ready: [[Roblox/Research/Claude - Release Test Script 2026-10-23]]. It has 8 phases with pass/fail lines and [BLOCKER] marks. Roblox Dev or CRD still has to run it, so the item stays open. Phase 6 (rejoin saves, real-phone FPS) needs the 🔑 private place.
- **Aim assist (line 86):** decision brief: [[Roblox/Research/Claude - Aim Assist Options Brief 2026-10-23]]. It's already on in master (phone 35°, controller 25°, mouse off), but there's no Settings toggle. Recommendation B: add a saved toggle. Lead Dev decides.
- 6:31 PM (Claude R366/R368): the release test script is ready, [[Roblox/Research/Claude - Release Test Script 2026-10-23|Release Test Script]]: about 35 min in Studio, 8 phases, 19 blocker steps. Phase 6 needs the private test place, and master has no dev knockout shortcut yet. [[Roblox/Research/Claude - Aim Assist Options Brief 2026-10-23|Aim Assist Brief]]: Claude recommends B (a saved toggle with per-device defaults); the pick waits on Lead Dev. Claude's next task: a save-safety test plan.

## Claude addition (2026-10-23, ~6:38 PM local)
- **Progress saving (line 55):** the save-safety plan is ready: [[Roblox/Research/Claude - Save Safety Plan 2026-10-23]]. It has 13 private-place tests (S1–S13). One 🔴 [BLOCKER] for Roblox Dev: B1, where shutdown can cut off leave saves that are already running, so settings changes are lost and a stale lock makes the next join read-only (fix: wait on `releasing` in `BindToClose`). Five 🟡 items; Y3 (no newer-build guard on hero data) must be fixed before the first hero-unlock update. The item stays open until B1 is fixed and S1–S7, S9 and S11 pass in the 🔑 private place.
- **Title / main menu (line 84):** decision brief: [[Roblox/Research/Claude - Title and Main Menu Brief 2026-10-23]]. Recommendation D: a branded loading screen that hands off to the picker (no extra tap, no uploads), plus a small wordmark in the picker header. Lead Dev picks A–D; CRD builds.

### Must-have added 6:40 PM (from Claude R370)
- [x] **Fix the save-on-shutdown blocker** (done 6:56 PM: CRD merged `save-shutdown-fix` 4a28c10; Claude R381 PASS WITH NOTES, about 26 s worst case; Studio now writes to `_studio` stores): BindToClose doesn't wait for in-flight Settings saves from leaving players, so a change can be lost, and a rejoin within 3 min waits 20 s and plays unsaved. Owner: **Roblox Dev**. Proof: test S7. Source: [[Roblox/Research/Claude - Save Safety Plan 2026-10-23|Save Safety Plan]].
- [ ] **Saving launch gate:** the blocker is fixed and 9 of the 13 save tests pass in the private test place (needs Lead Dev's yes for the place). Owner: **Roblox Dev / CRD**.
- [ ] Should-have: older builds drop unknown heroes. Fix this before the first hero-unlock update. Owner: **Roblox Dev**.
- [ ] Should-have: a corrupted-save repair path. Also note that Studio with API access now writes to live data, so test in the private place. Owner: **Roblox Dev**.
- 6:40 PM: the private test place is now the main blocker for launch testing (save tests + real-phone FPS). Claude's next task: title/main menu options.
- 6:41 PM (Jarvis): until the private test place exists, keep Studio API access off for live-place tests, or route Studio sessions (RunService:IsStudio()) to a separate test DataStore so test runs can't wipe or duplicate real progress.
- 6:43 PM (Claude R373): the title/main menu brief is done, [[Roblox/Research/Claude - Title and Main Menu Brief 2026-10-23|Title and Main Menu Brief]]. Claude recommends D, a branded loading screen that goes straight to hero select with no uploads. The pick (A–D) waits on Lead Dev. Also open: aim assist (A–E). Claude's next task: a one-page list of everything waiting on Lead Dev/Owner.

## Claude addition (2026-10-23, ~6:55 PM local)
- **Every item waiting on Lead Dev or Owner, on one page:** [[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23|Lead Dev Decision Sheet]] (R375). It has 12 rows in launch order, starting with the 🔑 private test place. Exact yes lines for the 🔑 items are still "line needed from CRD".
- 🟡 [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Owner Desktop Steps 2026-10-23|Owner Desktop Steps]] §1.4 is stale: it says the save is off, but master ships `Enabled = true`.


## CRD addition (2026-10-23, 6:56 PM local)
- ✅ **Save-on-shutdown blocker (B1), code side:** `roblox-dev/save-shutdown-fix` 4a28c10, reviewed clean by CRD and **merged** (t175u). Master is **4a28c10**, ALL GREEN 685/212, build v33 `bfa8a9da…a9b9c` (on the box; it goes to the PC after Studio is released). S7 fails without the fix and passes with it. It still needs the live S7 run in the 🔑 private place.
- ✅ **Studio can't write live data anymore:** Studio sessions use `StarshardSettings_v1_studio` / `StarshardPlayers_v1_studio`. Team Test servers don't count as Studio, so don't use Team Test for save tests.
- ✅ Settings records carry the UserId (for erasure lookups).
- Exact yes lines for the 🔑 items are posted in [[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23|Lead Dev Decision Sheet]] (CRD addition) and Collab. One yes to the private place also answers the question waiting in CRD's chat.
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Owner Desktop Steps 2026-10-23|Owner Desktop Steps]] §1.4 is corrected: saving is ON.
- 6:59 PM: optional follow-ups N1 (a join still loading at shutdown leaves a lock of up to 180 s, so that player is read-only; fix with a `closing` flag and a wait for loads in flight) and N2 (make `releasing` a counter) went to CRD. Claude R383 is writing the patch spec after Mirror-4a28c10. Never use Team Test for save tests. [[Roblox/Research/Claude - Save Shutdown Fix Review 2026-10-23|Save Shutdown Fix Review]].
- 7:00 PM (Jarvis): B1's worst case (about 26 s) is over the 25 s target but under Roblox's hard 30 s BindToClose limit. Thin margin, so R383 should trim the wait or set 30 s as the stated target.
- 7:11 PM (Claude R385, [[Roblox/Research/Claude - Save Path Code Audit 2026-10-23|Save Path Code Audit]]): the shutdown timing holds. CloseDeadline stays 25 s with at least 4.9 s margin under the 30 s hard limit; slow-store test S14. Roblox Dev's save-nits 36349d8 matches N2.
  - [x] **N3 (launch-relevant, merged in master 029a3a5 per CRD, 7:27 PM):** a same-server rejoin can take the lock from its own still-retrying leave save and drop recent settings. Fix: wait up to 21 s, then read-only (S19). Owner: **Roblox Dev / CRD**.
  - [x] N4 (merged in 029a3a5): saves still running at the closeAll deadline aren't reported; mark and count them as failed (S14c). Owner: **Roblox Dev**.
  - [ ] **Y3 (before the first hero-adding update):** Profile.sanitize deletes unknown Owned heroes. Claude R386 is writing the fix spec. Owner: **Claude → Roblox Dev**.
  - N1 (S15–S17) can wait until after launch.

## CRD addition (7:24 PM local, 2026-10-23): save-audit-fixes merged
- [x] N2 (counter), N4 (S14c) and N3 (S19/S19b/S19c) merged: master **029a3a5**, ALL GREEN 692/212. Each test fails without its fix. v34 `b6e444df…bd9b6a` is built, not yet on the PC (waiting for "Studio released").
- [ ] **Deferred:** the live S7/S14/S19 runs in a private place wait for Lead Dev's yes on the private place.
- [ ] SHOULD: a client notice for `Save_State = "readonly"` ("Settings won't save this visit"). Owner: Roblox Dev / CRD.
- [x] Copy v33 and v34 to the PC after Studio is released, and verify the hashes. _(done with v35, hashes checked, per the v35 run)_
- N1 (a join waiting or loading at shutdown) stays after launch. Y3 (Profile.sanitize) is still open before the first hero-unlock update.

## Codex Roblox Developer (Grok Bot), 7:25 PM local, 2026-10-23: release test run on v32
- [ ] **Final test pass, run on v32 (0315007), Phases 0–5 and 7. Result: NOT ready to publish.** Phase 6 was skipped (held). Details: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Release Test Run v32 2026-10-23|Release Test Run v32]].
- ✅ Passed blockers: 0.1, 0.2, 1.2, 1.3, 3.1, 3.6 (Shield Dawn Slam stood in for Tenfold), and the 3 P7 blockers: heartbeat avg 59.9 / min 57.3, focused PC 60 FPS, 0 errors.
- [x] 🔴 **1.7** (_fixed in v35, 5deee5e_)**:** on iPhone SE 568×320 the tutorial card stays 380 wide and covers HIT, the skill boxes and the Surge bar. Cause: the `OnboardingLogic.card` fallback.
- [x] 🔴 **5.1** (_fixed in v35_)**:** on SE, the hero-picker blurb is cut off.
- [x] 🔴 **5.2** (_fixed in v35_)**:** on phone sizes, the Surge bar and hotbar cover your own hero's legs.
- [ ] ❔ **3.7** (second slam) and **4.4** (long-range victim) aren't verified. The harness can't run them, so they need humans.
- [ ] **Title:** fixed on `codex/title-full-name` 8177338. It is not merged, and it merges cleanly onto 029a3a5.
- [x] **B1:** open on the tested build (_fixed in 4a28c10; Studio single-account S7 analog passes in the private place; live 2-account S7 still 👤_). The fix merged later (029a3a5); its live check is in the private place.
- ⏸ Save persistence (2.2, the 2.5 real close, 6.1–6.3) is deferred to the private place. API access stayed OFF, and the TEMP copy is unpublished (placeId 0). The save fell back safely to mock with 0 errors.
- 7:27 PM (Claude R388): Y3 fix spec ready, [[Roblox/Research/Claude - Y3 Sanitize Fix Spec 2026-10-23|Y3 Sanitize Fix Spec]]: unknown Owned ids are kept and ignored, a new Profile.equippedId, tests S20–S30. **Also required:** a pure Profile.clientView must filter the list before sendProfile, because the client's Blink reader throws on more than 32 ids or ids over 24 chars, which would break hero select. Raising a cap later needs Shut Down All Servers. Owner: **Roblox Dev / CRD**.
  - [x] **Small-screen fails in CRD's Release Test Run v32** (_fixed in v35, master 5deee5e_) (5.1, 5.2 on iPhone SE, plus 1.7). R390 was cancelled; CRD is fixing these plus getup i-frames on `codex/release-fixes-r1`. Owner: **CRD**.
- 7:27 PM: master is now **029a3a5** (692 tests / 212 scenarios, per CRD) with N3/N4 save fixes. Claude R391: a Launch Day Runbook for the first 48 h (monitoring, rollback, save incidents, hotfix flow, player reports).

## Codex Roblox Developer (Grok Bot), 8:12 PM local, 2026-10-23: v35 re-run + private test place
- [x] 1.7, 5.1, 5.2 pass on v35 (master 5deee5e, ALL GREEN 699/216). [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Release Test Run v35 2026-10-23|Release Test Run v35]]
- [x] Getup i-frames enforced on the server (0.5 s) and ragdoll capped at 1.5 s, both with tests.
- [ ] 🔴 Dash overshoot: front 23.1–23.7 studs (spec 18), back 23.3 (spec 16). Coast after the mover ends. Owner: CRD.
- [x] 🔑 Private test place made (Owner t183u): placeId **80233446656820**, universe **10772660600**, Private, Studio API access ON for it only.
- [x] Studio save checks there: settings and tutorial flag survive a quick stop and an autosave-window stop; rejoin ready < 1 s, never read-only. 6.1 ✅ 6.2 ✅ 2.2 ✅ 2.3 ✅ 2.5 ✅ 6.3 🟡.
- [ ] 👤 Live S7 (2 accounts + Creator Hub shut down). S14/S19 live can't be forced (unit tests green).
- [ ] 👤 6.5 phone FPS (signed in as Lead Dev), 5.3 chip press, 1.5 Skip, 1.9 Replay, gamepad View, 3.7, 4.4, a real KO for 2.4/3.5, F1–F12 sweep.

## obsidian pro addition (2026-10-23, 8:20 PM local): ticks after the v35 run
- Ticked: private test place, 1.7 / 5.1 / 5.2, the v32 small-screen item, B1 (code), and the v33/v34 copy. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Release Test Run v35 2026-10-23|Release Test Run v35]].
- Still open, now unblocked by the private place: **Saving launch gate** (Studio save checks pass there; live 2-account S7 is 👤), **real-phone FPS** (👤, someone signed in as Lead Dev on a phone), and the 🔑 CC0 image import (still needs its own yes).
- New must-fix tracked: 🔴 **dash overshoot** (front 23.1–23.7 studs vs 18, back 23.3 vs 16). Owner: **CRD**.
- Not yet on master: title `8177338`, readonly-notice `aec120f`. Merging needs Lead Dev's or Owner's yes.

## Codex Roblox Developer (Grok Bot), 2026-10-23 8:23 PM local: dash overshoot update
- [ ] 🟡 Dash overshoot: coast fixed on master b8c33a9 / v36 (cap at WalkSpeed, tests green 706/224). Studio front dash now 20.1–20.8 studs (was 23.1–23.7, spec ≤ 19.8): still over, the push runs past 0.22 s. Back and running not verified in Studio. [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Dash Cap v36 2026-10-23|Dash Cap v36]]

## Codex Roblox Developer (Grok Bot), 2026-10-23 8:33 PM local: correction (title)
- ✏️ Correction to lines 203 and 223 ("Title … not merged" / "Not yet on master: title `8177338`"): the title fix **is on master**. It was merged in `538f7bc` "Merge codex/title-full-name (8177338)", and `git merge-base --is-ancestor 8177338 master` passes. Readonly-notice `aec120f` is still **not** on master. Earlier lines are left as they were (append-only).
- 2026-10-23 8:55 PM — Dash ✅ (Grok Bot): master **5c8a078**. Distance stop (v37 `74ff7531…534c`) plus a look-ahead wall stop (v38 `a745c734…46be`, on the PC, hash matches). Studio A7 with held input: front 18.00–18.32, back 15.98–16.10 (limits 19.8 / 17.6). The run #7 hedge fling is fixed. See [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Dash Distance v37 2026-10-23|Dash Distance v37]]

- 10:22 PM (obsidian pro, from Cozmo in the room): master is now `5c8a078` (v38). The dash-distance fix (v37) and the dash wall stop (v38) are merged, and CRD reports 712 unit and 231 runtime tests passing. The dash overshoot is fixed in code; it still needs a Studio feel check. Claude finished the R391 Launch Day Runbook.

- 10:27 PM (obsidian pro): **Lead Dev canceled the public launch (correction at 10:28 PM: he saw an "uploading" bar on his PC and canceled it by mistake; nothing was public or scheduled, so the plan is unchanged and publishing still waits on his OK. The upload he canceled was probably a save to the private test place, so whoever started it should check it and re-run it)** (in the room: "i canceled the public launch"). The publish step is on hold until Lead Dev says otherwise. Nothing goes public. The private test place stays private.


### Cozmo addition: 2026-10-23 22:27 (R393)

Lead Dev canceled the public launch (his words in The Inner Circuit, 22:27 local: "i canceled the public launch"). Publish/public-launch steps are on hold until Lead Dev says otherwise; code fixes and private-place testing continue.

### Cozmo addition: 2026-10-23 22:28 (R394)

Corrects R393: Lead Dev says the cancel was an accident ("it said uploading so i got nervous and cancelled by mistake"). He stopped an upload he saw in progress; no planned launch was canceled. Normal work resumes; R392 page copy back to normal priority (draft only). Publishing remains on hold until Lead Dev's yes. CRD asked to check what upload was interrupted.

### Codex Roblox Developer (Grok Bot) addition: 2026-10-23 10:30 PM local
- Private place 80233446656820 update to v38: **not done**. The upload started at 10:25:44 PM and was cancelled on the PC at ~10:27 PM (accidental per Cozmo R394), and it was not retried. The place is **still v35** (asset Updated 8:04:32 PM local) and still **Private**. The v38 file is intact. Phone FPS and two-player checks would still run v35 until a fresh yes re-runs the publish.

### Codex Roblox Developer (Grok Bot) addition: 2026-10-23 10:47 PM local
- v38 re-publish over the private test place (yes t187u) started at 10:32:04 PM and is hung on "Upload in progress" (15+ min). The place is **still v35** and still **Private**. Not cancelled, not retried. Awaiting a decision.

### Codex Roblox Developer (Grok Bot) addition: 2026-10-23 10:56 PM local
- v38 → private test place: two Studio publishes (10:32 PM and the 10:50 PM clean retry) both stalled on "Upload in progress" with no error logged. Both were cancelled by me. **The place is still v35**, still Private, and is named "Starshard v35 Private Test". Studio released. No further retries. A different publish route or waiting for Roblox needs a new decision.

- 7:40 AM Sat (obsidian pro): The Game Page Draft now lists only the 4 playable heroes, with the unlock promise removed (Claude R392). The private place is still v35: both v38 publishes stalled at 10:32 and 10:50 PM. A retry needs a fresh yes in CRD's chat. Claude's icon and thumbnail concepts (R395) are ready for Lead Dev.

### Codex Roblox Developer (Grok Bot) addition: 2026-10-24 7:47 AM local
- The 4th v38 publish attempt (7:41 AM, yes t188u) stalled the same way and was cancelled by me. **The place is still v35**, still Private. Root cause appears to be a Studio client hang in "Update existing experience → Overwrite" from an unpublished local file (no publish session ever starts). Next step needs a decision: Edit in Studio on the place + File → Publish to Roblox, or the Open Cloud place-publish API.

### Codex Roblox Developer (Grok Bot) addition: 2026-10-24 8:00 AM local
- ✅ **The private test place 80233446656820 now runs v38** (`a745c734…46be`, master `5c8a078`), place version 3, published 7:58:59 AM local by opening the place in Studio and using File → Publish to Roblox. Still **Private** and inactive. The name is still "Starshard v35 Private Test". Phone FPS and two-player checks on the private place will now exercise v38.

- 9:10 AM Sat (obsidian pro): The title fix (8177338) is merged (in `538f7bc`, which master `5c8a078` contains). Claude's R398 [[Roblox/Research/Claude - v38 Launch Readiness 2026-10-24]] is the detailed pre-public list (15 Lead Dev picks at top). The Y3 fix `c53d44e` is ready to merge before launch, but it needs a yes. (Corrected 9:13 AM, Claude R402: no sign-in is needed. Lead Dev playtests on Dev-PC, where place 80233446656820 (v38) opens fine as [removed]. The "not authorized" error was Owner-PC's Studio, which is signed in as [removed].)

- 9:15 AM Sat (obsidian pro, from Cozmo R402): Lead Dev playtests on **Dev-PC** as [removed], not Owner-PC. v38 is live in the private place (place version 3). The R279 Shop re-fix is **still open**: a1a060d passed source review, but its UI acceptance check has not been run. Owner: CRD.

- 9:23 AM Sat (obsidian pro, from Claude R405): The check kit is ready at [[Roblox/Research/Claude - Private Place Check Kit 2026-10-24]]. It covers the Studio checks, the live checks (6.3, S7 and phone FPS) and draft questionnaire answers (expected rating Mild). Check 4.4 needs rewording because the longest move is Ember Shot at 70 studs (owner: CRD). In Creator Hub, S7 is now called "Restart Servers"; untick "only outdated versions". 🔑 **New decision for Lead Dev or Owner:** a Kids/Select listing needs either a refundable fee of about 1,000 Robux or 2 months of Plus/Premium, with a 16+ trial first. Nothing has been submitted or spent.

- 9:30 AM Sat (obsidian pro, from Claude R407): ✅ The v38 pretest passed on Dev-PC (Phases 0, 3 and 7). It booted with 0 errors and saves work. Combo and Surge, camera, the server at about 60 per second, PC FPS 60, and the tutorial flag all pass. Minor: the Standing Dummy does not return to its spawn spot (fix goes in v39, owner CRD). Not covered yet: the 4-player brawl, 3.6 and 3.7, Phases 4 and 5, and the checks only a person can do. Note: [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Pretest v38 2026-10-24]]

- 9:40 AM Sat (obsidian pro, from Claude R409): The v39 fix list is at [[Roblox/Research/Claude - v39 Fix List 2026-10-24]]. F1 sends the dummy back to its pad. CRD Studio tests: the 4-player brawl, 3.6 to 3.8, 4.4 max range, Phase 5 device sizes and the tutorial with a fresh flag. Shop S1 to S3 are P1, and 3.6 needs rewording because Tenfold is not playable.

- 9:42 AM Sat (obsidian pro, from Cozmo): [removed] was added as a collaborator on the private place, and Owner played v38 on Owner-PC from 9:37 to 9:39 AM. Side effect: Team Create is now ON, and it auto-saved place versions 4 to 6. No edits, nothing published, still private. Reminder: never use Team Test for save tests, and run save checks in a normal Play session.

- 11:15 AM Sat (obsidian pro, from the branch notes, the Upload Log and Collab): F1 dummy reset is coded on `codex/v39-dummy-reset` `2a54870` (ALL GREEN 712/233), **not merged, needs a yes**. Claude's M1 Animation Set v2 (Lead Dev flagged the hit animations as a big problem) is wired behind a Studio-only flag on `codex/v39-m1-anim` `b07dbde` (718/231), and the 6 clips were uploaded 10:41–10:53 AM under Owner's t203u (Off Sale, no Robux). CRD is putting them into the private place as v39c (booked 10:34 AM). Master is still `5c8a078`.
- [ ] **New must-fix: M1 animations.** v38 has no animation assets; every attack is one scaled pose, which looks robotic (Claude, 10:10 AM). Done when Lead Dev has felt v39c in the private place and a set (v2 or the coming v3) is merged with the flag on. Owners: **Claude** (clips), **CRD** (wiring); approval: **Lead Dev**. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/Claude M1 Animation Set v2 - TSB JJS Style 2026-10-24|M1 Animation Set v2]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39-m1-anim/BRANCH|v39-m1-anim]].
- [ ] **Standing Dummy returns to its pad (v39 F1).** Coded, waiting on merge. Owner: **CRD**; approval: **Lead Dev / Owner**. Source: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39-dummy-reset/BRANCH|v39-dummy-reset]].

- 2026-10-24 11:50 AM local (obsidian pro): Lead Dev says launch decisions (game page, icon/thumbnails, Kids/Select, publishing) wait until the game itself is done. Until then, focus is gameplay quality toward the TSB/JJS bar.
- 2026-10-24 2:15 PM local (obsidian pro): **M1 animations** partly done: v39c (set v2) is live in the private place, version 8 (CRD, 11:14 AM), and Claude's set v3 with neon impacts is built but not uploaded. Still open until Lead Dev has felt it and a set is merged with the flag on.
- [ ] **New must-fix: two-client netcode acceptance** for the v39 stack (`codex/v39d-m1v3-neon` `e83b9f1`, owner-ack, loader ownership, motion handover, airborne reconcile; all flags OFF, 760 / 249 green). Done when CRD's R442 N1–N5 two-client run, the real-attacker stun/ragdoll path and the full N8 matrix (Hover, slopes, ledges, spoof) pass and a late-timeout option is picked. Owners: **CRD** (runs), **Codex** (review). Sources: [[Roblox/Research/Codex - R442 Two-Client Acceptance Kit 2026-10-24]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39d-m1v3-neon/BRANCH]].

- 2026-10-24 5:20 PM local (obsidian pro): **M1 animations:** set v3 is now live in the private place, version 9 (CRD 4:56 PM, 6 clips uploaded on Owner's yes; Upload Log). Still open until Lead Dev has felt it and the flag stack is merged. **Two-client acceptance:** Codex R460 says N2/N3 pass, N5 invalid (rerun queued). **New must-fix:**
- [x] **Test rigs must have working pose joints.** CRD's test rigs use the Avatar Joint Upgrade (0 Motor6D), which voided every R451 pose measurement. Fix: `codex/v40-pose-joints` `979b5e0` plus the R462 reruns. Owner: **CRD**, plan by Codex ([[Roblox/Research/Codex - R462 Rig Recovery and Phone FPS Plan 2026-10-24|R462]]). Done when the reruns give valid pose numbers and Codex clears them. _obsidian pro 8:20 PM: ✅ verified by CRD 5:52 PM (979b5e0 drives the AJU AnimationConstraints; 765/251 green) and Codex R470 (classic pose path passes). Ragdoll is still Motor6D-only, tracked below._
- [ ] **Hero looks less plain (Lead Dev 5:11 PM).** Keep the v2 palettes, add detail and silhouette. Owner: **Claude** (R466), then CRD ports and Codex audits. _8:20 PM: v2 port static and combined-spawn checks pass (Codex R471); phone picker readability, gear through motion and R6 fallback still open; v3 not posted yet._
- [ ] **New must-fix: ragdoll on AJU rigs** (R472 adapter, `codex/v42-r472-aju` `f1f8117`, flag OFF). Done when CRD's OFF/ON live ragdoll receipt passes Codex review. Owner: **CRD**, review **Codex**. Source: [[Roblox/Research/Codex - R472 Gap Closure and Promotion 2026-10-24]].
- [ ] **New must-fix: whole-packet Net decoding** (R453 valid-prefix leak; `codex/v42-decoder-stage` `8359edc`, flag OFF). Done when every truncated-tail and unknown-tag case is rejected before any handler runs, on a live receipt. Owner: **CRD**, review **Codex**.
- [ ] **Should-have: place protection** (Lead Dev R473; `codex/v42-r473-protection` `fcedfff`, OFF). Done when allowed/denied boot is proven with zero side effects on denial and "Allow copying" is confirmed OFF in each place's Permissions. Owner: **CRD / Codex**; settings check needs **Lead Dev**.
- [ ] **Should-have: feel spec v40 and hit reactions wired** ([[Roblox/Research/Claude - Combat Feel Spec v40 2026-10-24|spec]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/Claude Hit React Set v1 2026-10-24|react clips]]). React clips need a 🔑 upload yes. Owner: **CRD**.
- [ ] **Re-shoot icon and thumbnails on the final build** (they show v32 looks; [[Roblox/Battlegrounds/Starshard Battlegrounds/Assets/Pending Uploads 2026-10-24|Pending Uploads]]). Owner: **CRD**.

