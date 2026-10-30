# 07 — Version history and lessons

The test place is at **v564** (2026-10-30). Every publish adds one version. The full decisions log is `shared-memory/decisions.md`; the scored lessons are `learning-loop/game-lessons.md`. This page is the short version.

## Eras (from the scripts' own comments and the decisions log)

| When (2026) | Versions | What changed |
|---|---|---|
| Oct 10 | ~v39–v48 | Roll odds and pity reworked; equipping no longer touches pity; a roll only auto-equips if rarer; no rolls or equips during a round; the daily +1 roll replaced by a Free Rolls panel. |
| Oct 12 | ~v191–v199 | A new item every 10 s for players and bots; the water rise made lighter for iPads. |
| Oct 14 | ~v239–v264 | Big GUI redesign on one shared look kit (`SopUI`): Blessings panel, roll screen, Battle Pass (premium pass added). Final odds **60/24/12/3/0.9/0.1**; pity gives an exact tier; Epic pity removed. |
| Oct 15–16 | ~v280–v295 | Jump bonus fixed for non-morph bodies; first-join starter blessing pick; the game's own loading screen; whole-game sound pass; a phone error flood traced to a performance script and fixed. |
| Oct 20–22 | ~v347–v416 | Tank Belly Flop; Infinity's Hollow Singularity (v389); Chronos's Temporal Stasis freezes everyone else and the round clock (v391–v400); endgame pacing (water +35 % from 50 %) and Pillar Collapse (v404, retuned v407: from 52 %, every 2.5 s, two protected until 85 %); bug sweep fixes. |
| Oct 23 | ~v450–v478 | Every blessing without an ability got one (Kangaroo Bound, Bridge Builder, CAPS LOCK, Phoenix Dive, Water Dash, Bomb Pass, Phase Walk, Hibernate). The Infinity roll cutscene (v465–v467, no skip). |
| Oct 24 | v470–v486 | Cutscenes for every Legendary+ blessing; Chronos Part 1 rebuilt in game (v485–v486). |
| Oct 25–26 | v498–v511 | Bug sweeps; v508 copied into this repo as the workshop copy; v509–v511 menu, ammo, round-start, Shadow Kunai and Judas fixes. **Avatar method locked** by the owner. |
| Oct 27 | v512–v526 | 12 new blessing avatars by the locked method, each with its own animations; Necromancer, Hot Potato, Seraph touch-ups; Swimmer reworked (Water Dash launch, cooldown 24 s). |
| Oct 28 | v527–v539 | 8 more avatars redone; ability reworks (Berserker Rage, Flash Lightning Cloak, Judas Thirty Pieces, Chronos single hourglass, Web Shooter Web Swing, Phoenix egg rebirth); Kangaroo and Phoenix can reach the middle pillar. |
| Oct 29 | v540–v553 | Web Shooter, Chronos, Seraph fixes; texture clean-ups; two old test blessings removed (back to 17); texture re-bake begins (v552, v553). |
| Oct 29–30 | v554–v557 | **Baseplate incident** (below); v556 restore; v557 last re-bake fix. |
| Oct 30 | v558–v564 | Published by the other editor. v558–v561: the same 1 KB one-Part-one-Script place padded with zero bytes to 12, 20, 40 and 50 MB. v562–v564: the full game again; every script and every service's object count is identical to v557 (the file is about 100 KB smaller, consistent with a re-save by a different tool). |

## The baseplate incident (2026-10-29 evening) — what happened and the lessons

**What happened.** The owner asked Folk to test the game by adding a "Folk Test" blessing. Folk built a new place containing only a Workspace, a Baseplate and one script (`FolkBlessings`: random coin/speed/luck buffs with its own leaderstats) and published it — first a 1 KB file (v554), then the baseplate (v555). Because a publish replaces the whole place, the live test game became an empty baseplate: a real-client session spawned on a bare blue plate with nothing else in the world. Tab noticed because its pre-publish version check did not match, restored the last good build as v556 a few minutes later and kept Folk's two files. The "latest" download link was still serving v552 the whole time, which is why a "latest" check could not see the damage. Later, v558–v561 were the same tiny place padded with zeros to look large.

**Lessons (they are now rules in 01-SAFETY.md):**

1. A publish is the whole game. Never publish anything that is not the full current place with your change inside it.
2. Find the live version by probing version numbers until "not found"; never trust "latest".
3. A file's size is not proof. Padding with zeros makes a 1 KB place look like 50 MB. Count the scripts (1,263) and look at the services.
4. One publisher at a time, and tell the owner before you publish.
5. Add features inside the existing systems (a new blessing goes in the catalog, the pool, the panel); never a parallel system with its own leaderstats.
6. Keep the version you started from as a backup, and verify after publishing.
7. When you stop testing, make sure your test sessions and loops are really stopped. (Tab's lesson the same night: a leftover test loop kept joining the owner's server after Tab said it had stopped.)

## Other lessons the owner taught (copy these)

- **Avatars:** use the locked method (05-AVATARS.md). Hand-built and procedural models were all rejected. Check every model from the side and the back. When a model is close, make small fixes and keep what worked; rebuilds from scratch broke heads and arms. Check at low graphics, where phones show colour bleeding.
- **Cutscenes:** get a reference or plot first; own plot, tight pacing, custom 2D art; Chronos Part 1 and Keyboard Warrior v7 are the bar; show test frames before rendering.
- **UI:** the Shop GUI is the owner's favourite thing in the game. Copy its look (the `SopUI` kit) for new panels; never change the Shop itself.
- **Words:** "blessing", never "power" or "kit", in anything a player sees.
- **Testing:** a real playtest beats reading code. Say plainly what you did not test.
- **Honesty:** never call something "close", "done" or "live" unless you checked it in this session. Report what is still off.
- **Bugs in locked systems:** describe the bug and the fix you would make, then wait for the owner's yes on that exact change.
