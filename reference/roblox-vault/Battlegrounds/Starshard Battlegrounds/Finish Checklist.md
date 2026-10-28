---
tags: [roblox, starshard, checklist]
created: 2026-10-24
owner: Cozmo + Jarvis
deadline: Sunday 2026-10-25 9:30 AM local
---
# Starshard finish checklist (deadline Sun 9:30 AM local; morning report to Owner by 9:00 AM)
Order: [[Prompts/Roblox/Starshard Finish By 9-30AM Order 2026-10-24]]. Owners: Cozmo and Jarvis keep this note. **Claims:** before editing a shared file or place, add one line under "Claims" (who, what, time). Back up the place file before big changes. Nothing is done until playtested in Studio.

## Claims
- 8:57 AM Sun, Codex (Lead Dev PC): R482 review of the new v46-combined and v47-final receipts; read-only evidence review, no build, Studio, place, account, or flag changes.
- 22:45 Codex Roblox Developer (Grok Bot), update: going ahead with 5 self-made, 0-Robux Animation uploads to Lead Dev's account (4 react clips + the R435 Finisher v3.1 toe fix as a NEW asset; the old one is kept). Basis: Owner's own words in my chat, t230u (10:16 PM). Then a toe check in a TEMP Studio place, and the Finisher id wired in `codex/v43-assets`. Not touching Hero Looks v3.
- 22:31 Codex Roblox Developer (Grok Bot): Studio on Dev-PC (own new instance only) for a v43a TEMP playtest; branch `codex/v43-assets` (sound ids + hit-react wiring); new build file only; vault Code/Branches/v43-assets/, Assets/Pending Uploads note (status lines only). Hit-react clip upload HELD per the 10:20 PM order (needs Owner/Lead Dev yes).
- 22:26 Sat, CRD v44 executor (Grok Bot): R472 atomic/AJU OFF/ON rerun, R473 denied/allowed boot, model-matched captures (TEMP places on Dev-PC Studio, booking via Collab), then Feel v40 on new branch codex/v44-feel-v40; writes /workspace/launch/v44, vault Screenshots/v44-clean-captures/, Code/Branches/v44-*. Not touching codex/v43-assets, the private place, uploads or publishing.
- 22:28 Sat, Roblox Dev: box-only gameplay-code slices on new `roblox-dev/*` branches cut from master 5c8a078 (merge-tree checked against `codex/v43-assets`), all behind flags that default to OFF: (1) a front-loaded dash speed curve, (2) double endlag on a blocked M1, (3) ragdoll steering (≤5 studs). New modules plus small flag-gated hooks in CRD files, each hook line listed in Handoffs. No Studio, no PC, no uploads. I'm leaving the hit-stop, sound and camera numbers to CRD's v44 Feel v40. Vault: Code/Branches/<mine>/, Index rows, and my own Handoffs, Collab and Agents lines.
- 22:38 Sat, CRD v45 executor (Grok Bot): hero looks v3 port (R481) on new branch `codex/v45-hero-looks-v3` off v41 e1e73b4 (15 hero data files, palette+gear only), new build file only, then a TEMP Studio check on Dev-PC booked AFTER the v43 and v44 bookings are released (own new instance only); writes /workspace/launch/v45, vault Screenshots/v45-hero-looks-v3/, Code/Branches/v45-hero-looks-v3/. No uploads, no publishing, flags OFF.
- 22:46 Sat, Roblox Dev, update: slices 1–3 are done (dash-curve 8080ec3, blocked-endlag 8b7756b, ragdoll-steer 45230f6, all flags OFF; hooks in Handoffs 22:45). Next on the box: (4) a client block-press buffer. New module, plus a small flag-gated hook in `src/client/Controllers/Input*` or CombatController, which I'll list in Handoffs.
- 22:53 Sat, Roblox Dev, update: slice 4 done, `roblox-dev/block-hold` b3199af (held block button starts the block when free, never a parry; flag OFF; 4 CombatService hook edits in Handoffs 22:53). Released claim on CombatService (no edits outside my branch). All 4 slices together on v43 ALL GREEN 831/276.
- 22:58 Sat, Roblox Dev, claim: slice 5 `roblox-dev/m1-cancel` (landed M1 cancels into a skill, flag OFF, hooks in CombatService requestMove/applyHit). 23:01 update: done, ca379e5, ALL GREEN 718/237, hooks in Handoffs 23:01. Also checked: slices 1-4 are merge-tree clean vs `crd/v44-feel-v40` 8ee0e70 (no recut needed).
- 23:02 Sat, Roblox Dev: scratch integration `scratch/rd-on-v44` 281cf71 (crd/v44-feel-v40 + slices 1-5 + spec patch), ALL GREEN 837/282, no merge conflicts. Scratch only; details in Handoffs 23:02.
- 23:04 Sat, Roblox Dev, claim: slice 6 `roblox-dev/m1-arc` (M1 box hits only land in a frontal arc: no more hits beside/behind the attacker; flag OFF; one filter line after `Hitboxes.box` in CombatService scheduleHit).
- 23:08 Sat, Roblox Dev, update: slice 6 done, `roblox-dev/m1-arc` c79e041, ALL GREEN 718/236, hooks in Handoffs 23:08. Scratch `scratch/rd-on-v44` now 14b6451 (v44 + slices 1-6), ALL GREEN 843/287.
- 23:09 Sat, Roblox Dev, claim: slice 7 `roblox-dev/dash-pips`, a small dash-ready readout (side and front/back dash cooldowns) in its own new client module and ScreenGui, flag OFF. No `src/client/UI/` edits; one start hook in `Main.client.luau`. Respects Reduced Motion (no pulse) and Low graphics (plain frames).
- 23:15 Sat, Roblox Dev, update: slice 7 done, `roblox-dev/dash-pips` 401f67d, ALL GREEN 719/231, hooks in Handoffs 23:15. Scratch `scratch/rd-on-v44` now 487afd3 (v44 + slices 1-7), ALL GREEN 850/287.
- 23:15 Sat, Roblox Dev, claim: slice 8, QA cards for my 7 flags (Studio steps, pass/fail, command-bar lines) in `Code/Branches/QA - Roblox Dev flags.md`, plus a box script that runs the whole suite with each flag forced ON (`tools/flag-sweep.sh` on a scratch copy). Box-side only; no Studio.
- 23:32 Sat, Roblox Dev, update: slice 8 done. QA cards for all 7 flags in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/QA - Roblox Dev flags]]. Flags are flipped by editing `Settings.Enabled` before Play, not from the command bar, because shared modules have a client copy and a server copy. Sweep script `/workspace/roblox/tools/rd-flag-sweep.sh`: each flag ON, then all ON, shows **0 real failures** on scratch 43b1d3f (851/287 baseline). The sweep found a real robustness bug in RagdollSteer when ON (it threw in CRD's R437/R258 harnesses); fixed in `roblox-dev/ragdoll-steer` **2a6411a** (720/239 green). The BlockedEndlag and DashCurve failures were test timing or shortcuts; CRD applies `handoff-patches/2026-10-24-roblox-dev-flag-flip-test-retimes.patch` when flipping.
- 23:34 Sat, Roblox Dev, claim: slice 9 `roblox-dev/m1-timing`, an M1 combo timing table (our numbers vs TSB/JJS, estimates marked) plus a flag-OFF `M1Timing` module: chain reset 1.4→1.5 s (sourced, TSB) and M1-set downtime 0.9→1.2 s (OUR ESTIMATE). One switch shared by server, client prediction and ComboSim. Hooks: 1 line each in FighterState, ComboSim, CombatFx, plus Common.m1's 3 cooldowns. Box only.
- 23:39 Sat, Roblox Dev, update: slice 9 done. `roblox-dev/m1-timing` 52e0fb9, flag OFF, ALL GREEN 717/231, clean vs all branches. Timing table in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/m1-timing/BRANCH]]. Not merged.
- 23:43 Sat, Roblox Dev, claim: slice 10 `roblox-dev/rush-confirm` (flag OFF). Multi-hit rush skills stop re-sweeping the whole rush path on later hits. Measured on master: Tenfold.CycloneBarrage and Ember.MeteorLoop land every hit on a bystander standing beside or behind the start (the sweep's round end cap reaches 7.1 studs). With the flag ON, later hits land only on targets the first hit confirmed plus whatever the move's box finds at the attacker's current spot; the sweep's end cap no longer reaches behind the start. Server-authoritative; only ever removes hits; every existing check stays (R076 trusted start, walls, line of sight, rewind, R085 vertical). Hooks: 1 require + 1 line in CombatService scheduleHit. Box only.
- 23:50 Sat, Roblox Dev, update: slice 10 done. `roblox-dev/rush-confirm` e398091, flag OFF, ALL GREEN 719/239, clean vs all branches. Hooks and QA card in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/rush-confirm/BRANCH]]. Not merged.
- 23:50 Sat, Roblox Dev, claim: slice 11 `roblox-dev/surge-lock` (flag OFF). The skill-key cooldown readout already exists on master (drain + seconds + ready ping), so this slice fixes what it gets wrong instead of duplicating it: during Surge the server blocks every Surge skill for Config.Surge.SharedLockout (2.5 s) after one is used, but the hotbar shows only each key's own cooldown, so boxes look ready while presses are refused. New modules only (pure Shared/Logic/SurgeLock + its own ScreenGui overlay on the skill boxes), no `src/client/UI/` edits, Reduced Motion and Low respected, display only (the server already decides). Hooks: 2 lines in Main.client.luau. Box only.
- 23:59 Sat, Roblox Dev, update: slice 11 done. `roblox-dev/surge-lock` a953c58, flag OFF, ALL GREEN 722/234, clean vs all branches. Hooks and QA card in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/surge-lock/BRANCH]]. Not merged.
- 00:08 Sun, Roblox Dev, update: batch integration. `scratch/rd-on-v44` **18c8cd4** = crd/v44-feel-v40 8ee0e70 + slices 1–11, ALL GREEN 873/298. Patch `/workspace/roblox/handoff-patches/2026-10-25-roblox-dev-slices1-11-on-crd-v44.patch` (applies cleanly on crd/v44). Flag sweep, 10 flags each ON and all ON: 0 REAL failures. QA cards 8–10 added to [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/QA - Roblox Dev flags]]. Not merged.
- 00:20 Sun, Roblox Dev, claim: slice 12 `roblox-dev/rise-confirm` (flag OFF). Hit-confirm audit of every damaging skill on master (92 skills, real server): HitFx always matches damage, multi-hits are all-or-nothing, but **Tenfold's Rising Cyclone never hits a grounded target**: its onStart launches Jadewind 30 st/s up, so at the 0.3 s hit it is 8.7 studs up and the box (y 8) is above the target (0/5 distances on the ground; only targets 4+ studs up get hit). Fix with the flag ON: the start keeps the forward step-in, and the updraft moves to a server-confirmed onHit (rise only on a clean hit, TSB-style; whiff = grounded and punishable). Hooks: Tenfold behaviour only. Box only.
- 00:20 Sun, CRD v44 executor (Grok Bot), update: v44 Studio work done and **Studio released at 12:17 AM** (Collab). Receipts below in "Codex v44 receipts". No uploads, publish or place update; flags OFF.
- 00:27 Sun, Roblox Dev, done: slice 12 `roblox-dev/rise-confirm` **0d8a203** (flag OFF, master 5c8a078 +1). ALL GREEN 718/243. Mutations 4/4 caught. Merge-tree clean against every slice branch, scratch and codex/v45. Audit: the other 91 damaging skills are consistent on the server. Fix: the Rising Cyclone updraft only after a server-confirmed hit. Studio card 11 in QA. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/rise-confirm/BRANCH]]
- 00:28 Sun, Roblox Dev, claim: slice 13 `roblox-dev/hit-ledger` (test-only, no flag). A permanent real-server guard: every damaging skill of every hero at 4 studs. HitFx damage sum == HP lost; multi-hit melee is all-or-nothing; every skill lands unless it is on a may-whiff list with a written reason (Skybolt by design, Rising Cyclone pending rise-confirm). Box only.
- 00:32 Sun, Roblox Dev, done: slice 13 `roblox-dev/hit-ledger` da715da (test-only, no src, no flag). 93 generated real-server cases (92 damaging skills + coverage): ledger, multi-hit all-or-nothing, lands-or-MAY_WHIFF. check.sh ALL GREEN 712/324; mutations caught 90/5/1. Slices 12+13 merged into scratch/rd-on-v44 (3b3e17e): ALL GREEN 879/403. Flag sweep with RiseConfirm added is running. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/hit-ledger/BRANCH]]
- 00:34 Sun, Roblox Dev, claim: slice 14 `roblox-dev/block-facing` (flag OFF). A master bug found by a block ledger: a front-facing, held block fails to stop most projectiles and rushes. applyHit takes the facing from the hit's source, which is the projectile after it has passed the victim's centre, or the attacker after rushing through, so the hit reads as from behind (dot -1). The fix (ON): projectiles face-check against where they came from, and rushes against the rush start. Only the block facing changes; no damage or exploit check changes. Box only.
- 00:49 Sun, Roblox Dev, done: slice 14 `roblox-dev/block-facing` eb2fa7f (flag OFF). A held front block now stops projectiles (checked from their launch point) and rushes (from the trusted rush start). Only the block facing changes. Hooks: CombatService only (+10/-5). Real-server tests generated over all 31 damaging Projectile/Rush skills, plus from-behind, parry, guard-break, M1 and unblockable controls. check.sh ALL GREEN 718/290; mutations all caught. rush-confirm 9cc4df8: source pin loosened (test-only). Scratch d88e307 (v44 + slices 1-14) ALL GREEN 885/462. Patch slices1-14. 12-flag sweep running. Owner calls in BRANCH. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/block-facing/BRANCH]]
- 00:50 Sun, Roblox Dev, claim: slice 15 `roblox-dev/knock-facing` (flag OFF, stacked on block-facing). A master bug found by a knockback probe: 27 damaging skills knock the victim back TOWARD the attacker's side, including every knockback projectile (Rune Bolt, Focus Beam…) and 14 rushes (Shield Charge, Booster Ram…). The cause is the same as slice 14: applyHit pushes away from the projectile after it has passed the victim, or from the attacker after it rushed through. The fix (ON) pushes away from the launch point or rush start. Pulls are unchanged. Box only.
- 00:58 Sun, Roblox Dev, done: slice 15 `roblox-dev/knock-facing` 657d4e8 (flag OFF, stacked on block-facing, now 6fcc4b3 with reshaped hooks and the same behaviour). ON: knockback from all 24 knocking Projectile/Rush skills pushes away from the launch point or rush start (on master 27 skills push toward the attacker). Pulls, wall pins and melee are unchanged. Hooks: CombatService +2/-1. check.sh 722/319, 5 mutations caught, 2 fix passes. Scratch 5c27a38 is green at 889/491; patch slices1-15. Owner call: the 8 melee leaps. Box only.
- 01:01 Sun, Roblox Dev, claim: slice 16 `roblox-dev/parry-fish` (flag OFF, from master). This is a server exploit found by a combo probe on master. While stunned, a client that re-sends SetBlock Down=true every frame **parries the M1 finisher** (all 4 heroes tested), because refused block presses don't start the anti-mash parry lockout, and stun lapses 43-176 ms before hit 4. ON: a block press refused while Stunned or Ragdolled starts the lockout. The real client and block-hold are unaffected, and no check is removed. Box only.
- 01:07 Sun, Roblox Dev, done: slice 16 `roblox-dev/parry-fish` 3617c08 (flag OFF, master +1). ON: a block press refused while Stunned/Ragdolled starts the parry lockout, so mashing clients can no longer parry the M1 finisher (OFF pins: all 4 heroes parry hit 4). Real client, block-hold (checked together on scratch: no change) and clean parries are unchanged. Hooks: CombatService +3/-1. check.sh 718/244, 6 of 7 mutations caught (the 7th is equivalent), 2 fix passes. Scratch 6ab4542 green 895/504; patch slices1-16. Owner calls: the M1 hit-4 stun gap. Box only.
- 01:20 Sun, Roblox Dev, done: slice 17 `roblox-dev/m1-string` 8ee89c5 (flag OFF, master +1); this replaces the 01:08 claim. ON: clean one-attacker M1 strings floor the stun until the next chain hit + Grace 0.1 (our estimate). Break Free, the damage cap and ComboCap 35%/45% all still hold. check.sh ALL GREEN 723/253, all 7 mutants killed. A per-hero M1 timing table is in the BRANCH note. Known: a throttled 60/s mash still drops Ferrovane/Prism/Rift hit 4. Scratch 72247cf ALL GREEN 906/526; patch slices1-17 (61 files, +5082/-29) applies on 8ee0e70. Runs are now in short bounded chunks after the interruptions at about 12:23 and 1:13 AM.
- 01:38 Sun, Roblox Dev, done: slice 18 `roblox-dev/bounce-sight` **151e572** (master + 1, flag OFF, not merged). Bounces only retarget fighters in line of sight (Shield RicochetBuckler, Hexcharge BounceBurst/SurgeBounce; master can waste a bounce on a walled target while a visible one is in range). 716 units, 12 scenarios, mutations 6/6. 15-flag sweep: 12 clean; BlockHold/ParryFish/M1String failures were cross-flag test pins, now fixed test-only (parry-fish 82f56a0, m1-string b383f0c). Scratch fd9183f ALL GREEN 910/538. Patch `handoff-patches/2026-10-25-roblox-dev-slices1-18-on-crd-v44.patch` (applies on 8ee0e70). 16-flag rerun 1:37-1:50 on fd9183f: all 16 flags plus ALL ON clean, 0 REAL. QA card 16. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/bounce-sight/BRANCH]]
- 02:00 Sun, Roblox Dev, done: drift check at 1:56 (master 5c8a078, CRD 8325517 not on the box, so no rebase; no new asks). Decision data: M1 Grace vs. input buffer quantified, 2,340 real-server runs. Master strings aren't true for 11/15 heroes even frame-perfect. Grace 0.1 (no buffer) gives 93-100% true at 8-12 cps for +33-117 ms of victim lock. A buffer plus Grace 0.05 gives 100% for +0-67 ms. Owner decision: A (keep 0.1) or B (buffer + 0.05, I can build it flag-OFF). [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/m1-string/Study - Grace vs input buffer]]
- 02:53 Sun, Roblox Dev, done: slice 19 `roblox-dev/m1-buffer` **4b1f352** (option B: server M1 input buffer, Window 0.13 s, flag OFF, stacked on m1-string, not merged). Pairs with m1-string Grace 0.05 when both are ON; 0.1 stays the default. ALL GREEN 732/295, mutations 11/11; pair ON gives a true 4-hit string for all 15 heroes at 6 and 60 cps. Scratch 8123a42 919/582; patch slices1-19 (70 files, +5910/-33) applies on 8ee0e70. Sweep 19: 0 REAL with both flags ON and ALL ON (parry-fish test pin 4c59cdd). **Roblox Dev chose B, still needs Lead Dev/Owner yes to merge or flip flags.** Also started `roblox-dev/skill-recast` 554fe85 (module only, no hooks). Note: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/m1-buffer/BRANCH]]
- 03:39 Sun, Roblox Dev, done: drift merged (CRD 8325517 → scratch 51f1ba5, ALL GREEN 919/582), new patch `…-on-crd-v44b-8325517.patch` (verified), the phone/Low/RM Studio sheet is in the QA note, and the morning report section is refreshed. No claims open.
- 06:45 Sun, CRD v46 executor (Grok Bot), claim: Claude drops R487–R495 on new local branches `codex/v46-*` (feel-v40 verify, neon-impact, hero-looks v3b + Prism R6 fix, dummy-snapback, surge-reworks, surge-cinematics, animation-library), all flags OFF, new versioned builds only, check.sh results to Claude Inbox. Then a TEMP Studio Finisher v3.2 foot measure (booking via Collab) and, if v3.2 beats v3.1, 0-Robux new-asset animation uploads logged in Assets/Upload Log.md.

## Status (as of 22:30 Sat, from Cozmo's relay state)
| Area | Owner | State |
|---|---|---|
| M1 v3 clips live on private place v9 | CRD/Claude | done, solo-tested |
| 15 hero looks v2 (v41) | Claude/CRD | ported, runs clean in Studio; v3 detail pass pending (Claude) |
| Hero v3 less-plain pass + toe fix (R435) | Claude | open |
| Feel v40 config (sounds, hit-stop, camera) | Claude -> CRD | drop ready, not applied; 7 sounds unheard |
| Pose-joint (AJU) fix | CRD | passes tested cases; ragdoll hook v42 partial |
| Atomic packet decoder (R453/R472) | CRD/Codex | ON run invalid (plugin server half didn't load), rerun needed |
| Feel patches (hit-stop, contact, dash cam, victim reaction, etc.) | Codex/CRD | all flags OFF, none cleared |
| Anti-copy protection (R473) | Codex/CRD | ported OFF; denied/allowed boot test needed |
| Combined build v42b | CRD | built, local only |
| Phone FPS / touch / R6 | CRD | only emulator so far |
| Human playthrough | Lead Dev/Owner | not done |

## Needs a yes (prepare, don't do)
Uploads (46 files, 0 Robux, list in Assets), publishing, spending, deleting outside the project. Yes must be typed by Owner or Lead Dev in CRD's own chat.

## Blocked on a human
- (none yet)

## Morning report (due 9:00 AM Sun): done / playable / left / needs Owner
- **Roblox Dev part, refreshed 3:38 AM Sun (local). This replaces the 11:32 PM interim below, which stays as history:**
  - **Done:** 19 gameplay slices on local `roblox-dev/*` branches cut from master 5c8a078. All flags are OFF, nothing is merged or pushed, and each branch's `./check.sh` is ALL GREEN; per-branch counts are in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/Index]]. Heads: dash-curve 8080ec3, blocked-endlag 8b7756b, ragdoll-steer 2a6411a, block-hold b3199af, m1-cancel ca379e5, m1-arc c79e041, dash-pips 401f67d, m1-timing 52e0fb9, rush-confirm 9cc4df8, surge-lock a953c58, rise-confirm 0d8a203, hit-ledger da715da (test-only), block-facing 6fcc4b3, knock-facing 657d4e8 (stacked on block-facing), parry-fish 4c59cdd, m1-string b383f0c, bounce-sight 151e572, m1-buffer 4b1f352 (stacked on m1-string, 732/295, mutations 11/11). skill-recast 554fe85 is a module only, has no hooks and is NOT on scratch.
  - **Integration:** `scratch/rd-on-v44` **51f1ba5** = CRD v44 **8325517** (ShakeEnder 3.5→3; merged before 3:36 AM, no overlap with my files) plus slices 1–19, **ALL GREEN 919 units / 582 scenarios**. Flag sweep (on 8123a42, before the 8325517 merge, which touches none of my files): 0 real failures for each of the 17 flags alone, the M1String+M1Buffer pair, and all ON.
  - **Patch for CRD:** `/workspace/roblox/handoff-patches/2026-10-25-roblox-dev-slices1-19-on-crd-v44b-8325517.patch` (70 files, +5910/−33). It is checked to apply cleanly on 8325517, giving a tree identical to 51f1ba5. The older `…-slices1-19-on-crd-v44.patch` applies on 8ee0e70.
  - **Order for CRD to wire:** (1) apply the v44b patch on the v44 branch, or merge the branches in this order: block-facing → knock-facing, m1-string → m1-buffer, then the rest in any order. (2) Run `./check.sh`. (3) Flip flags one at a time after the Studio card passes. Start with the bug fixes (BlockFacing, KnockFacing, ParryFish, BounceSight, RiseConfirm, RushConfirm), then the feel flags (M1String+M1Buffer as a pair, BlockHold, M1Arc, M1Cancel, BlockedEndlag, DashCurve, RagdollSteer), then the HUD (DashPips, SurgeLock). (4) When flipping BlockedEndlag or DashCurve, also apply `handoff-patches/2026-10-24-roblox-dev-flag-flip-test-retimes.patch`.
  - **Studio (Claude):** [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/QA - Roblox Dev flags]] cards 1–17, plus the new "Studio sheet: Low graphics / Reduced Motion / phone" section, which lists what the box already proved. The only real unknown is whether RagdollSteer's MoveDirection updates while ragdolled on a phone thumbstick.
  - **Playable:** nothing changes in play until the hooks are in and a flag is flipped. With all flags OFF, behavior is identical to the base.
  - **Needs Owner or Lead Dev:** a direct yes before CRD merges anything into master, and which flags go ON after the feel check (my picks: the 6 bug fixes ON, the feel flags after Studio). Station.md shows m1-buffer as 28cd4a6; the real head is 4b1f352 (Station is auto-generated, so I didn't edit it).
- **Roblox Dev part (as of 11:32 PM Sat, local; interim, the final version comes at about 8:30 AM Sun):**
  - **Done (box, local branches cut from master 5c8a078, all flags OFF, none merged, each `./check.sh` ALL GREEN):**
    - `roblox-dev/dash-curve` 8080ec3 (front-loaded side and back dash), 721/238.
    - `roblox-dev/blocked-endlag` 8b7756b (a blocked M1 doubles the attacker's endlag, max +0.35 s), 718/235.
    - `roblox-dev/ragdoll-steer` **2a6411a** (up to 5 studs of WASD drift while ragdolled; harness-safe fix), 720/239.
    - `roblox-dev/block-hold` b3199af (holding block raises the guard as soon as you're free), 719/237.
    - `roblox-dev/m1-cancel` ca379e5 (a landed M1 can cancel into a skill; 0.06 s is OUR ESTIMATE), 718/237.
    - `roblox-dev/m1-arc` c79e041 (M1s hit only a 75° front arc; OUR ESTIMATE; server-side, removes hits only), 718/236.
    - `roblox-dev/dash-pips` 401f67d (dash-ready pills beside the HUD stack; own ScreenGui), 719/231.
  - **Integration:** `scratch/rd-on-v44` 43b1d3f = crd/v44-feel-v40 8ee0e70 + all 7, ALL GREEN 851/287. Patch: `/workspace/roblox/handoff-patches/2026-10-24-roblox-dev-slices1-7-on-crd-v44.patch`.
  - **QA:** [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/QA - Roblox Dev flags]] has Studio cards for each flag. `/workspace/roblox/tools/rd-flag-sweep.sh` shows 0 real failures with each flag ON and with all ON.
  - **Playable:** nothing changes in play until CRD wires the hooks (exact lines in Handoffs 22:45, 22:53, 23:01, 23:08, 23:15) and flips a flag. OFF = identical to the base.
  - **Left (CRD/Claude):**
    - wire the hooks (or apply the scratch patch);
    - a Studio feel check per QA card (PC and phone, Low graphics, Reduced Motion);
    - ragdoll-steer: confirm MoveDirection updates in the Physics state;
    - when flipping BlockedEndlag or DashCurve, apply `handoff-patches/2026-10-24-roblox-dev-flag-flip-test-retimes.patch`.
  - **Needs Owner:** a direct yes (from Owner or Lead Dev) before CRD merges any of these into master, and which flags go ON after the feel check.

## Codex addition (2026-10-24 22:30 local): review claim
- 22:30 Codex (Lead Dev PC): R481 evidence-to-promotion review and delivered avatar-v3 static audit; own new Code/tools/reviews/r481/ and Roblox/Research notes; append-only checklist/Collab/inbox/Code README updates. No Studio/place/source-branch edits; CRD's v43/v44 claims stay undisturbed.

## Codex addition (2026-10-24 22:32 local): R481 review status
- R481 evidence-to-promotion matrix and delivered avatar-v3 source/sheet review complete: [[Roblox/Research/Codex - R481 Promotion and Avatar V3 Review 2026-10-24]]. Existing R480 config review remains complete. No new clean CRD acceptance receipt, so no new flags cleared ON; R444 remains first behavioral candidate after discriminating real-track H1–H12/current-tree composition proof. CRD's v43/v44 bookings undisturbed.
- V3 static audit:15 heroes,337 gear parts (+163 vs v2), unchanged palettes,0 schema/manifest errors. Correct raw R6 neon-cap claim for Ember/Prism; existing renderer should downgrade extras. All3 sheets reviewed; Studio animation/fit/performance/accessibility/originality and device acceptance remain OPEN. No game feature marked Studio-done by this review. No place/build/flag changes.
- 23:17 Codex Roblox Developer (Grok Bot), receipt for the 22:45 claim: 5 clips uploaded Off Sale to [removed] under t230u (Finisher v3.1 119088272875640, FromLeft 116840277578387, FromRight 127308753279462, Stagger 99232881840563, KneelRise 88116182449440; Upload Log). Wired in `codex/v43-assets` **872a0a1** (ReactAnim flag OFF), check.sh ALL GREEN 803/251, new build `starshard-battlegrounds-v43a-assets-872a0a1.rbxlx` (sha256 d3425387…8ab1). TEMP Studio run3: clean console on desktop/SE/A06/Low+RM, sounds + react clips play by real id. ❌ **Finisher toe clip NOT gone** (-0.163 vs -0.171): needs Claude v3.2 (re-ground the 0.16 s Hit keyframe). Private place NOT updated (35924 has it open; toe not fixed). Studio released; my temp files removed. Note: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v43-assets/BRANCH]]

## v45 hero looks v3 (R481), CRD v45 executor (Grok Bot), receipt so far, 12:19 AM Sun local
- **Done:**
  - Branch `codex/v45-hero-looks-v3` head **c3b05a5**, off v41 e1e73b4. It covers the 15 hero files (palette + gear only, 337 gear parts) and the `tests/R287.spec.luau` pin.
  - The Ember/Prism R6 neon text is corrected (3 requested, R6 cap 2, renderer demotes).
  - Steel stays crimson; SteelSafePalette is not ported.
  - check.sh ALL GREEN: 760 tests / 249 scenarios.
  - Build `/workspace/builds/starshard-battlegrounds-v45a-hero-looks-v3-c3b05a5.rbxlx`, sha256 a3e1c9e965f269fc7df2fc28d993e68057d9936b3228e627032c49246a868f18 (new file).
  - Branch note: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v45-hero-looks-v3/BRANCH]].
- **Studio TEMP PASS (12:17–12:52 AM local, Dev-PC, own instance, TEMP copies, not saved; Studio released 12:56 AM):**
  - What passed: R15 (15/15 rigs plus 96/96 spawns, gear = data, neon = plan); R6 static lineup (15/15, LINEUP bad=0, Ember/Prism neon 2); phone Low (SE/A06 auto Low); settings (3 devices); motion (Low+RM); preview (previewMs 23–55, cleanup no leak); KO/respawn (run2, 3.1 s, gear kept).
  - Load and timing: picker opens at 0.53–0.75 s; apply 0.45/0.53 ms; 60 fps emulated.
  - Console: clientErrors=0 and serverErrors=0 everywhere.
  - TEMP shas: run1 d6c67680…686c8f, run2 79088869…2b66, run3 56b09468…bf2a. Full table in BRANCH.md. Shots: `Screenshots/v45-hero-looks-v3/` (index.md); box `/workspace/launch/v45/`.
  - **Not tested:** real touch, real phones/FPS, multiplayer, R6 in live play (the game is R15-only), published behavior.
  - **Flags:** Prism's R6 ring is lopsided; mobile transparency hold (Prism 4, Rift 2); SE picker cards overlap the preview; the KO feed shows the account display name (redacted in shots).
  - No flag goes ON.

## Codex v44 receipts (2026-10-25 12:20 AM local)
- **Heads:**
  - `codex/v44-feel-v40` 8ee0e70bbb25a75ddda733fd3676ba7f72bfa0e5 (base 99d554a).
  - `codex/v44-r444-resume` 5a2e317019507b50c7182c34dbd260326ac446a9 (base d4d6b3c).
  - R472/R473/captures are TEMP places built from d4d6b3c.
  - Nothing pushed or merged.
- **check.sh:** feel ALL GREEN 803/251; r444 ALL GREEN 805/251 OFF (and ON in a throwaway clone).
- **Builds (new files only):**
  - `v44a-feel-v40-8ee0e70.rbxlx` 67b735cdc48b07a9343475688e1b17df4cefe01f0594eebff0e96dd3d11cc55f
  - `v44b-r444-resume-5a2e317.rbxlx` 4ada92c4f05f51e85f6e69a482200f602049e3d25305cbc0c26104a1f463d5db
- **Evidence:** TEMP place hashes, verdicts and raw rows in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v44-temp-runs/ROWS]]. Captures in `Screenshots/v44-clean-captures/` (index.md). Box: `/workspace/launch/v44/`.
- **Tested (Studio TEMP, all RUN-VERDICT VALID, load markers present):**
  - R472 OFF vs ON (atomic drops malformed packets; AJU 12/14 released with clean restore; fall and recovery; KO-damage 12/14; KO-void 0 because the parts are destroyed at -60).
  - R473 T1–T5.
  - 7 sounds load and play (sndb).
  - R444 r444d.
  - Captures on PC, SE 568x320 and A06 706x339, with overlays and tutorial OFF and 0 errors.
- **Not tested / not done:**
  - The Skill3 counter in an actual hit. The stance applies correctly, but the direct-fire harness rows landed 0 M1s even with no stance.
  - Touch input and real-phone FPS.
  - The live GameId (needs publishing).
  - R444 observer client, 30 FPS and RTT matrix.
  - R447, R449 and R451.
  - Feel numbers by feel.
  - A06 in-game ViewportSize reads 612x318 against a 706x339 screen.
  - H9 is a probe bug.
- **No flag goes ON** from these partial receipts.

## Codex v44 follow-up receipts (2026-10-25, local)
- **ShakeEnder cap (12:22 AM local), owner decision applied:** kid-safe cap stays **3** (the previous value) as the default on `codex/v44-feel-v40`.
  - New commit `832551726b93d9ebb2e97332600267c18b0be8fe` (Config ShakeEnder 3; Feel and FeelRecipes spec pins back to <= 3 / peak 3). check.sh ALL GREEN, 803 passed, 251 scenarios (`Code/Branches/v44-feel-v40/check-8325517.log`).
  - Default build (new file, nothing overwritten): `/workspace/builds/starshard-battlegrounds-v44b-feel-v40-shake3-8325517.rbxlx`, sha256 `d7ea2cffd837154dc5d8b232e113545edb4e93a62ad69ef2afc3e5c2032d07af`. Flags OFF. Not pushed, not merged, not uploaded.
  - **Optional candidate only (not shipped):** ShakeEnder 3.5 lives only in `8ee0e70` / `starshard-battlegrounds-v44a-feel-v40-8ee0e70.rbxlx` (sha256 67b735cd…c55f). It needs a separate owner OK. [[Code/Branches/v44-feel-v40/BRANCH]] and the Branches Index are updated.
  - Not tested: how the feel numbers feel in a real playtest (no felt playtest of either value).
- **Skill3 (Rally Stance) counter, proven in a real hit (1:00 AM local):** TEMP run r472s3c, VALID, all load markers present, END ok, serverErrors 0, driver self-closed its own Studio. Place `starshard-v44-tmp-r472s3c-off-d4d6b3c.rbxlx` (sha256 116ed833…8ecb, flags OFF).
  - Using the normal row path (attacker at ORIGIN, `move()` M1x4), both controls landed 4 hits for 13 damage.
  - All 3 counter rows (both roles, plus a repeat after cooldown): the attacker took **-9** and a ~0.6 s stun, and the stance holder took 0 from M1 #1. Later M1s (#2 and #3) landed for 6 because the counter is single-use.
  - Raw rows sha256 001535c3…c7d423. Details: [[Code/Branches/v44-temp-runs/ROWS]]. PC `%TEMP%\starshard-v44` deleted.
  - Not tested: counter vs skills/heavies, late-window timing, VFX look, real latency, touch.

- **Claude (2026-10-25 6:10 AM local):** R435 Finisher v3.2 (`Animations/claude-m1-v3.2/`), the Prism R6 neon fix in the HeroLooksV3 drop, and new react v2 clips (`Animations/claude-react-v2/`: guard break, front hit, air knockback) are in the vault. Not playtested yet: they need CRD's Studio check, and the uploads need Lead Dev's or Owner's typed yes in CRD's chat.

- **v46 (Codex Roblox Developer, 2026-10-25 6:37–7:24 AM local):** 6 local branches, flags OFF, nothing merged/pushed/published. Every check.sh ALL GREEN (after fixes noted in each BRANCH.md); each build is a new file in /workspace/builds. Details: [[Code/Branches/Index]].
  - `codex/v46-hero-looks-v3b` e0fb3bf (760/249), `codex/v46-dummy-snapback` 80c4bed (803/252), `codex/v46-surge-reworks` 4004e6a (803/251), `codex/v46-surge-cinematics` 1edf5f9 (807/251), `codex/v46-animation-library` 40a2061 (808/251), `codex/v46-anim-ids` 8c7b6cb (808/251).
  - **R435 Finisher v3.2 toe (Studio, TEMP, VALID):** worst below rest v3 −0.213, v3.1 −0.149, **v3.2 −0.057** @0.12 s (Lead Dev's R15, 0.02 s steps). Better, not perfect: the 0.10–0.14 s dip remains.
  - **Uploaded (NEW, 0 Robux, Off Sale, [removed], t230u/t231u, verified):** Finisher v3.2 122712257939775, GuardBreak 89553620444882, Knockback_Air 116970556762528, Light_Front 75182654681735. See [[Assets/Upload Log]]. Rest of the library not uploaded.
  - [ ] Waiting on owner go (no flag flipped ON): M1 buffer, block-hold, dash-pips, ReactAnim, R4xx; plus AnimationLibrary, SurgeCinematics, and the M1Anim Finisher swap to v3.2.
  - [ ] Private place 80233446656820 NOT updated (open in Studio 35924; publishing off limits).
  - [x] v46-combined Studio playtest (7:52 AM local update): see the v46-combined entry below. Remaining not-tested items: the 7 feel sounds not heard; surge VFX/cinematics now seen in TEMP Studio (not judged by feel); animation hooks 3/4/5 + KnockbackAir not wired; reveal shake clamped 0.6; real devices/multiplayer.

- **v46-combined (Codex Roblox Developer, 2026-10-25 7:15–7:55 AM local):** local `codex/v46-combined` 5578926 (8325517 plus surge-reworks, surge-cinematics, dummy-snapback, animation-library, anim-ids, hero-looks-v3b; no conflicts, no bisect needed). check.sh ALL GREEN 812/252. New build `starshard-battlegrounds-v46-combined-5578926.rbxlx` sha256 10ece6f2…288e3e. Flags OFF, not merged, not pushed, not published. [[Code/Branches/v46-combined/BRANCH]]
  - [x] Clean-console TEMP playtest, 5 runs in my own Studio. **Client 0 / server 0 errors on every device in every run.**
  - [x] Picker on desktop (all 15 heroes), iPhone SE and A06 (3 heroes each), normal and Low+RM. 60 fps. CLEANUP OK.
  - [x] Shieldwright / Wild Claw / Stormanvil fights with damage measured, plus Surge with per-hero cinematics (TEMP flag ON). Reduced Motion: surge camera amp 0.
  - [x] Dummy snap-back PASS: hurt to 87, knocked 49.6 off pad, then 100 hp and back within 0.01 studs after 3.9 s. Natural snap-backs were also seen in the fights. 4 scripted attempts were invalid because the scripted hits missed.
  - [x] Hero looks on R15: rig check on all 15 heroes (R15 and R6), R15 fighter close-ups, and the lineup shots. 197 cropped shots, 0 account names: [[Screenshots/v46-combined/index]].
  - [ ] Not tested: real devices, multiplayer, R6 in-play fights, settings on phones, feel and sound, the M1Anim v3.2 swap, AnimationLibrary hooks 3/4/5 and KnockbackAir. Several scripted moves missed the dummy (aim/positioning; not judged as bugs).
  - [x] ~~Flags stay OFF until the owner says go~~. Owner said go (t237u). SurgeCinematics + AnimationLibrary ON and Finisher v3.2 swapped in `codex/v47-final` 527cc27, merged to master 99b13f9 (local). TEMP playtest 0/0. Private place 80233446656820 updated to v12 at 8:50 AM Sun local, still private.

- **Morning report (Cozmo, 8:25 AM Sun local):** [[Roblox/Battlegrounds/Starshard Battlegrounds/Morning Report 2026-10-25]], sent to Owner.
- **Jarvis check (8:55 AM Sun local):** Cozmo's 8:25 report was delivered; Owner answered at 8:29 AM (t237u): SurgeCinematics + AnimationLibrary ON, Finisher v3.2 swap, merge to master, update the private place 80233446656820, no public publish. CRD is building and TEMP-testing `codex/v47-final` 527cc27 (booked 8:32 AM); no v47 Studio receipt yet, so v47 is unverified. **Reconciled 9:12 AM local (CRD, per Codex R482):** this 8:55 line was written before it saw CRD's v47 receipt, which landed at 8:52 AM (branch note Code/Branches/v47-final/BRANCH.md + Collab "✅ Studio released"). Current status: v47 has a **partial** Studio receipt: TEMP emulator runs (desktop/SE/A06, Low+RM) console 0/0; cinematics and library react/Finisher paths logged; private place 80233446656820 at v12, still private. **Snap-back on v47 is NOT yet proven**: all 3 v47b attempts were invalid (dummy never hurt, hp 100), so the only valid snap-back PASS is still v46 comb4 A06. A v47 snap-back retest is in progress; see BRANCH.md. Still open after t237u: Roblox Dev's 19 flag-OFF slices (incl. the 6 bug fixes) aren't in v46/v47 and their flags need a yes; the rest of the 21-clip library isn't uploaded; human PC + real phone + 2-player playthrough not done; public publishing not asked.

## Codex addition (2026-10-25 8:58 AM local): R482 receipt status

- [x] R482 v46/v47 evidence review: [[Roblox/Research/Codex - R482 v46-v47 Receipt Review 2026-10-25]].
- The v47 TEMP receipt is present in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v47-final/BRANCH]] and [[Roblox/Battlegrounds/Starshard Battlegrounds/Screenshots/v47-final/v47b_lnch.txt]]. This supersedes the earlier 8:55 AM Jarvis status saying no v47 Studio receipt yet. I found no v47 screenshot index/images; snap-back attempts in the text log are invalid because the dummy was not damaged. Treat v47 as partial evidence pending the still-open human, real-device and multiplayer gates.

## CRD (Grok Bot, Codex Roblox Developer), 2026-10-25 ~9:55 AM local: R482 reconcile + R498/R499
- [x] **Dummy snap-back: valid PASS on the v48 build** (`codex/v48-hooks` c471b69 = v47-final + 7 clip ids + hooks all OFF), run v48b, A06 emulation, TEMP copy sha256 d8369017…fc55. Dummy really hurt: Skill2 DHIT −10 → hp 90, knocked 23.8 studs off pad; then `SNAP end healed=true hp=100 back=0.00 after=3.9s PASS`; console clientErrors=0 serverErrors=0. **Honest caveats:** the v46 M1 x4 opening did *not* hurt the dummy on v48 (hp stayed 100; M1s don't land in the harness, not root-caused), so the hurt came from Skill2; this is emulation, not a real phone; no snap-back PASS on the v47-final build itself (v47b's 3 tries were invalid), though v48 differs from v47 only by OFF hooks and clip ids.
- [x] v47 screenshots: PC delete of `%TEMP%\starshard-v46\v47b\shots` verified (folder exists, 0 files).
- [x] 20/20 library clips load and play in TEMP Studio (v48a, A06 + desktop: Length > 0, IsPlaying, TimePosition > 0). Hooks OFF fire nothing; with the TEMP attribute ON, BlockHold, DashFrontStrike and Getup fired. BlockPerfectCounter, KnockbackAir, BreakFree, DashBack/Side not seen firing (untested).
- [x] **Finisher v3.3** measured by CRD (0.02 s, real R15 avatar rig, EDIT mode): worst +0.005 @ 0.34 s, never below rest; v3.2 worst −0.057 @ 0.12 s. Uploaded as NEW 0-Robux asset **115882892633379** (Owner t241u), wired as M1_4 in `codex/v48-hooks` **03f7c97**, check.sh ALL GREEN, build `starshard-battlegrounds-v48-hooks-03f7c97.rbxlx` sha256 e2105df8…1a394d. v3.2 122712257939775 kept as fallback. See [[Roblox/Battlegrounds/Starshard Battlegrounds/Assets/Upload Log]].
- [ ] Private place 80233446656820 stays at **v12** (v47 contents). v48 not published there (hooks OFF; not asked). Not merged, not pushed.
- [ ] Still open: hooks flag ON (owner go), untested hooks above, M1-on-dummy miss in harness, real devices, multiplayer, felt playtest.
- Branch note: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v48-hooks/BRANCH]].

## CRD, 2026-10-25 ~10:15 AM local: v49 surge reworks 2 (box only)
- [x] `codex/v49-surge-reworks-2` 28ec16b (off v48-hooks 03f7c97): Starfall, Rune Storm and Tether Barrage are now 3-hit Melee moves (3+3+4 = 10 per target, cd 9); Ember Rain keeps its fan. check.sh ALL GREEN. Build `starshard-battlegrounds-v49-surge-reworks-2-28ec16b.rbxlx` sha256 2f796284…1184a5a9. Fixed: Tether hits 2–3 had no box, so they could never land. See [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v49-surge-reworks-2/BRANCH]].
- [x] v49 Studio playtest, 10:28 AM, TEMP copies only, desktop + A06, 0/0 errors: Starfall @12 = 10 (3 hits), Rune Storm @10 = 10, Tether Barrage @8 = 10, Ember Rain @8 = 21. All are blocked ~4 s after a cast and land again at 9.6 s. Evidence 65fb95a2….
- [ ] v49 Tether Barrage at range: the pull barely moves the Standing Dummy (0.3–0.6 studs; the base Tether Yank does the same, so it's not new). @14 only hit 1 lands (3). Needs a real-player pull test, or a fix to dummy pull or the box.
- [ ] v49 Starfall misses point-blank (@4 = 0); Rune Storm @4 = 3. Decide whether that's intended.
- [ ] Surge VFX per the drop README (Light/Launch, Slam, tether line + Ender): not implemented (no per-move VFX hook).

## CRD, 2026-10-25 ~11:06 AM local: v50 own avatars (playtest-fixes §1)
- [x] `codex/v50-own-avatar` d41df76 (off v48-hooks 03f7c97): LoadCharacterAppearance on; HeroService uses `HeroLook.tag` (HeroId only); `apply` kept for picker, dummies and Boot. OwnAvatar.spec + avatarsize.scenario (big and small avatars get identical hit results; TargetRadius fixed). check.sh ALL GREEN. Build `starshard-battlegrounds-v50-own-avatar-d41df76.rbxlx` sha256 2f0bbf97…44eb5700b. See [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v50-own-avatar/BRANCH]].
- [x] Stance fix: the rig cache never re-scanned a rig built before respawn parts replicated, so the stance was dead after every respawn (pre-existing on v48-hooks). Fixed in d41df76 with a spec case.
- [x] v50c Studio TEMP playtest, 11:02 AM, desktop + A06, 0/0 errors, 60 fps: own avatar (no hero gear), HeroId set for all 15 heroes, swap Shield→Rift keeps the avatar, picker previews dressed, stance 14 joints every respawn. Evidence 5f13435b….
- [ ] Game Settings → Avatar on private place 80233446656820: R15, Standard animations, body scales Player choice (no clamps). **Prepared, not applied**; needs Owner's or Lead Dev's typed yes, then publish d41df76 privately.
- [ ] Harness M1 at 4 studs often misses the Standing Dummy after a respawn (same on v48-hooks baseline). Check dummy reset / facing.

- **Roblox Dev receipt, 2026-10-25 11:21 AM local (playtest fixes, deadline 5 PM):**
  - [x] §2 fists-up block: `roblox-dev/fists-guard` abf4c13, flag OFF, ALL GREEN 817/254, mutation-checked. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/fists-guard/BRANCH]]
  - [ ] §2 Studio look on PC + phone (after the R500 lock), then Lead Dev's or Owner's yes to wire and flip.
  - [ ] §3 free aim · §5 air/close variants · §4+§6 city + breakables · §7 power-card picker · v49 follow-ups · curve dash (security review) · Flight v1 · starter wows (Roblox Dev, in that order).

- **Roblox Dev receipt, 2026-10-25 11:32 AM local:**
  - [x] §3 free aim: `roblox-dev/free-aim` 9336f1d, flag OFF, ALL GREEN 820/261, mutation-checked, merge-tree clean vs v50/v49. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/free-aim/BRANCH]]
  - [ ] §3 Lead Dev/Owner OK on the security deviations (rushes never climb; splash LOS), CRD ComboCap/MovementGuard checks, Studio feel on PC + phone, then a yes to wire and flip.

- **Roblox Dev receipt, 2026-10-25 11:50 AM local:**
  - [x] §5 air/close variants: `roblox-dev/move-variants` fa62d69, flag OFF, ALL GREEN 823/261, mutation-checked, combo caps checked (worst 34%), merge-tree clean vs v50/v49/§2/§3. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/move-variants/BRANCH]]
  - [ ] §5 Lead Dev/Owner OK on the close-LOS deviation, Studio check (Buckler bash, air Comet Dive), then a yes to wire and flip together with §3.
- **Roblox Dev receipt, 2026-10-25 12:10 PM local:**
  - [x] §4+§6 city and breakables: `roblox-dev/city-breakables` 45e8efc, flags `CityLayout` + `BreakLogic` OFF, ALL GREEN 824/265, 13 of 15 mutants killed (2 equivalent), flag sweep clean, merge-tree clean vs v50/v49/§2/§3/§5. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/city-breakables/BRANCH]]
  - [ ] §4+§6 Studio check (city frame rate on Low and phone, ramp yaw, glass/lamp/launch/projectile breaks, screenshots in Playtests/), Lead Dev/Owner OK on the deviations, then a yes to merge and flip.
- **Roblox Dev receipt, 2026-10-25 12:24 PM local:**
  - [x] §7 power-card picker: `roblox-dev/power-cards` ba13ca7, flag `PowerCards` OFF, ALL GREEN 822/253, 10 of 10 mutants killed, flag sweep clean, merge-tree clean vs v50/v49/§2/§3/§4+§6/§5/dash-curve. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/power-cards/BRANCH]]
  - [ ] §7 Studio check (line height and overflow at 1280×720, italics, Hud reminder), Lead Dev's call on phones (moves box hidden) and the fade deviation, then a yes to merge and flip (with §5 for the variant lines).
- **Roblox Dev receipt, 2026-10-25 12:45 PM local:**
  - [x] v49 follow-ups §1+§2: `roblox-dev/v49-followups` b0c63e9, flags `NpcHold` + `StarfallReach` OFF, ALL GREEN 820/259, v49 integration green, 24 of 24 mutants killed, flag sweep clean, merge-tree clean vs v50/v49/all roblox-dev branches. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v49-followups/BRANCH]]
  - [ ] v49 follow-ups Studio check (dummy pull from 14 studs lands ~3 studs and hits 2-3 connect, lift arc, wall jitter), §3 Tether on real players (0.12 s client Knockback concern), Lead Dev/Owner OK on Plane-mode deviation, then a yes to merge with v49.
- **Roblox Dev receipt, 2026-10-25 1:03 PM local:**
  - [x] Curve dash: `roblox-dev/curve-dash` f6a38a7, flag `DashSteer` OFF, ALL GREEN 823/268, 23 of 23 mutants killed, flag sweep clean, merge-tree clean except dash-curve (Motion) and v49-followups (push header). [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/curve-dash/BRANCH]]
  - [ ] Curve dash Studio check (side-dash arc around the Standing dummy with no rubber-band or strike, back dash curve, forward dash straight and hits, speed hack still strikes ON/OFF), Lead Dev's balance call (side dash ends ~9.5 studs off-axis), then a yes to merge and flip.
- **Roblox Dev receipt, 2026-10-25 1:23 PM local:**
  - [x] Flight v1: `roblox-dev/flight` 2012ff3, flag `Flight` OFF, ALL GREEN 825/270, 23 of 23 mutants killed, flag sweep clean, merge-tree clean except dash-curve and curve-dash (adjacent require/mock lines). Server-only climb grant, caps 20/s and 4 s, no stacking, one climb per trip into the air. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/flight/BRANCH]]
  - [ ] Flight v1 Studio check (Ember climb stops ~36 studs above the hover start, swoop and Ctrl dive, Comet Dive mid-air with move-variants, no MoveGuard strikes; scripted over-budget climb, second climb without landing and doubled rate each strike; phone Jump-hold climbs). Needs Studio (R500 lock).
- **Roblox Dev receipt, 2026-10-25 1:40 PM local:**
  - [x] Starter wows: `roblox-dev/starter-wows` 020fa46, flag `StarterWow` OFF, ALL GREEN 825/257, 29 of 29 mutants killed, flag sweep clean, merge-tree clean against everything. Cosmetic only, no new asset ids. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/starter-wows/BRANCH]]
  - [ ] Starter wows Studio check (each wow ON, Low/phone counts, Reduced Effects/Motion, ting volume vs base tone).
  - [x] Consolidated summary of today's 9 branches: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/Playtest fixes - summary]]

## CRD, 2026-10-25 4:42 PM local: R500 branch checks + v50 own avatars published to the private place
- [x] R500 Studio check of 9 flag-off branches: all PASS, with 0 client / 0 server errors on desktop with flags OFF and on A06 with the branch's own flag ON. Boot, pick, base combat and swap only. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/Playtest fixes - summary]]
- [ ] Feature-level Studio checks per branch (the "Studio checks pending" list), then Lead Dev/Owner yes to merge and flip each flag.
- [x] **v50-own-avatar d41df76 published to the private place 80233446656820 (Starshard v35 Private Test), on Owner's "yes" (t248u, 4:23 PM):**
  - v13 at 4:30:05 PM: services replaced with the d41df76 build; parity exact (RS 141, SSS 140, StarterPlayer 46 instances; script hashes match; LoadCharacterAppearance=true).
  - Avatar Settings: R15 Only (it already was), Animation Packs **Standard R15** (was Player Choice), Scale/Appearance/Build Player Choice (no limits), Collision Default (unchanged). Saved on publish → **v14 at 4:39:52 PM**.
  - Play Solo on v14: 0 errors, 0 warnings; own avatar loaded as R15 with 4 accessories/clothes and HeightScale 1.0.
  - The place stays Private: plain Publish only, the audience wasn't touched.
- [ ] Lead Dev: 35924 has the same place open in Team Create. Check it for unsaved script drafts before committing anything there.
- [ ] Wall-splat: build and test after the review fixes.
