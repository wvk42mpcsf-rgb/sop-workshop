---
tags: [roblox, cloudline-clash, project-log]
---
# Cloudline Clash

Repo: `/workspace/roblox/cloudline-clash` (Rojo 7.7, Vide, Blink, ProfileStore; git). Lite zip:
`/workspace/roblox/cloudline-clash-lite.zip`. Assets: [[3D Asset Pipeline]] (`/workspace/roblox/3d-assets`).
Related: [[Lantern Keepers]] (UI research reused) · [[Game Quality Playbook]].

## Pitch
A bright, kid-safe **movement + fighting** game. Floating school-islands above a sea of clouds; seven masters teach
seven schools: **Ember** (Heat), **Tide** (stances), **Gale** (air), **Rhythm** (beat), **Bulwark** (guard + catch),
**Orbit** (marks + echoes), **Tumble** (grabs + Grip, added Oct 22). You sprint, slide, wall-run and grapple between islands, then test yourself in co-op
(the Gauntlet vs. Puff Golems) or in **opt-in** bouts that end with a bow. Hits lower **Composure**, never health.

## What's built (2026-10-21)
- **Combat:** 136 moves, 24 trials, branching strings with delays/holds, launchers, bounces, parry (6 f),
  catch, throws + tech, Drive cancels, feints, 15 co-op synergies. All pure Luau, Sim-tested.
- **Movement:** momentum sprint, slide-jump, wall-run, ledge, vault, air dash, roll, sidestep, grapple, dive.
- **Server authority:** the server re-runs the same logic at 60 Hz; client prediction with corrections; Blink
  plus token-bucket rate limits on every remote; MovementGuard rubber-bands and never kicks.
- **Modes:** invite bouts and the **duel queue** (best of 3, ring-out, results card, bow); the Gauntlet (10 waves).
- **GUI:**
  - Menu over a camera flythrough; kit select with ViewportFrame previews of the 3d-assets gear; duel queue,
    results, shop.
  - HUD: combo counter with tiers and a drop timer, cooldown rings, target lock card + reticle.
  - One 1920×1080 canvas scaled per device, with 44 pt phone taps.
- **Slash-arc VFX** and about 50 **sound hooks** (ids 0 = silent).
- **Shop:** cosmetics only. 22 looks: 4 free, 10 earned, 8 in two Game Pass packs (ids 0 = not for sale).
  Refund-safe: ownership is always asked from Roblox.
- **Sky Saturday:** a weekly event every Saturday at 10:00 AM MST (17:00 UTC). Menu chip + server toast; never
  exclusive.
- **Balance:** time to break Composure is 26–39 s (skilled) and 36–59 s (casual). No combo removes even 25 % of
  the bar. Enforced by tests.

## Analytics funnels + colour-blind check (2026-10-21 ~11:25 PM local)
Ranked add-ons **#14** and **#9** are done on the box and merged to master (branch `analytics-funnel`).
- **Analytics** (`docs/ANALYTICS.md`):
  - Onboarding funnel: Joined → Picked First School → First Move → First Strike → First Parry → First Trial
    Cleared → First Bout. Each step is logged once per player (profile `Onboarding`).
  - **DuelQueue** and **InviteBout** funnels: queue/invite → matched/accepted → countdown → bout → results → bow,
    with one GUID session per attempt.
  - Server-only, fixed names, at most the school as a custom field, no new remotes, pcall'd. There is no
    currency, so there are no economy events. "Menu seen" is not a step (client-only, no server signal).
  - Pure logic: `Logic/Funnel.luau` + 13 tests.
- **Colour-blind check** (`docs/ACCESSIBILITY.md`):
  - Pure Machado-2009 CVD simulation + CIEDE2000 (checked against Sharma's reference data).
  - Finding: the default Bulwark, Orbit and Rhythm accents collapse for protan/deutan vision (ΔE00 2.4–3.8).
  - Fix: Settings → **Colour-blind friendly school colours** (Okabe-Ito based; every pair ΔE00 ≥ 12 in all 4
    vision types). Gear meshes keep the shared 3D palette. 9 tests.
- **Still needs Studio / a live server:**
  - `[analytics]` lines in Studio Output.
  - The funnels appearing in Creator Analytics after a private-server test of the published game.
  - An emulator pass of the colour setting.

## Training-mode frame display (2026-10-22 ~12:20 AM local)
Ranked add-on **#7** is done on the box and merged to master (branch `feat/frame-display`).
- **What players see:** during a trial, the trial panel has a **Frame data: Off/On** button (off by default,
  every session). When it's on, a card under the school badge shows:
  - the advantage as a sign + word (`+4  Your turn`, `-2  Their turn`, `Parried`);
  - start/active/recover, and the maths `Stun 14 − 10 left = +4`;
  - notes for combo scaling, counter hits and Tide's Lit;
  - the Sim's next step for the trial ("Next: Flint Cross +4 on hit (Nf after the last)");
  - the last 8 inputs (4 on phones) with frame gaps.
- **Where the numbers come from:** `Logic/Combat/FrameAdv` (pure) uses the move data (`Frames`), Rules and
  `Juggle.scaledHitstun`, which was factored out of `Juggle.hit` so the server and the display can't disagree.
  The trial plan comes from `Sim`. 13 Lune tests: Spark Jab +4 on hit / −2 on block, every move matches its
  onHit/onBlock, the combo-scaled stun equals what Juggle.hit applies, counter/Lit/parry, and the input history is
  capped, ordered and doesn't mutate.
- Client-side only (it reads the server's existing Hit event), no new remotes, no monetization changes. There's a
  small pop on each hit, off with Reduced motion.
- **Still to check in Studio:**
  - the card on PC and in the phone emulator (no overlap with the badge or stick);
  - Spark Jab on the dummy reads +4 on hit and −2 on block;
  - Reduced motion stops the pop.

## Replay last bout (2026-10-22 ~1:35 AM local)
Ranked add-on **#8** is done on the box and merged to master (branch `feat/replay`).
- **What players see:** after a bout, the results card has **▶ Watch replay**. It plays the last 30 seconds in a
  3D view of the ring: one simple figure per fighter in its school colour (a sun dot over *You*), posed by each
  move's wind-up / strike / settle, side cards with names, composure meters and the move's name, and kind words
  (`PARRY!`, `3-hit combo!`, `Ring out`, `Round 2`). Controls: Pause/Play, Speed 1x/0.5x, ◀◀ 5 s, 5 s ▶▶, a
  tap-to-seek bar and Close (back to the results card; the bow stays bowed).
- **How it works:** the server records only what it already decided, through `Fight.hooks.replay` (Bouts fills
  it in), into bounded ring buffers (`Config.Replay`: 30 s, at most 600 presses / 400 hits / 400 marks / 1300
  positions); anything older is folded into a start snapshot (composure, round, wins, last position). At the end
  it sends one `Replay` event, **server → client only**, to each bout member. The client re-runs each recorded
  string through the same pure `Sim` (new `at/beats/charges/airs` options) and re-applies composure exactly like
  `Logic/Bout`. 15 Lune tests: every trial of every school re-simulates to the same moves at the same frames,
  composure matches through a round reset, the 30 s and count caps hold, the caps match the blink file, and empty
  / unknown-school / universal-move cases fall back cleanly.
- Display names only ("You" for yourself), no saving, no sharing outside the bout, no monetization. Reduced
  motion gives a fixed wide camera, no hit tilt and no caption pop.
- **Still to check in Studio:**
  - a 2-player bout → results → Watch replay, on PC and in the phone emulator (layout, ≥ 44 pt controls);
  - both players get the replay (and the one who stays, if the other leaves);
  - the moves line up with what happened; figures face each other with me on the left;
  - Reduced motion; no `[replay]` warnings in Output.

## Sky Saturday rotation content (2026-10-22 ~2:25 AM local)
Ranked add-on **#10** is done on the box and merged to master (branch `feat/sky-rotation`).
- **Rotation:** `Logic/Weekly` anchors the 4-week rotation to the Oct 24, 2026 Sky Saturday (week 1 Open Ring →
  Gauntlet Teams → Trial Day → Route Race). The menu chip shows **This week: <theme>**, and the server's
  Saturday toast names it.
- **Featured trials:** one existing trial per school, new every week, the same on every server
  (`Weekly.featured`). There's a board under the menu chip, and a *Featured this week* row in the Trainer. Same
  rewards as always.
- **Route Race:** a start flag by each hub jump pad and glowing rings Start → stepping cloud → island edge →
  Finish on all 6 routes. The server keeps the time (`Services/RaceService`), and `Logic/World/RouteRace`
  rejects out-of-order or impossible splits. Only my own best per route is saved (`RouteBest`). The HUD card
  shows the time, checkpoint n/4, my best, and *Stop run*.
- Works every day; the Saturday hour just highlights it. No rewards, currency, streaks, leaderboards or FOMO.
  25 Lune tests.
- **Still to check in Studio:** the rings line up with each route, the flag → timer → finish → *New best!* flow,
  falling ends it kindly, Stop run ≥ 44 pt on phones, the chip + board fit on PC and phone, and no `[race]`
  warnings on honest runs.

## Guided tutorial (2026-10-22 ~3:35 AM local)
Ranked add-on **#6** is done on the box and merged to master (branch `feat/tutorial`).
- **What:** right after a new player picks a school, a card under the school badge guides them through 4 steps
  in the existing **Training Grounds**: *Find the Training Grounds* → *Land a strike* → *Parry a bop* (the Swing
  dummy) → *Clear your first trial* (a **Start trial** button arms trial 1). Hints match the device (PC, gamepad,
  touch), and a client-only glowing ring + ▼ sign marks the spot.
- **Why no island:** a separate tutorial island would need hand-built terrain in Studio. The Training Grounds
  already have every dummy mode, 36 studs from spawn, so the code-driven version teaches the same path today.
- **Server decides:** `Services/TutorialService` advances steps only from what the server saw (root position at
  2 Hz; strikes, parries, bop outcomes and trials through `Fight.hooks.tutorial`) and saves `Tutorial` in the
  profile (Reconcile-safe). Older players with a cleared trial or a bout are marked done and never see it.
- **Kind and fair:** **Skip tutorial** is always on the card, Settings has **Replay tutorial**. After 4 bops a
  good guard also clears the parry step. No reward of its own, no timer, no FOMO; the pop is off with Reduced
  motion; buttons ≥ 44 pt on phones. One new client remote (`Tutorial`: Skip / Replay, rate-limited).
- **Analytics:** new **Tutorial** funnel: Started → Reached Training Grounds → First Strike → Parry Practice →
  **First Trial Cleared** (skips show as drop-offs). The onboarding funnel's First Trial Cleared step is unchanged.
- 19 new Lune tests (`Tutorial.spec`); 233 in total.
- **Still to check in Studio:** a fresh profile gets the card after picking a school; each step advances once
  in order; the ring/sign sit by the right dummy and never block clicks; Skip stays skipped after rejoining; an
  older profile never sees it; `[analytics] Tutorial 1 Started … 5 First Trial Cleared` in Output; the card fits
  on the phone emulator without covering the status bar or stick; no pop with Reduced motion.

## Friends' bests board (2026-10-22 ~4:30 AM local)
Ranked add-on **#11** is done on the box and merged to master (branch `feat/friends-board`).
- **What:** a *Friends' bests* screen (button on the Schools screen, which the HUD badge opens) with one card per
  school: `12-hit combo · You and Sam`, then *Your best: n* underneath. It compares you only with your Roblox
  friends who are in the same server. Ties share the top (You first, then A-Z, up to 3 names, then "n more").
- **Server decides:** `Services/FriendsService` checks friendship with `Player:IsFriendsWithAsync` (pcall'd, once
  per pair when someone joins, forgotten when they leave) and sends each player their own board with the server →
  client `FriendsBoard` event, only when it changed (at most once a second). Bests come from the profile `Best`.
- **Kid-safe and private:** Roblox display names only (no ids or typed text on the wire). Settings → *Hide me from
  friends' boards* (`HideFromBoard`, Reconcile-safe, off by default; also a Shown/Hidden button on the board) keeps
  you off other boards while you still see your own. No new client remote (the toggle uses the rate-limited
  SaveSettings), no rewards, ranks, timers, FOMO or global leaderboard, and no analytics.
- **UI:** colour-blind-aware school dots plus names, buttons ≥ 44 pt on phones, a scrolling panel, a gentle pop on
  a new top that is off with Reduced motion, and a kind empty line when no friends are here.
- **Studio note:** Studio's test players are never real friends, so `Config.Friends.STUDIO_ALL_FRIENDS` treats
  everyone as a friend in Studio only (ignored on live servers).
- 17 new Lune tests (`FriendsBoard.spec`); 250 in total.
- **Still to check in Studio:** a 2–3 player local server shows each board with *You* and display names; a new best
  updates friends' boards within ~1 s; Hide me removes you from the others' boards and survives a rejoin; a leaver
  drops off; the screen fits the phone emulator; no `IsFriendsWithAsync` errors. After Owner publishes, check that
  two real friends see each other and a non-friend doesn't.
- **Noticed (not changed):** on an iPhone-sized screen the main menu's 5 buttons may already run below the bottom
  edge (about 584 design px tall at scale 0.668), so the board went on the Schools screen instead of adding a sixth
  menu button. Check the menu on the phone emulator.

## 2v2 team bouts in the queue (2026-10-22 ~5:30 AM local)
Ranked add-on **#13** is done on the box and merged to master (branch `feat/team-bouts`).
- **What:** the queue screen has a **1v1 duel / 2v2 team** choice. In 2v2 the server picks the four players who
  have waited longest (and are free), then the fairest way to split them: Roblox friends stay together, then
  teammates on different schools (so they can spark synergies), then even sides by mastery level. Everyone sees one
  *Matched!* card (`You & Sam vs Lee & Kai`), then it's a normal best-of-three in the Grand Ring, two a side.
- **Server decides:** pure `Logic/TeamQueue` + `Services/Bouts` (two lines, Duel and Team). The client only sends
  Join/Leave with a `Mode` on the existing rate-limited `Queue` remote. Switching modes while waiting keeps your
  wait. Teams use the existing `Logic/Bout` team support (no friendly fire, a side is out when both are out), and
  `Bout.teammates` feeds Fight, so teammate synergies count; the results card counts them (*Team synergies: n*).
- **Edge cases:** someone stepping away during *Matched!* (or leaving the game) sends the other three back to the
  front of the line with their wait kept. Someone leaving mid-bout ends it for everyone with no winner and a kind
  line. If the 2v2 line can't fill, a card offers *Play 1v1 instead / Keep waiting* once after 45 s (no countdown,
  never switches you by itself). Lock-on never picks a teammate.
- **Look:** ▲ Sun Team (orange) and ● Sky Team (blue), always shape + name + colour, tested for colour-blind vision
  and text contrast. Team pill on the HUD bout card and the Matched card; the results card shows both teams and a
  team-colour banner, plus *2v2 again*. Buttons ≥ 44 pt on phones; no new motion, so Reduced motion is unaffected.
- **Fair and kind:** display names only; same bow reward as a duel (cooldown-gated); no team prizes, ranks,
  streaks, timers or FOMO. New `TeamQueue` analytics funnel (same steps as DuelQueue).
- 20 new Lune tests (`TeamBouts.spec`); 270 in total.
- **Still to check in Studio:** a 4-player local server (pairing, Matched! card, two-a-side placement, no friendly
  fire, lock-on skips teammates, a Tide + Ember synergy in a bout, results with teams); step-away and mid-bout
  leave; the 1v1 offer with 2–3 players; mode switching; phone emulator + colour-blind emulator; `[analytics]
  TeamQueue` lines; and that 1v1 duels, invites and the 4-figure replay still work.

## Seventh school: Tumble (2026-10-22 ~8:40 AM local)
Ranked add-on **#12** is done on the box and merged to master (`--no-ff` from branch `school-7`). It was designed
first in `docs/COMBAT_DESIGN.md` §11, then built as data + trials.
- **Concept:** **Tumble** is the grappler. It uses Tumble Mitts (padded acrobat mitts) and is taught by **Coach Wren
  Bellamy** on **Bounce Meadow**. The six schools are all strikers, so a player who blocks and parries everything
  had no answer except waiting. Tumble's Specials are **command grabs** (throw rules: they beat guard *and* parry,
  you tech them with Throw, they whiff on jumps and rolls, and a fast jab beats them at 8f). Every grab sets the
  opponent down on the soft cloud mat: friendly tosses, never a hurtful slam.
- **Grip (0–3):** a grab gives +1 and a strike +¼ (half on block). Grip holds 4 s after your last touch, then slips
  away. At 2 Grip the grab becomes **Big Top Toss**, a ring-out finisher that spends 2. You earn it only by
  fighting: nothing to buy and nothing random.
- **Content:** 21 moves and 4 Sim-validated trials (*Tag and toss*, *Big Top*, *Pancake*, *Handspring*). 6 new
  synergies, so there are now 21 pairs (all on effects the server already applies).
- **Balance:** the best combo takes 17.3 composure and skilled time to break is 31 s. Both sit inside the first six
  schools' range, so the parity test is still green.
- **Colours:** rose coral `#C8466E` with a blush glow. The colour-blind set uses deep raspberry `#962D5A` / `#FFC8CD`
  (ΔE00 ≥ 13 from every school for every vision type, text contrast ≥ 4.5:1).
- **Picked up everywhere:** school picker (3 rows, *The Seven Schools*), move list, HUD Grip widget, hub banners,
  Weekly featured trial, Friends' bests, 2v2 school mixing, replays (Grip is snapshotted so Big Top re-sims),
  analytics school field, and a new Route Race course. Bounce Meadow sits in the free 0° gap, so the six original
  islands didn't move.
- **Not added:** no new profile fields (Reconcile-safe), no new remotes (only an optional `Grip` on State and the
  replay act) and nothing for sale. The mitt mesh isn't in 3d-assets yet, so a sized stand-in is used
  (`Registry.PENDING`).
- **Tests:** 22 new Lune tests (`Tumble.spec`), 299 in total.
- **Still to check in Studio:**
  - The Bounce Meadow route and master.
  - Grabs vs block, parry, tech, jump and jab.
  - Grip pips and Big Top.
  - The 7-card Schools screen and move list on the phone emulator.
  - Stand-in mitts.
  - A Tide + Tumble *Splash Landing*.
  - A replay with a Big Top Toss.
  - The colours with the colour-blind setting on and off.
  - Full list: CLAUDE_PROMPT row 12.

## Docs map
README · CLAUDE.md · CLAUDE_PROMPT.md (Step 1 play-test + 15 ranked add-ons) · docs/COMBAT_DESIGN,
COMBAT_RESEARCH (cited), MOVEMENT_DESIGN, BALANCE (+ generated table), UI_STYLE_GUIDE, MONETIZATION, SAFETY,
ASSETS, ANIMATIONS, ANALYTICS, ACCESSIBILITY, generated/FRAME_DATA · docs/screens (7 PNG mockups incl. phone) · marketing/ (STORE_PAGE,
icon_512, 5 concept thumbnails, UPLOAD_STEPS, LIVEOPS).

## Status
- `./check.sh` ALL GREEN (format, selene, luau-lsp strict, 299 Lune tests, rojo build) as of Oct 22, 8:40 AM
  local (seven schools since add-on #12).
- **Never opened in Studio.** Every asset, animation, sound and pass id is 0 (stand-ins and silence).
- Nothing published, uploaded or purchased.

## Owner's next steps
1. Play-test in Studio (solo, then 2 players; phone emulator), following CLAUDE_PROMPT Step 1.
2. Import the 22 meshes into ReplicatedStorage/Assets (or upload and paste ids).
3. Animations, then sounds (paste ids).
4. Optional: create the 2 cosmetic passes and paste their ids.
5. Replace the concept thumbnails with real captures; this is required for homepage recommendations since Oct 19,
   2026.
6. Submit the W-9 in Creator Hub → Finances → Taxes by Oct 31, 2026 (if cashing out).
7. Publishing is his call.

## Publishing art
- 2026-10-22 ~10:20 PM local: publishing key art (icon, 5 thumbnails, logo) + GUI key-art pass merged (`fa02ae5`, 305 tests). See [[Roblox/Cloudline Clash/Publishing art and GUI key-art pass 2026-10-22]].

## VFX, Sky Critters, co-play
- 2026-10-22 ~10:40 PM local: finisher VFX, 10 Sky Critters + Critter Showcase, co-play (Invite Friends, earned friends bonus, 2v2 parties) merged (`885bfa3`, 390 tests). See [[Roblox/Cloudline Clash/Finisher VFX 2026-10-22]] · [[Roblox/Cloudline Clash/Sky Critters 2026-10-22]] · [[Roblox/Cloudline Clash/Co-play 2026-10-22]].

## Play-test notes
_(empty: fill in after the first Studio session)_
