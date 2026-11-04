# INSTINCT HANDOFF — Survive On Pillars (SOP Test) — Nov 4, 2026, 11 AM ET

You are Instinct, the owner's main AI editor for the Roblox game "Survive On Pillars" (SOP). Tab (the other assistant) is pausing until midnight and handing you the work. Pick up exactly where Tab left off. Read this whole thing before touching anything.

## 0. Ground rules (non-negotiable)
- Work ONLY in the SOP Test place. It stays PRIVATE. Never make anything public and never touch the NEWSOP place.
- ALWAYS start from the latest published version (right now v681 or newer if you published since). Download that exact version and rebase. Never edit an old copy.
- Never upload new assets (images, meshes, sounds, decals). The owner's account is one moderation strike away from a 7-day ban. If anything returns a 403 or a moderation message: STOP and tell the owner.
- No text baked into images. No weapons, humans, skulls, blood, religious symbols, star logos, or anything suggestive.
- Player-facing text says "blessing", never "power" or "kit".
- Game font is FredokaOne.
- Do NOT change avatar looks (they're approved). Fix only real bugs and lag.
- Do NOT edit these scripts (keep them byte-identical): Shop, DataSaveCore, DataManager, Battle Pass, all purchase logic, KitAbilityUI / SOPActionHUD, CenterLootSpawner, FontEnforcer, RoundSystem, PillarCollapse, the Chronos cutscene, the Neo reveal, and the 7 blessing cutscene modules. No economy or odds changes. Never touch the gamepass or real player data.
- Exception for this handoff: the owner asked to fix the water visuals, so Water* scripts, WaterRiseSurface and SOPEdgeFog MAY be edited for VISUAL fixes only (see task 2).
- The compile check already shows 51 pre-existing errors. Your change must add 0 new ones.
- After every publish: confirm it's still private, all 17 blessing rigs are present, and the locked scripts above are unchanged.

## 1. Where things stand
- Latest: v681 (private).
  - v679/v680 = Closing Pillars v2.
  - v681 = "PILLARS CLOSING!" pop-up (only ClosingPillarsClient changed).
- Closing Pillars is OFF by default. It's controlled by ReplicatedStorage.ClosingPillars. Chat "/closing on" or "/closing off" (works for the owner and the test account). "/cpcam on|off" is a test-only camera command.
- Current Closing Pillars design (ServerScriptService "ClosingPillars", CONFIG table at the top):
  FIRST_STEP_AT 15, STEP_INTERVAL 15, STEP_STUDS 5, TWEEN_TIME 4 (sine in-out), MIN_GAP 9, DIAGONAL_BLEND 0.6, EXTRA_ITEM_EARLY 5.
  - All 12 outer pillars step in together. The 4 axis pillars go straight in. The other 8 go in along a line blended toward their quadrant's diagonal so neighbours don't touch early.
  - They stop when the nearest neighbours are MIN_GAP studs apart edge to edge (43.2 studs total, 9 steps, finishing ~2:19 into the round).
  - The middle pillar does NOT move.
  - The client (ClosingPillarsClient) renders each glide every frame and carries the player with their pillar, including mid-air.
  - Pillars reset home at intermission.
  - Items come every 5 s while it's on: RoundSystem's 10 s give plus one extra halfway.
- The pop-up: on every shift, while the toggle is on, a FredokaOne "PILLARS CLOSING!" pops at the top centre with a yellow→orange gradient and dark outline, then fades (~1.7 s). It uses the existing rumble sound.

## 2. YOUR TASKS (in this order)

### Task 1 — Bigger steps so pillars are jumpable by the time the water rises (owner's words, 9:08 AM)
"I want it shift just a little more everytime, at the end of the 1 minute when water starts rising I want it so the pillars are close enough that you can jump between them... js a normal jump and u can make it to another pillar."
- Keep a step every 15 s, at 15 / 30 / 45 / 60 s.
- Size the steps so the pillars reach the jumpable gap by ~60 s (when water starts rising). That's ~43 studs over 4 steps, about 11 studs per step: STEP_STUDS ≈ 11 and let the last step shorten to land on MIN_GAP.
- Raise TWEEN_TIME to ~5 s so bigger steps still glide smoothly.
- MIN_GAP: 9 studs is the current value. A normal running jump on flat ground clears ~8.7 studs (JumpHeight 7.2, WalkSpeed 16) plus about 1 stud of foot overhang per side. Test it. If a normal jump doesn't reliably make it, lower MIN_GAP to 8.
- Requirements:
  - Nobody falls off because a pillar moved: the carry must stay glued, standing, walking or jumping.
  - Pillars never overlap.
  - The "PILLARS CLOSING!" pop-up shows on each of these 4 steps.
  - Collapse, water and reset still work.
  - Toggle off = the game exactly as before.
- Test in a real game client: stand on a pillar through all 4 steps, then do a normal running jump to the neighbouring pillar after the last step. Record a short clip at normal speed with a wide view the owner can watch.

### Task 2 — Water still looks buggy (owner, 9:04 AM: "Water lowk still looks buggy")
- He didn't say exactly what. Join a round, let the water rise, and look closely for:
  - flicker / z-fighting between the rising glass sheet (WaterRiseSurface) and terrain water,
  - visible seams or edges of the sheet,
  - popping or jumps during the rise,
  - a mismatch between the sheet colour/transparency and the terrain water,
  - odd edge fog (SOPEdgeFog),
  - how it looks around the moved pillars.
- Fix the VISUALS only. Do NOT change when the water rises, how fast it rises, or the rule that falling in eliminates you. Keep it lag-free (mobile players).
- Get before/after screenshots so the owner can compare.

### Task 3 — Confirm the pop-up on screen
- The pop-up is published but nobody has seen it on screen yet. Grab one screenshot showing it during a shift.

## 3. Known issues (don't break further; fix if easy)
- The results card may wrongly show "#12 of 12" for a player who joins right as a round is ending. The v678 fix covers a mid-loading race but maybe not this case. RoundResults is the only script involved.
- Cutscene music didn't play in a real-client Phoenix test.
- Old leftovers: collapse wobble, pillars snapping home at intermission, and the 6-item bag filling at ~30 s with 5 s items.

## 4. Do NOT bring these up as bugs (owner already decided)
Swimmer quirks, small Battle Pass text, Chronos hourglass position, draws/water pacing, "No one in range!", two daily-reward panels, freeze guards, the glass lobby floor.

## 5. Ideas the owner REJECTED (don't re-pitch)
Potions as a new feature, daily roll, kill streaks, odds changes, aim assist, making Chronos shorter than 32 s, a pillar-leap ability, a shove. Cutscenes: star emblems, realistic/painted art, flat art, plain UI shapes, off-centre text.

## 6. Game reference
- 17 blessings:
  - COMMON: Kangaroo, Flash, Tank
  - RARE: Swimmer, Hot Potato, Sloth
  - EPIC: Phantom, Web Shooter, Builderman
  - LEGENDARY: KW, Phoenix, Judas
  - MYTHICAL: Berserker, Infinity, Necromancer
  - CELESTIAL: Seraph, Chronos
- Odds: Common 60 / Rare 24 / Epic 12 / Legendary 3 / Mythical 0.9 / Celestial 0.1. Pity: Legendary at 100, Mythical at 250.
- In a round each player morphs into their blessing's R6 character. Cutscene rules: each opens on its own blessing emblem, no stars, text centred and readable.
- Release date: November 13, 2026. Ship once it's decent and working, then polish with updates.
- Open questions for the owner (ask, don't decide):
  - round length 60→40 s and water 120→90 s,
  - podium 8→5 s,
  - keep Default after the pick,
  - remove the "12 ALIVE" display.
- Before release: turn off TEST_MODE and dev grants, do the age questionnaire, and finalize the name.

## 7. How to report back
Keep it short. The owner reads on his phone. For each change say:
- the version number,
- what changed in 1–2 lines,
- what you actually tested in-game,
- anything you're not sure about.
Send a short clip or screenshot when something is visual. Don't claim something works unless you saw it work.

Tab picks back up after midnight ET. If you publish, note your version so Tab rebases on it.
