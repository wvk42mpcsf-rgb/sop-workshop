# SOP Test version log (current)

The test place stays **PRIVATE**. Newest first. One entry per published version: the base it was built on, what changed, how it was checked, and what was NOT checked.
Older history: `docs/SOP-TEST-CHANGELOG.md` (v207 to v499, mixed order), `INSTINCT/LOG/` (v568 to v574) and `shared-memory/decisions.md`.

> **Current: v733 (2026-11-06, PRIVATE).** Always start from the latest published version: download the exact highest version number before any edit, and re-check it right before you publish. Never publish over a version newer than the one you built on (two editors publish now: Instinct for the game, Tab for avatars). Re-publishing an older version wipes everything after it. The `place/` folder holds a very old v508 copy: never build from it.
>
> **Who publishes:** Instinct (main editor, publishes itself) and Tab (blessing avatars only). Every publish so far: PRIVATE, 37 locked scripts byte-identical to the base (list: `docs/LOCKED-SCRIPTS.md`), 0 new compile errors, 17 avatar rigs.

## v733 — 2026-11-06, ~1:21 AM ET (live, PRIVATE) — Tab (lobby polish + Hookshot/Swap Blaster fixes)
- **Base:** v732. Lobby: added the plinth top signs and the four corner pillars (the decor is now ~360 parts). `ServerScriptService.ItemHandler`: a **Hookshot** miss (out of range, into the water, or a projectile error) keeps its charge. **Swap Blaster** `swapSafe` now checks for full-body room (a 4.2 x 5.35 x 2.2 box turned to the arriving player's facing), uses the live water line (Arena.WaterController.KillPlane) and requires ground under the spot within 60 studs. A failed check cancels the swap and refunds the charge.
- **Checked:** md5 by version 555475d7; glass `MainPlatform` Size, CFrame and Material (plus color, transparency and collide) identical to the base; 268 locked/protected scripts identical; compile errors 51 -> 51; 17 rigs; secret scan clean.
- **Not checked:** no real-client play of any of this.

## v732 — 2026-11-06, ~1:06 AM ET (PRIVATE) — Tab (lobby revamp)
- **Base:** v731. New `Workspace.LobbyHub.LobbyDecor` (Blade Ball-style lobby, built only from parts, built-in materials, built-in particles and SurfaceGui FredokaOne text; no uploads): neon edge glow, spawn ring pad, leaderboard ring pads, dashed guide strips, Hall of Fame slab with #1 MOST WINS / MOST ROLLS plinths, floating title, east/west pillar gardens, Pillar Falls (fountain, channel, waterfall off the south edge). New client script `StarterPlayerScripts.SOPLobbyDecorFX` (~12 Hz, lobby only). No Lighting changes. The glass platform is untouched.
- **Checked:** md5 by version d81a8d94; glass identical; locks identical; compile 51 -> 51; 17 rigs.
- **Not checked:** no real-client play. The preview images were made with an offline renderer, not Roblox.

## v648 — 2026-11-03, ~8:54 AM ET (live, PRIVATE) — Tab (cutscenes v4, final)
- **Base:** v647. Pass-2 fixes: Seraph's pupil dive shows a ring tunnel; Berserker's RAGE meter fits narrow screens and the crack overlay is lighter; Infinity and Necromancer openings are brighter. Only these 4 modules changed. v643 -> v648 overall: 8 cutscene modules changed (Neo + 7 scenes), Chronos and 1482 other scripts byte-identical, 116 locked/sensitive scripts identical, 17 rigs, 0 compile errors.

## v647 — 2026-11-03, ~8:48 AM ET (PRIVATE) — Tab (cutscenes v4)
- **Base:** v646. New Berserker, Infinity, Necromancer; Phoenix + Judas pass 2. Recorded all 5 in the real client.

## v646 — 2026-11-03, ~8:37 AM ET (PRIVATE) — Tab (cutscenes v4)
- **Base:** v645. New Phoenix + Judas, Keyboard Warrior pass 2, reveal backdrop changed to an opaque deep night-blue (warm hues read brown on the old tint).

## v645 — 2026-11-03, ~8:30 AM ET (PRIVATE) — Tab (cutscenes v4)
- **Base:** v644. Seraph pass 2 (ice-blue reveal, rays fade during the dive) + new Keyboard Warrior.

## v644 — 2026-11-03, ~8:25 AM ET (PRIVATE) — Tab (cutscenes v4)
- **Base:** v643. New Seraph (the eye) + engine primitives; the reveal backdrop is opaque. Every v4 publish: PRIVATE, verified md5, only cutscene modules changed, locked scripts byte-identical, 17 rigs, secret scan clean. No assets uploaded.

## v643 — 2026-11-03, ~12:52 AM ET (PRIVATE) — Tab (cutscenes v2, final)
- **Base:** v642. The reveal camera now faces each rig's own front (its root part), not the model pivot: Phoenix's pivot is turned 180 degrees and its reveal showed its back. Phoenix's opening is brighter. Only `Neo` and `Phoenix` changed; 1488 other scripts byte-identical; 17 rigs.
- **Checked:** Phoenix, Judas, Berserker, Infinity, Necromancer, Seraph and Chronos played with their reveals in the real client (all rigs front-facing).

## v642 — 2026-11-03, ~12:33 AM ET (PRIVATE) — Tab
- **Base:** v641. Pass 3: Infinity's emblem is the angular visor with the infinity sign as its lens. Every emblem sits in a third counter-rotating rune ring. Harder hits (second shockwave, hue flash, camera kick). Seraph's BEHOLD moved above the wings, Necromancer's silence is true black, and Berserker's RAGE meter is bigger.

## v641 — 2026-11-03, ~12:17 AM ET (PRIVATE) — Tab
- **Base:** v640. Pass-1 fixes from real-client recordings. The scene images now preload before the screen goes black (lead-in ~2.5 s -> ~1 s). The reveal opens out of a white flash instead of a hard cut, with a smaller rig/name and a tinted bubble fill to match the reference reveal screens. Seraph's sky is near-black + gold instead of beige-brown, the Judas crack is brighter, and spaced titles have even letter gaps. Only the 8 cutscene modules changed; 1482 other scripts byte-identical; 17 rigs.
- **Checked:** all 8 cutscenes + reveals played end to end in the real client (test alt), click closes the reveal. **Not checked:** phone/touch, low graphics.

## v640 — 2026-11-03, ~12:04 AM ET (PRIVATE) — Tab
- **Base:** v639. Each v2 scene gets `play2D` (v639 played nothing: the shell took its 3D path), plus a sound track per cutscene timed to its beats (7 new audio assets).

## v639 — 2026-11-02, ~11:51 PM ET (PRIVATE) — Tab
- **Base:** v638. Cutscenes v2: new 2D engine `Neo` + 7 new Legendary+ cutscenes (Keyboard Warrior, Phoenix, Judas, Berserker, Infinity, Necromancer, Seraph). An Anime-Adventures-style reveal follows every Legendary+ cutscene, Chronos included. Infinity now goes through `SOPBlessingCutsceneServer` like the others. Old cutscenes (2D packs, old 3D Infinity LocalScript, pre-change script copies) moved to `ServerStorage.SOPCutscene_Old`, not deleted. Changed scripts: `SOPBlessingCutsceneServer`, `SOPRollCutsceneServer`, `SOPBlessingCutscenes.Chronos` (ending only) + the new modules. See `docs/CUTSCENES.md`.

## v636 to v638
- Avatar work (Tab's avatar worker); see its own notes.

## v635 — 2026-11-02, ~9:36 PM ET (live, PRIVATE) — Tab
- **Base:** v634 (Instinct's). Avatar-only: Chronos's two leg meshes get a flat cap at the cut instead of the tall inner sleeve from v632, so the small dark patches on the front of both shins are gone (rest pose matches v631). Old legs kept as `ServerStorage.SOPAvatarFix_Old.Chronos_Skin_Left Leg_pre_walk2` / `..._Right Leg_pre_walk2`. Every script is byte-identical to v634.

## v634 — 2026-11-02, evening — Instinct
- **Base:** v633. Removed the "Instinct Test" entry from the Blessings panel list again (`StarterGui.BlessingsGUI.BlessingsView`). Only that script changed; the place is otherwise identical to v633 (no instances added or removed). Two blank lines added at the end of BlessingsView in v633 remain.

## v633 — 2026-11-02, evening — Instinct
- **Base:** v632. Added a test entry `{name="Instinct Test", rarity="COMMON", desc="Test blessing - does nothing."}` to the Blessings panel list in `StarterGui.BlessingsGUI.BlessingsView` (display list only; not in `KitHandler`'s roll pool or `BlessingCatalog`). Only that script changed. Removed again in v634.

## v632 — 2026-11-02, 8:56 PM ET — Tab
- **Base:** v631. Walk-tear fix: pieces that rode on the legs/arms and tore apart when walking were moved onto the torso as welded pieces (same geometry and textures). Chronos (coat, big), Phantom (cloak), Berserker (back fur), Necromancer (robe flaps), Keyboard Warrior (strap bit), Builderman, Flash (small bits). 11 limb meshes trimmed, 11 torso pieces added: avatar MeshParts 117 → 128. Checked walking in the real client (Chronos, Phantom). Known issue: small dark patches on Chronos's shins at rest (fixed in v635). Note: rebuilding rigs from older sources undoes this fix unless it is re-applied.

## v631 — 2026-11-02, 8:14 PM ET — Tab
- **Base:** v630. The owner's mix: **Tank and Keyboard Warrior on the v618 avatars**, the other 15 blessings on the v629 glow-up avatars. Old copies kept in `ServerStorage.SOPAvatarFix_Old`.

## v630 — 2026-11-02, 8:11 PM ET — Tab
- **Base:** v629. Rollback of all 17 avatar rigs to their v618 state after the owner said the v619–v629 avatar passes made them worse. v629 rigs kept as `ServerStorage.SOPAvatarFix_Old.<Rig>_pre_rollback`. Scripts unchanged (the v621 script fixes stay).

## v619 to v629 — 2026-11-02, afternoon/evening — Tab (avatar passes; all PRIVATE)
- **v619:** Keyboard Warrior head: dark-teal streaks on the cheeks fixed (UV).
- **v620:** Keyboard Warrior head made double-sided to close see-through gaps in the hair.
- **v621:** script fixes: the VICTORY card shows the winner's display name (like the podium); Pole Vault lift raised.
- **v622:** Swimmer head made double-sided (goggle-strap hair gap), OK'd by the owner.
- **v623:** Keyboard Warrior head mesh/texture, Chronos head, Builderman neck fill and torso texture.
- **v624:** Builderman torso texture pass 2 (added two small artifacts).
- **v625:** fixed v624's two artifacts; Chronos collar/hair above the ear repainted; Builderman neck slit closed.
- **v626:** "glow-up" pass 1: Swimmer smooth normals (big), Builderman face, Judas torso brought under 20k triangles, Necromancer.
- **v627:** glow-up pass 2 (subtle): Phoenix, Phantom, Sloth, Chronos, Keyboard Warrior.
- **v628:** another publish in the same glow-up pass (v626–v629).
- **v629:** glow-up final: Swimmer (checked live), Tank ears, Infinity symbol, Judas (scars restored), Builderman. The owner later said several of these looked worse (Tank's stomach "veiny", Keyboard Warrior's head), which led to v630/v631.
- Lesson: renders are not proof. Avatar changes are now checked walking in the real game and shown to the owner before they count as done.

## v598 to v618 — 2026-11-01 night to 2026-11-02 afternoon (all PRIVATE)
- **v598, v601, v602 (Tab, overnight):** avatar mesh fixes on Builderman, Flash, Necromancer, Phantom, Keyboard Warrior, Web Shooter, Phoenix, Seraph, Chronos, Sloth.
- **v599, v600, v603–v609 (Tab, overnight job):** main menus restyled in the Shop GUI's look (the Shop itself unchanged), bow-style aiming for aimed items (no lock-on on mobile), item VFX, and about 45 new items (movement + combat; 70 items total). "Hot Potato" the item was renamed "Spud Bomb".
- **v610–v613 (Tab, day job):** no-homing fixes (Kick Me Sign, Grabby Hand, Thunder Cloud, Wind-Up Chomper), item fixes found in the real client, a one-line server aiming fix (v613). A test-only item-giver chat command `/ti` exists, gated to the test account and creator, and only runs on the test place: **remove it before release.**
- **v614:** Smoke Bomb see-through fix, Magma Wrench thin rings, hit-direction chevron for bot hits, Lasso tune.
- **v615:** 3 new movement items (Cloud Walkers, Pole Vault, Bounce Helmet, all Rare) + Stomp Boots aim ring.
- **v616:** small item fixes. **v617:** grey Smoke Bomb screen tint (works on low graphics). **v618:** Chronos head texture.

## v597 — 2026-11-01, 7:23 PM ET (PRIVATE)
- **Base:** v596. Built inside the downloaded v596 file; v596 was still the highest version when re-checked right before publishing.
- **File check:** md5 `de3038afbe54124fb57a7154ae2db180`. The published file was downloaded back and is byte-identical to the built file.
- **Avatar-only change:** 27 parts swapped (22 new meshes, 24 new textures). Only `MeshId`/texture changed; every Size, CFrame, weld, child and part name is the same.
  - **Crisp flat face pass on 14 blessings:** Seraph, Kangaroo, Keyboard Warrior, Web Shooter, Sloth, Flash, Builderman, Berserker, Chronos, Hot Potato, Judas, Necromancer, Phantom, Phoenix. The face area is one smooth matte surface and the same face is redrawn crisp and flat at 2x (same shapes, colours and positions).
  - **Keyboard Warrior:** sculpted face relief (the "tin man" look) flattened, brows redrawn as clean strokes in the same colour and shape, side locks and hair chips cleaned.
  - **Kangaroo:** smoother haunch legs (both legs) and torso, plus the leg texture.
  - **Web Shooter:** clean wrist cuffs on both arms (no more black smears on the hands); face redone from the v596 face.
  - **Seraph:** gems on the backs of both bracers (were a black hole and a blurry pixel block). Texture only.
  - **Sloth:** right leg is solid now (it had no side walls); it is his own left leg mirrored, with the left-leg texture.
  - **Flash:** cleaned arms, plus cleaned torso and leg textures.
  - **Untouched:** Tank, Swimmer, Infinity.
- **Scripts:** all 1,367 scripts are byte-identical to v596, including every locked system (Shop, saves/data, Battle Pass, purchases, round system, pillar collapse, roll cutscene, RollView, water, fonts, action HUD, center loot).
- **Checks:** 17 avatar rigs and 117 avatar MeshParts present; full rig diff shows only the 27 intended parts changed; every new part is under 20,000 triangles (largest 19,600) and kept all its triangles on import; smooth normals kept; secret scan clean; no player data or game pass touched. Renders of all 17 blessings (front and back) and close-ups of the 14 new heads made from the published file.
- **Rollback:** the 27 old parts are kept in `ServerStorage.SOPAvatarFix_Old`, labelled `_pre597`. Rolling back the whole place = republish v596 (loses only these avatar fixes).
- **NOT checked yet:** a real-client play-test (full and lowest graphics quality, phone). Animations were not changed, but nobody has watched the new parts move in a real game yet.

## Pending at v597 (STALE: superseded by the v598–v635 avatar work above; kept for history)
The "fix5" cleanup set, files only:
- Seraph: bracer backs (shards gone, gem and gold curls like the front), smeared inner arm sides repainted, the pixel-blocky bits behind her head made clean gold.
- Sloth: the pyjama print continues onto the inner side of the new right leg.
- Builderman, Flash, Necromancer, Phantom: smeared inner sides of all 4 limbs repainted from each blessing's own outer side (Necromancer's boots kept exactly).
- Web Shooter: wrist edge where the cuff meets the sleeve band made near-straight.
- Keyboard Warrior and Chronos: hair cleanup (skin shards between Keyboard Warrior's side locks and face made hair-coloured; navy smudges on Chronos's hair made hair-coloured).
- Known leftovers not fixed: torso sides under the arms on those 4 blessings (hidden by the arms), Chronos's ragged collar fringe, two tiny dark flaps on Keyboard Warrior's bang tips, a few small dark spikes on Web Shooter's inner wrist.

## v596 — 2026-11-01, 7:43 AM ET
- **Base:** v595 (the AI editor's latest). Added every avatar bug fix made since v594 on the **old designs** (the owner: keep the old designs). Scripts unchanged from v595.

## v568 to v595
- Published by the AI editors (see `INSTINCT/LOG/` and their PRs). v568 to v574 are listed in `INSTINCT/LOG/2026-10-31-overnight/`.
