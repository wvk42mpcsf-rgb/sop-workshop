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
