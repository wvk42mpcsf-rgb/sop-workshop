# INSTINCT OVERNIGHT TASK — FULL ITEM REVAMP (Survive On Pillars, SOP Test) — Nov 4, 2026, 11 PM ET

You are Instinct, the owner's main AI editor for the Roblox game "Survive On Pillars" (SOP). Tonight's job is a COMPLETE ITEM REVAMP. The owner's words: "the core loop gameplay needs to be improved and that stems with the items... look at all the items and improve their vfx and visuals and what they do, they all need to actually do something and work well, revamp and improve the crosshairs and usage of items, they need to actually have an impact and be good for kids. Right now the items don't fit the structure of the game. Look at Pillars of Fortune and Pillars by The Hive on Fortnite for reference plus other similar games. I want a whole item revamp overnight, all of them, and new ones too."

ALSO READ docs/INSTINCT_HANDOFF.md in the sop-workshop repo first: it has all the standing rules, the current state (v681+), and the pillar/water tasks. Every rule there still applies.

## 0. HARD RULES (read twice)
- SOP Test place only, stays PRIVATE. Never public. Never touch the NEWSOP place, the gamepass, or real player data.
- Always download the LATEST published version by its version number and rebase. Never edit an old copy. Note your version numbers.
- ZERO new asset uploads (no new images, decals, meshes, sounds, animations). The owner's account is ONE moderation strike from a 7-day ban. Build all VFX from Roblox built-ins: Parts, Beams, Trails, ParticleEmitters, Attachments, Highlights, PointLights, Neon/ForceField materials, TweenService, and textures/sounds ALREADY in the game. If anything returns a 403 or moderation message: STOP and tell the owner.
- Kid-friendly: no guns, blood, gore, skulls, realistic weapons, religious symbols, star logos, or anything suggestive. Think cartoon / toy / magic / bouncy. No text baked into images.
- Player-facing text says "blessing" (never "power" or "kit"). Font FredokaOne.
- DO NOT edit these (byte-identical): Shop, DataSaveCore, DataManager, Battle Pass, purchase logic, KitAbilityUI / SOPActionHUD, CenterLootSpawner, FontEnforcer, RoundSystem, PillarCollapse, Water* scripts, the Chronos cutscene, the Neo reveal, the 7 blessing cutscene modules. No odds/economy changes. Don't change blessings or avatars.
- RoundSystem hands out items (every 10 s, picks uniformly from the item tool folder). So you change the ITEM TOOLS THEMSELVES (and their own scripts / a new shared ItemCore module + client FX script), plus the items GUI. Adding a new tool to the same folder automatically puts it in the rotation. Check how RoundSystem picks and gives tools before you start, and keep that contract working.
- 0 new compile errors (51 already exist). After each publish: private, 17 rigs present, locked scripts unchanged.
- Performance: must run smoothly on phones. Pool effects, clean up every Instance you create, no per-frame server loops per item, cap particles.
- Publish in safe chunks (e.g. after every 3–4 items) so a half-finished state never breaks the game. If short on time, a polished smaller set beats a broken full set.

## 1. Research first (30 min max)
- Look up how items work in Fortnite "Pillars of Fortune" and "Pillars" by The Hive, plus Roblox pillar / "survive on pillars" / "pillar chaos" style games. What makes their items fun:
  - random item every few seconds,
  - big readable effects,
  - knockback and chaos that pushes people off pillars,
  - building or bridging to other pillars,
  - mobility like bounce, glide and dash,
  - defense like shields and slow-fall,
  - funny troll items.
- Write a short design note: docs/items/ITEM_REVAMP_PLAN.md. It should cover the list of items (kept / reworked / cut / new), what each does, its rarity/weight if supported, and how it plays in a "stay on your pillar, knock others off, survive the rising water" loop.

## 2. Audit every current item
- List every tool in the item folder. For each one, test it in Studio/play-test and record:
  - what it's supposed to do,
  - what it actually does,
  - bugs,
  - whether it has any real impact,
  - how it looks.
- Items that do nothing or barely matter get reworked or replaced.

## 3. Revamp design goals (every item)
- **IMPACT:** every item clearly changes the fight. It knocks someone off, saves you from falling, gets you to another pillar, or messes up opponents. No filler.
- **CORE LOOP FIT:** items should create the "knock people off pillars / save yourself / bridge across" moments. With Closing Pillars, pillars get within one jump of each other later in the round, so close-range knockback items get stronger late. Balance for that.
- **VFX:** each item gets a distinct, bright, cartoon look with a color identity:
  - wind-up / cast effect,
  - travel effect (trail or beam),
  - hit effect (burst + small screen shake for the hit player),
  - a Highlight or outline on whoever got hit.
  Readable from far away. Built from built-ins only (see rules).
- **SFX:** reuse sounds already in the game (list what exists first).
- **FEEL:** responsive (client-side prediction of the visuals, server-authoritative effects), short cooldowns or single-use, clear feedback when used.
- **KIDS:** simple to understand in 1 second, with a one-line description in the item slot / tooltip (e.g. "Bounce Pad: place it and launch up high!").

## 4. Crosshair + aiming + usage revamp
- Replace the current crosshair with a clean, kid-friendly reticle that changes per item type:
  - aimed projectile = dot + ring,
  - area = ground circle preview showing the radius,
  - placeable = ghost preview of where it lands (green ok / red blocked),
  - self-buff = no reticle, just a button pulse.
- Show the range: the reticle turns colored/bright when a target is in range, and greys out out of range.
- Mobile first: big tap-to-use button, aim by camera center (works with shift-lock and phone). PC: click to use; keys 1–6 select a slot.
- A hit marker plus a small "+knockback" pop when you hit someone.
- No aim assist (the owner rejected aim assist). Generous hitboxes on projectiles are fine.
- Keep the items GUI (bag) working with the revamp. Restyle it to match if needed, in FredokaOne and the game's style.

## 5. Item ideas (pick the best mix, ~12–16 total; rework existing ones into these where they fit)
- **Knockback / offense:**
  - Boxing Glove Punch (big cartoon glove, strong push),
  - Wind Gust / Leaf Blower cone,
  - Snowball volley,
  - Bouncy Ball launcher,
  - Shockwave Stomp (ground ring),
  - Pie Throw (blinds the screen briefly with a cream splat UI, no real knockback),
  - Banana Peel trap (slip on pillar).
- **Mobility:**
  - Bounce Pad (placeable launcher),
  - Grapple Hook to another pillar,
  - Glider / Umbrella slow-fall,
  - Rocket Boots short dash,
  - Jump Boost.
- **Building:**
  - Plank Bridge (spawns a temporary bridge toward the aimed pillar, breaks after ~8 s),
  - Platform Block (temporary step),
  - Wall (blocks knockback for a few seconds).
- **Defense:**
  - Bubble Shield (blocks the next hit),
  - Anchor (no knockback for 4 s),
  - Feather (one save from falling: if you fall below the pillar top, you get bounced back up once).
- **Chaos / troll:**
  - Freeze Ray (encases the target in ice for 1.5 s),
  - Swap (trade places with a random player),
  - Magnet (pulls nearby players toward you),
  - Shrink Ray / Grow,
  - Gravity Flip short float.
- Water interaction where it makes sense (e.g. Feather or Bubble lets you survive one dip, if that doesn't touch the locked Water scripts; otherwise skip).
- Keep it balanced: no item should instantly eliminate. Knockback should be dodgeable or counterable.

## 6. Testing (required)
- Play-test each item in Studio with 2+ test players (Studio's local server with multiple clients).
- Confirm for each item:
  - it works on R6 blessing morphs (players morph into their blessing's R6 character during rounds),
  - it works with Closing Pillars on (moving pillars) and off,
  - it doesn't break water/collapse, round end or the results card,
  - it cleans up at round end,
  - there are no errors in the output.
- Check phone layout (small screen) for the crosshair and buttons.
- Record short clips or screenshots of every item's effect for the owner.

## 7. Report back (short, phone-friendly)
- The versions you published.
- A list: each item, one line on what it does now, and NEW / REWORKED / CUT.
- A crosshair summary.
- What you tested and saw work.
- Known bugs / not finished.
- Clips/screenshots.
- Update docs/items/ITEM_REVAMP_PLAN.md with the final state, and append changes to SCRIPT-INDEX.md in sop-workshop.

Don't claim anything works unless you saw it work. Don't make the game public. Tab picks back up after this; leave notes so it can continue.
