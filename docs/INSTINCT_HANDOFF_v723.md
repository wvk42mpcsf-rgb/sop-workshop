# INSTINCT HANDOFF: SOP item revamp, continue from v723 (Nov 5, 2026, 5:20 PM ET)

Survive On Pillars, SOP Test (private). Universe 10770059892, place 124238640493920. Current version: v723. Confirm the version number first and rebase on it. Tab may also publish.

## Already done (published, private, NOT tested in a real game yet)

v722 is built on v721. It merges your 9 candidate Sources from PR #3 with standalone_pop_tint_v3:
- Slam Hammer and Tide Wave shockwaves can be jumped over, and the Tide wave rolls outward.
- Hookshot sticks to moving pillars.
- Swap Blaster won't drop anyone in the water.
- Life Buoy and Rewind check for a safe landing spot.
- Plank Bridge, Warp Pads and Recall Bell follow moving pillars.
- Full Longbow draws hit harder visually.
- The crosshair tints when a target is in melee range. A gold "+knockback" pop shows on hits the server confirms.

v723 is built on v722:
- Spring Glove has a 0.25 s windup with a spring-plate cue (standalone_spring_glove_windup_v2).
- Fireball shows a landing-zone marker while it flies.
- Gust Fan has pulse bands.
- Scripts changed: LabItemsR4Server/Client and ItemVFXBoost.

Decisions taken on the known gaps:
- Plank Bridge KEEPS its short free plank when no pillar is in reach.
- A Tide wave caught by a freeze BREAKS instead of hitting late.
- Still open: a refused Hookshot shot may still use up a charge, and Swap Blaster's full-body landing clearance isn't done.

## Do next, in order

1. Test v723 in a real Studio play session with 2+ clients.
   - Use every item listed above.
   - Run with Closing Pillars both on and off (/closing on|off).
   - Check water rising, round end, and reset.
   - Check mobile layout and touch input.
   - Fix real bugs only.
2. Fix the Hookshot refused shot: a refused shot must NOT use up a charge, on both the server and the client.
3. Swap Blaster: check the whole body has room before swapping. If there isn't room, cancel and refund the charge.
4. Continue the roster revamp for the remaining items from design/ in PR #3, plus docs/INSTINCT_ITEM_REVAMP.md. Each item needs:
   - impact,
   - kid-friendly cartoon VFX built from built-ins only,
   - a per-item-type crosshair,
   - mobile-first design.
   - No aim assist.
5. Publish in small chunks, one tested set per publish.

## Hard rules (the account is ONE moderation strike from a 7-day ban)

- ZERO new asset uploads. Built-ins and existing assets only. No text baked into images. No gore, skulls, weapons-realism, religious symbols, star logos, or anything suggestive.
- On any 403 or moderation response, stop.
- SOP Test stays PRIVATE. Never touch NEWSOP (10770615055). Never touch gamepass 2027030302. Never touch real player data.
- Locked systems stay byte-identical: Shop, DataSaveCore, DataManager, Battle Pass, purchase logic, KitAbilityUI/SOPActionHUD, CenterLootSpawner, FontEnforcer, RoundSystem, PillarCollapse, Water*, the Chronos cutscene, the Neo reveal, and the 7 blessing cutscene modules.
- No changes to blessings, avatars, odds or economy. Keep server world-clock freeze behaviour.
- Player-facing text says "blessing", never "power" or "kit".
- 0 new compile errors.

## When done

- Update the sop-workshop GitHub: commit your changes to branch instinct/unpublished-trials-2026-11-05 (PR #3), or to a new branch.
- Write a CHANGELOG entry listing each version: what changed, what was tested, and what wasn't.
- Write "the owner" and no personal info.
- Report back:
  - the versions;
  - each item, marked REWORKED / NEW / unchanged;
  - crosshair changes;
  - which proofs you got and which you didn't;
  - weak spots.
