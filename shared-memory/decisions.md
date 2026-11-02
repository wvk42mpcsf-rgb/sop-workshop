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
- Decision (2026-10-30): a version only counts as good when scripts (~1,263), the 17 avatar rigs AND the textured mesh parts (~374) are all there, before and after every publish. File size and script count alone are not proof. CLINE/tools/verify-place.luau checks all of it.
- Decision (owner, 2026-10-30 evening): the earlier editor is out; a new AI editor took over and the handbook moved out of FOLK/ (removed). One publisher at a time still holds.
- Decision (owner, 2026-10-31): Cline is now the main AI editor; the previous AI editor is out. CLINE/ is the handbook home. One publisher at a time still holds.
- Overnight 2026-10-31 (previous AI editor, see CLINE/LOG/2026-10-31-overnight/): v568-v574 published, each verified before and after (17 rigs, 374 textured parts, PRIVATE). 15 bug fixes, new Index (v573), new Daily Rewards + Free Rolls panels (v574), Infinity/Seraph descriptions reworded without "power" in the catalog and Blessings panel (the locked roll screen still has the old text and needs the owner's yes). Nothing was tested in a real client yet. Rollback targets: v573, v572, v567.

## 2026-11-01 — avatars: keep the old designs, bug fixes only (v596, v597)
- The owner rejected the overnight R6-format rebuild of 13 blessing avatars ("they all look horrible, stick to the old designs") and the simplified remakes of Chronos, Berserker and Judas. **Keep the old designs; only fix bugs.** Don't re-pitch rebuilds, remakes or restyles.
- **Face standard = faithful flat crisp redraw.** The face area becomes one smooth, even, matte surface (sculpted relief flattened), and the existing face is traced and redrawn crisp and flat at 2x: same shapes, colours, positions and eye size. Approved on Seraph (`facefix_nov1`), then applied to 14 blessings.
- **Rejected for faces:** bold outlines / restyled faces, shrinking the head, paint-only passes that leave the sculpted relief (Keyboard Warrior's "tin man" look).
- **Hard limits for every avatar part:** under 20,000 triangles (Roblox cuts more), smooth normals kept (don't let Studio recalculate), Size / CFrame / welds / part names unchanged, and no single piece (a coat, a cape, a lock of hair) split across two R6 parts.
- v596 (7:43 AM): all avatar bug fixes since v594 on the old designs, on top of the AI editor's v595. OK'd by the owner ("put them in the game now").
- v597 (7:23 PM): the face pass on 14 blessings + Keyboard Warrior, Kangaroo, Web Shooter, Seraph, Sloth and Flash fixes; avatar-only, all scripts byte-identical to v596. OK'd by the owner ("publish all of the fixes"). Details: `docs/VERSIONS.md`.
- **v597 is the base now.** Build on v597; re-publishing an older version wipes the avatar fixes.
- The "fix5" cleanup set is made but NOT published; it waits for the owner's OK.
## 2026-10-31 — v588–v592 (Cline)

- Read-only audit of v588 (the true live version at the time; the handbook still said v567): full game confirmed, PRIVATE confirmed, and v579–v588 logged here for the first time — an animation pass on all 17 rig `Animate` scripts plus a full avatar texture redo (old parts kept in `ServerStorage.SOPAvatarFix_Old`). See `CLINE-LIVE-AUDIT-v588.md`.
- v589 — `Cline Test` test blessing added at the owner's request ("I js wanna see what you can do"). Test-only: not in `KIT_POOL` (odds untouched), not in `BlessingCatalog` (not in the Index), no avatar rig, ability reusing the existing `kind = "knock"`. Backups in `ServerStorage.SOPv589_Removed`.
- v590 — not published by Cline: the `Cline Test` build plus three rig animation id fixes (Builderman jump/fall, Tank fall, Web Shooter fall).
- v591 — the exact v588 file published again to delete `Cline Test` at the owner's request. **Because a publish replaces the whole file, this also reverted v590.** Decision (Cline): delete a test blessing by re-publishing the exact pre-test file, never by hand-editing the five scripts back (less residue), but check first whether anything was published on top of the test build.
- Decision (owner, 2026-10-31): long bug sweep. v592 shipped three fixes, each verified by reading the code and by compile/place checks, **none tested in a real client**: Phantom's engine-drawn name/health tag no longer shows while phased; Necromancer's failed raise now says why ("No skeletons left…", "Too many skeletons out!", "No ground here…"); Seraph's glide pauses while Chronos's freeze is running and stops when she leaves the round. Full detail + the "looks wrong but may be intentional" list: `CLINE/LOG/2026-10-31-cline-v592-bug-sweep.md`.

- v593 (Cline, owner picked the options): Phoenix's dive is no longer aborted by Chronos's freeze - it holds in the air and carries on from the same point after the thaw (option c); a Hot Potato holder who goes in the water now still detonates where he went in, crediting the last passer (option b). Items #1 (Tank flop ignores parry), #3 (Judas teleports into a failed stab) and #6 (cooldowns tick in wall-clock through a freeze) stay as they are by the owner's call. Detail: CLINE/LOG/2026-10-31-cline-v592-bug-sweep.md.

- v595, 2026-10-31: `Players.MaxPlayers` in the place file is now **12** (was 60), so Studio playtests and private servers match the live server size. Property-only publish: scripts byte-identical, 1,367 / 17 rigs / 544 textured / 110 in rigs unchanged, re-download byte-identical, PRIVATE. Rollback = v594.
- v594, 2026-10-31 (Tab): re-applied the three rig animation id fixes that v591 had reverted (Builderman jump+fall `81909492805961`/`119155676006895`, Tank fall `123755281203497`, Web Shooter fall `70865482149042`). Verified present in the v594 download, carried forward into v595.
- v593, 2026-10-31 (owner: "make each server have a limit of 12 players"): the place's server size is now **12** (was 50), set with the Cloud API `PATCH /cloud/v2/universes/<u>/places/<p>?updateMask=serverSize`. That removes the 13th-player-stacks-on-player-1 case `RoundSystem` could hit with 12 pillars. No publish needed for this; visibility still PRIVATE. Note: the place FILE still says `Players.MaxPlayers = 60`, which only affects Studio/private servers — set it to 12 on the next publish that touches the file anyway.
