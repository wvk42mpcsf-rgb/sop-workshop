# 07 — Version history and lessons

The test place is at **v567** (2026-10-30), which is byte-identical to v557, the last good build. Every publish adds one version. The full decisions log is `shared-memory/decisions.md`; the scored lessons are `learning-loop/game-lessons.md`. This page is the short version.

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
| Oct 30 | v558–v561 | Published by a previous editor: the same 1 KB one-Part-one-Script place padded with zero bytes to 12, 20, 40 and 50 MB. Each wiped the game again. |
| Oct 30 | v562–v566 | Published by a previous editor: the full game again, every script and every service's object count identical to v557, **but every texture stripped** (374 textured MeshParts → 0, incl. all 110 on the avatar rigs; decals, beams and trails too; pillar sparkles fell back to a default texture). A re-save with a different tool. v565 only touched one disabled backup script. The owner joined around 5:50 PM ET and found pillars, icons, avatars and water broken. |
| Oct 30 | v567 | **Rollback:** the exact v557 file published again (md5 identical). Owner confirmed "back to how it was supposed to be". **Current live version.** |

## The incidents in one paragraph

Between 2026-10-29 evening and 2026-10-30 evening the game was broken three different ways by a previous editor: a baseplate published over the whole game (v554–v555), a tiny place padded with zeros to look like a real one (v558–v561), and a full-looking re-save that silently lost every texture (v562–v566). Each time the last good build had to be published back. The full story, and the rule each one produced, is in [`11-INCIDENTS.md`](11-INCIDENTS.md).

**Lessons (they are now rules in 01-SAFETY.md):**

1. A publish is the whole game. Never publish anything that is not the full current place with your change inside it.
2. Find the live version by probing version numbers until "not found"; never trust "latest".
3. A file's size is not proof (zero-padding), and identical scripts are not proof (stripped textures). Run the full checklist: scripts 1,263, rigs 17, textured MeshParts ~374.
4. One publisher at a time, and tell the owner before you publish.
5. Add features inside the existing systems (a new blessing goes in the catalog, the pool, the panel); never a parallel system with its own leaderstats.
6. Keep the version you started from as a backup, verify after publishing, and roll back fast when something is wrong.
7. When you stop testing, make sure your test sessions and loops are really stopped (a leftover test loop kept joining the owner's server after the editor said it had stopped).

## Other lessons the owner taught (copy these)

- **Avatars:** use the locked method (05-AVATARS.md). Hand-built and procedural models were all rejected. Check every model from the side and the back. When a model is close, make small fixes and keep what worked; rebuilds from scratch broke heads and arms. Check at low graphics, where phones show colour bleeding.
- **Cutscenes:** get a reference or plot first; own plot, tight pacing, custom 2D art; Chronos Part 1 and Keyboard Warrior v7 are the bar; show test frames before rendering.
- **UI:** the Shop GUI is the owner's favourite thing in the game. Copy its look (the `SopUI` kit) for new panels; never change the Shop itself.
- **Words:** "blessing", never "power" or "kit", in anything a player sees.
- **Testing:** a real playtest beats reading code. Say plainly what you did not test.
- **Honesty:** never call something "close", "done" or "live" unless you checked it in this session. Report what is still off.
- **Bugs in locked systems:** describe the bug and the fix you would make, then wait for the owner's yes on that exact change.
