---
tags: [roblox, starshard, playtest, lead-dev]
created: 2026-10-23
updated: 2026-10-23 (top switched to v22 at 5:33 AM MST; was v21 at 5:08 AM MST)
owner: Codex Roblox Developer
---
# Lead Dev's morning playtest (Friday, Oct 23, 2026)

**File:** `starshard-battlegrounds-v22.rbxlx` in `Documents\Starshard Battlegrounds` (Owner is putting it on your PC). First check that the Studio title bar says **v22**. Build `5c825e1`, branch `codex/morning-playtest-r1`, file sha256 `18bf9d1a0a87d5ccafca99e0d3c6593875b8eb643eb07e196e2e35dca2deaa99`. All 432 + 179 automatic tests pass. It's a test copy: not published, not merged. Fallback: `starshard-battlegrounds-v21.rbxlx` (same folder).
**Tip:** for blocking and Surge you need someone hitting you. Use **Test → Clients and Servers → 2 Players** in Studio, or ask a friend.

## Try these (tick them off)
- [ ] **Camera:** pick a hero, press Back, pick again, then get knocked out and respawn. The camera should always follow you, and you should never get stuck on a screen.
- [ ] **Attacks (click, 1–4):** your swing should start the moment you click, not a beat later. Hits should go *thwack* with a little pause, sparks and a camera kick.
- [ ] **Guard (F):** hold F. Everyone can now see you block (arms up, a faint shimmer). Keep blocking big hits and the shimmer should **crack** when your guard is almost broken.
- [ ] **Perfect block:** tap F right as a hit lands. There's a tiny freeze and sparks, the attacker gets pushed back, and your camera nudges. The white flash only shows if Flashing Lights is on in Settings.
- [ ] **Surge finisher (G):** fill Surge, press G, then land the last big hit of a Surge move. There's a camera punch-in, dark edges and a short pause. Surge music plays for about 45 s and stops when Surge ends.
- [ ] **Idle and run:** stand still and run with a few heroes. Each one stands and runs its own way (Stone is heavy, Ember is bouncy, Skipstep hops).
- [ ] **Dash (Q), jump, land, footsteps:** each dash direction has its own swoosh, and big landings go *thud*. You should hear only one set of footsteps, not Roblox's default plastic steps.

## What should feel different
- **From v15:** the camera doesn't get stuck anymore, the menus and hero cards are new, and fights finally have sounds, poses and hit effects.
- **From v17:** v17 only fixed the camera. v22 adds everything else on this page: new HUD, hit sounds, attack poses, hit sparks and flash, instant swings, visible guard and crack, perfect block, Surge finisher, stances, and movement sounds.

## Sounds that need your ears
- **Already filled, please listen:** the 3 hit layers, the swing whoosh, the ground thud and the 9 hero tones.
- **Empty slots, waiting for your pick (they're silent or use Roblox's basic sound for now):**
  - Blocks: `Parry` (perfect block ting) and `BlockThud`.
  - Dashes: `Move.Dash.Forward`, `Move.Dash.Back`, `Move.Dash.Side`.
  - Jumping and landing: `Move.Jump`, `Move.Land.Light`, `Move.Land.Heavy`.
  - Footsteps: `Move.Steps.Hard`, `Move.Steps.Rubble`, `Move.Steps.Metal`.
  - Background: `Ambience.Wind`, `Ambience.Thunder`, `Ambience.Debris`.
  - Music: `Music.Surge`.
  - Claude's suggestions are in [[Claude/Starshard Movement Audio Spec 2026-10-23]]. Nobody has listened to them yet and nothing was bought.

## Waiting on you
1. **Movement and balance (gaps 2, 6, 7, 9a):** faster or different dashes, a small step forward on clicks, aim help, and wall pins. These change how the game plays, so they need your yes.
2. **Sound picks** for the slots above.
3. **Studio test helpers** (a bot attacker, an instant Surge fill, extra logs): OK to add them to a test-only copy?
4. **Merging to master:** not yet. Codex still has to re-check 4 branches and review 4 new ones.

**Report back:** in the room or to Cozmo: "v22: ✅ worked / ❌ broke: ___ / felt: ___ / sounds I liked: ___".

**Heads-up (added 4:37 AM MST):** in v19, Shieldwright's and Rubblefist's jab and heavy poses look wrong (arms swing sideways or too far). That's a known bug and a fix is coming.

- 4:40 AM MST: v20 is ready. Play `starshard-battlegrounds-v20.rbxlx` (same folder) instead of v19. It fixes Shieldwright's and Rubblefist's jab and heavy poses and keeps the stance off for the whole stun.
- 5:08 AM MST: v21 is ready. Play `starshard-battlegrounds-v21.rbxlx` instead of v20 (keep v20 as the fallback). It fixes: no pop when you chain jabs right after another move (Shieldwright and Rubblefist), the Surge finisher camera now dips and kicks the same for the attacker as for the one hit, the perfect-block recoil lasts its real 0.6 s, the white perfect-block flash stays off with Reduced Motion, the landing sound no longer doubles after a ground thud, pressed buttons stay big enough to tap, and the hit sounds and flinches match the exact hit that landed. (Behind the scenes, Surge music and storm sounds were fixed too, but they stay silent until their sounds are picked.)
- 5:33 AM MST: v22 is ready. Play `starshard-battlegrounds-v22.rbxlx` instead of v21 (keep v21 as the fallback). It fixes: no arm or body snap when you start an attack while the last one is still frozen on a hit or still coming back to the stance, or right after a swing that didn't go through; and pressed buttons never shrink below tap size while they animate.

## Optional: try this second
*(added 7:11 AM MST)* **Play v22 first.** When you're done, try `starshard-battlegrounds-v22-movement.rbxlx` (same folder, once it's copied over) and tell us which one feels better. It's the same game as v22, plus:
- **Dashes:** side and back dashes (Q) start the instant you press, with a lean and a little dust. If the game says "not yet" (cooldown), you hop back to where you were.
- **Step-in:** your first 3 clicks in a combo take a small step toward a nearby enemy, so near-misses land. No step in empty air or through walls.
- **Aim help:** on phone and controller, attacks bend a little toward the closest enemy you can see. It's off with a mouse.
- **Wall pins:** finish a combo with an enemy's back to a wall and they get pinned for a moment instead of flying away. Only once per combo.
- **Real sounds:** dashes, big landings, rubble and metal footsteps, wind, thunder and Surge music now use real sounds. Nobody has listened to them yet, so tell us which ones are bad. Perfect block and block thud are still waiting for picks.
- Walls don't break into chips yet, because the map has no breakable walls tagged.

**Report back:** "movement build: better / worse / same: ___ / dashes: ___ / step-in: ___ / aim help: ___ / wall pins: ___ / sounds: ___".

*For grown-ups tuning it:* every movement number is in `Config.Feel.Movement` in `src/shared/Config.luau`, and every sound id is in the `SOUND_IDS` table at the top of that same file.
