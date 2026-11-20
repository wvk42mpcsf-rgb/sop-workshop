# Game decisions log (append-only)

Newest at the bottom. Add entries **through a pull request only**; never edit or delete past entries. Nothing ships without the owner's OK.

Format: `## YYYY-MM-DD — version`, then what was decided/changed and who OK'd it.

## 2026-10-26 — v509 (bug sweep fixes)
- Menu blank-click no longer closes menus.
- Item ammo nerfs now apply: Longbow 4, ThunderBat 4, Shadow Kunai 3, FrostAxe 3.
- Round-start stall exploit closed.
- Test commands hidden from players.
- Frost Axe toast changed to "CHILLED!".
- Held glow colours set per item (Firework Rocket, Rubber Ball, Jelly Wall, Mirror Decoy no longer copy Fireball's orange).
- OK'd by the owner.

## 2026-10-26 — v510 (roll card text)
- Roll result card shows the current blessing descriptions for all 17 blessings; long lines shrink to fit.
- OK'd by the owner.

## 2026-10-26 — v511 (bug sweep 2 fixes)
- Shadow Kunai blink fizzles instead of teleporting you into the sea when the hit knocks the target off.
- Judas cooldown is refunded (with a message) if the target dies, falls or leaves during the mark.
- The last test command hidden from the chat autocomplete.
- OK'd by the owner.

## 2026-10-27 — v512–v516 (new blessing avatars, test place only)
- 12 blessings got new 3D avatars made with the Phantom method (one approved concept -> 3D -> fitted onto the R6 body): v512 Phantom; v513 Judas, Keyboard Warrior, Necromancer, Flash; v514 Web Shooter, Builderman, Phoenix, Seraph; v515 Hot Potato, Berserker; v516 Chronos.
- Each has its own animations (idle, walk, run, jump + a signature move tied to the ability), uploaded as real animation assets.
- Abilities keep their gameplay and balance numbers; only the signature animation and new client-side effects were added.
- Chronos: the flat disc behind his head was removed; the sky hourglass now rises from his hip charm.
- Old rigs were moved to ServerStorage, not deleted. Locked systems unchanged. The test place stays private; nothing went to the live game.
- Asked for by the owner (all steps overnight, without waiting for review); not yet reviewed by him in game. Real-client checks: 5 of 12 passed so far, the rest still running.
- Decision (owner, 2026-10-26): every blessing avatar from now on uses the Phantom method; no hand-built avatars.

## 2026-10-27 — v517–v526 (avatar touch-ups + Swimmer, test place only)
- Necromancer: brown skin and a clean face (texture only). Hot Potato: hyper idle/walk/run/jump and a 3x self-bonk signature on his throw. Seraph: golden tan skin and golden hair (texture only).
- Swimmer: headless and inside-out leg fixed, brighter textures, a surfboard; Water Dash reworked into a physics launch out of the water (no pillar teleport), see-through trail tube removed, cooldown 14 -> 24 s.
- Each change asked for or OK'd by the owner before it went in. Test place only; nothing went to the live game.

## 2026-10-28 — v527–v539 (8 more blessing avatars + ability reworks, test place only)
- New avatars (Phantom method, made by the art helper, imported by the game helper): Berserker, Flash, Judas, Chronos, Web Shooter, Phoenix, Builderman, Keyboard Warrior.
- Abilities: Berserker rage look, Flash Lightning Cloak (invisible with outline, bots lose her), Judas Thirty Pieces (homing coin, teleport-behind shove), Chronos single hourglass that flies back onto his back, Web Shooter Web Swing (rope swing, strain meter, web snaps, 6 s regrow), Phoenix egg rebirth that hatches a flying true-phoenix bird.
- v539: Kangaroo hop and Phoenix dive can reach to and from the middle pillar.
- Asked for by the owner as one overnight job (avatars + abilities, then bug sweeps). Not yet reviewed by him in game. Real-client checks passed for most; Builderman's avatar still needs a real-client clip; known small mesh flaws are listed for follow-up.

## 2026-10-29 — v540–v557 (bug fixes, avatar detail passes, texture re-bake; test place only)
- Web Shooter (v540–v542): on a pillar top the web always targets the nearest standing pillar; the lifesaver reel replaces a free web when nothing is aimed; swing end and lifesaver move his body on the server along a path (server physics could not move a client-owned body).
- Chronos (v543, v545): walk/run hip swing toned down so his split coat no longer tears open; coat parts made double-sided so the back is no longer see-through.
- Seraph (v544): neck rotation in her dive and prayer-bow animations reduced so her new head no longer sinks into her collar.
- Texture fixes (v546–v550): Flash soles, Builderman teeth/neck strip/wave clip, Web Shooter hood smudge, Chronos hip slivers, Phoenix wing clasp; face smears on several avatars; seam padding on 47 textures; black hair-tip and edge chips cleaned.
- v551: the two test blessings were removed from the catalog and the blessings list (copies kept in ServerStorage). Blessing total is 17.
- Re-bake (v552, v553, v556, v557): body and head textures re-baked onto clean UV layouts for Chronos, Judas, Berserker, Builderman, Keyboard Warrior and Phoenix (human form). Same mesh, same look; cleaner at low graphics quality. A part was only swapped when measured at least 8% cleaner at low resolution and identical at full. Flash, Web Shooter, Seraph, the Phoenix bird and the egg/nest kept their textures (re-bake was not better). Old parts kept in ServerStorage for rollback.
- INCIDENT (v554, v555): a second AI editor published a tiny place and then a bare baseplate with its own blessing script over the test place, replacing the whole game. Restored as v556 from the last good build. v557 added the remaining re-bake fix.
- Decision (owner, 2026-10-29): only ONE editor publishes at a time; the other stops while someone is testing or publishing.
- Decision (2026-10-29): always download the exact highest version number before building (the "latest" download link can serve a stale copy), build on top of it, and never publish a blank or baseplate place. Re-check the version right before publishing and verify the whole game after.
- Decision (2026-10-29): new blessings go inside the existing blessing system (the catalog and the blessings list), never as a separate script with its own leaderstats.
- Decision (owner, 2026-10-29 evening): Tab's publishing and test joins are paused while the other editor tests. A newer full-size version from the other editor went live after v557; the next build must start from whatever is highest at that moment.
- Asked for by the owner ("keep on rebaking and fixing the avatars"). Re-bakes after v552 were not yet checked in a real client when work paused.

## 2026-10-30 / 2026-10-31
- INCIDENT (v562-v566, 2026-10-30): re-saved copies from a previous editor kept every script but lost ALL textures (374 textured mesh parts -> 0, including all 110 on the avatar rigs). Pillars, icons, water and blessing avatars looked broken in game. v567 (byte-identical to the last good build v557) restored it; the owner confirmed the game looked right again.
- Decision (2026-10-30): a version only counts as good when scripts (~1,263), the 17 avatar rigs AND the textured mesh parts (~374) are all there, before and after every publish. File size and script count alone are not proof. INSTINCT/tools/verify-place.luau checks all of it.
- Decision (owner, 2026-10-30 evening): the earlier editor is out; a new AI editor took over and the handbook moved out of FOLK/ (removed). One publisher at a time still holds.
- Decision (owner, 2026-10-31): Instinct is now the main AI editor; the previous AI editor is out. INSTINCT/ is the handbook home. One publisher at a time still holds.
- Overnight 2026-10-31 (previous AI editor, see INSTINCT/LOG/2026-10-31-overnight/): v568-v574 published, each verified before and after (17 rigs, 374 textured parts, PRIVATE). 15 bug fixes, new Index (v573), new Daily Rewards + Free Rolls panels (v574), Infinity/Seraph descriptions reworded without "power" in the catalog and Blessings panel (the locked roll screen still has the old text and needs the owner's yes). Nothing was tested in a real client yet. Rollback targets: v573, v572, v567.

## 2026-11-01 — avatars: keep the old designs, bug fixes only (v596, v597)
- The owner rejected the overnight R6-format rebuild of 13 blessing avatars ("they all look horrible, stick to the old designs") and the simplified remakes of Chronos, Berserker and Judas. **Keep the old designs; only fix bugs.** Don't re-pitch rebuilds, remakes or restyles.
- **Face standard = faithful flat crisp redraw.** The face area becomes one smooth, even, matte surface (sculpted relief flattened), and the existing face is traced and redrawn crisp and flat at 2x: same shapes, colours, positions and eye size. Approved on Seraph (`facefix_nov1`), then applied to 14 blessings.
- **Rejected for faces:** bold outlines / restyled faces, shrinking the head, paint-only passes that leave the sculpted relief (Keyboard Warrior's "tin man" look).
- **Hard limits for every avatar part:** under 20,000 triangles (Roblox cuts more), smooth normals kept (don't let Studio recalculate), Size / CFrame / welds / part names unchanged, and no single piece (a coat, a cape, a lock of hair) split across two R6 parts.
- v596 (7:43 AM): all avatar bug fixes since v594 on the old designs, on top of the AI editor's v595. OK'd by the owner ("put them in the game now").
- v597 (7:23 PM): the face pass on 14 blessings + Keyboard Warrior, Kangaroo, Web Shooter, Seraph, Sloth and Flash fixes; avatar-only, all scripts byte-identical to v596. OK'd by the owner ("publish all of the fixes"). Details: `docs/VERSIONS.md`.
- **v597 is the base now.** Build on v597; re-publishing an older version wipes the avatar fixes.
- The "fix5" cleanup set is made but NOT published; it waits for the owner's OK.

## 2026-11-02
- Decision (owner, 2026-11-02): Instinct is the AI editor now. The handbook folder is `INSTINCT/`.
- Avatars (2026-11-02, v619–v635): the owner said the v619–v629 avatar passes made the avatars worse. v630 rolled all 17 back to v618; v631 is the owner's mix: **Tank and Keyboard Warrior on the v618 avatars, the other 15 on the v629 glow-up avatars**. v632 added the walk-tear fix (Chronos, Phantom, Berserker, Necromancer, Keyboard Warrior, Builderman, Flash), OK'd by the owner ("Sure"). v635 fixed the Chronos shin patches. Details: `docs/VERSIONS.md`.
- Decision (owner, 2026-11-02): **Instinct is the main editor and publishes the test place itself. Tab works on the blessing avatars only right now.**
- Rule (2026-11-02, replaces "one publisher at a time"): two editors publish now, so **always start from the latest published version and never publish over a version newer than the one you built on.** If the version moved while you worked, rebuild on top of it; never roll back the other editor's work.
- Rule (owner): avatar fixes keep the same designs; no remakes or AI-generated replacement models; no texture recolour/contrast passes. Design locks: Seraph tan skin + gold hair, Tank box arms, Infinity visor facets, Keyboard Warrior back strap, Phoenix dark soles, Judas scars. An avatar change only counts after it is seen walking in the real game and the owner has seen pictures.
- Rule (owner): the game stays PRIVATE; never make it public until the owner says so. Release target: November 14, 2026.
- Rule: the 37 locked scripts (`docs/LOCKED-SCRIPTS.md`) stay byte-identical unless the owner says otherwise. Player-facing word: "blessing", never "power".

## 2026-11-03 / 2026-11-04
- Decision (owner, 2026-11-03): **official release date is November 13, 2026** (replaces November 14).
- Decision (owner, 2026-11-03): the core loop is the biggest problem: players can't reach each other's pillars and end up waiting for items. **Rejected:** a pillar-leap ability for everyone, and a basic shove. **Approved as a test:** "Closing Pillars": during a round the outer pillars slide toward the middle (at 18 s, 36 s and 54 s of round time, 4 s eased slides) so everyone ends up in reach, plus **an item every 5 s while the test is on**.
  - Closing Pillars is **OFF by default** (`ReplicatedStorage.ClosingPillars`, a BoolValue, false). `/closing on|off` in chat works only for the game's creator and the test account; it takes effect at the next round start. With it off, gameplay is exactly as before.
  - Fact found while building it: the 10 s item timer is `ITEM_INTERVAL` in **RoundSystem** (locked). **CenterLootSpawner is the 25 s legendary orb**, not the item timer. Both stayed byte-identical: the extra item comes from the new ClosingPillars script, halfway through each 10 s cycle, using the same pick and the same cap.
  - Shorter rounds are still open (RoundSystem is locked, so only the owner can OK a number).
  - Working since **v676** (a start-up safety check had switched it off on v674: the middle pillar's pivot is turned on its side, so its box read far too wide; v676 measures the real footprint).
- Overnight 2026-11-03 → 04 (all PRIVATE, no uploads, locked scripts byte-identical): v661/v662 terrain water + smooth water rise; v663/v665/v667 Items GUI revamp (rarity card grid + detail card, each potion a slowly spinning 3D bottle built from parts, no images); v664/v669 end-of-round results card (shows when you're knocked out); v672 rolled back a low-graphics toggle that gave no fps gain; v676 Closing Pillars; v677 latest.
- **Rule (2026-11-04, publishing): never download "latest" to build on.** The latest-download link served a stale copy for minutes after a publish, and two editors' publishes wiped each other's work that night. Always read the current version NUMBER, download that exact version, and re-check the number right before publishing.

- **Overnight 2026-11-05 → 06 (all PRIVATE, no uploads, locked scripts byte-identical).** Another editor published v724–v731 first; Tab's helper built on v731 (version number read first, exact version downloaded). v732 = lobby revamp, v733 = lobby polish + two item fixes. Not played in a real client yet. Details: `docs/RELEASE_READINESS_NOV13.md`; changelog: `docs/VERSIONS.md`.
- **Decision (2026-11-05, the owner): the lobby is built AROUND the glass platform, never on it.** The owner asked for a much better lobby (reference: a popular sword-duel game's lobby) with a hard rule: do not change, move, resize or retexture the glass platform. The decor (`Workspace.LobbyHub.LobbyDecor`, about 360 anchored parts, client animation only while in the lobby) was checked against the glass platform's size, position and material before and after every publish. Open: some zone slabs sit on the outer edge of the glass (the glass itself is unchanged but partly covered); pull them off if the owner prefers.
- **Decision (2026-11-06): Swap Blaster cancels the swap and refunds the charge when any landing check fails** (whole-body room at both ends, no landing in or under the rising water, solid ground close below). A swap never puts a player inside geometry or in the water.
- **Decision (2026-11-06): a Hookshot shot that misses keeps its charge** (out of range, into the water, or a projectile error), with a "Missed - shot saved!" toast. Refused anchors already refunded since v723.
