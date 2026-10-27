# Game decisions log (append-only)

Newest at the bottom. Add entries **through a pull request only**; never edit or delete past entries. Nothing ships without Nguyen's OK.

Format: `## YYYY-MM-DD — version`, then what was decided/changed and who OK'd it.

## 2026-10-26 — v509 (bug sweep fixes)
- Menu blank-click no longer closes menus.
- Item ammo nerfs now apply: Longbow 4, ThunderBat 4, Shadow Kunai 3, FrostAxe 3.
- Round-start stall exploit closed.
- Test commands hidden from players.
- Frost Axe toast changed to "CHILLED!".
- Held glow colours set per item (Firework Rocket, Rubber Ball, Jelly Wall, Mirror Decoy no longer copy Fireball's orange).
- OK'd by Nguyen.

## 2026-10-26 — v510 (roll card text)
- Roll result card shows the current blessing descriptions for all 17 blessings; long lines shrink to fit.
- OK'd by Nguyen.

## 2026-10-26 — v511 (bug sweep 2 fixes)
- Shadow Kunai blink fizzles instead of teleporting you into the sea when the hit knocks the target off.
- Judas cooldown is refunded (with a message) if the target dies, falls or leaves during the mark.
- The last test command hidden from the chat autocomplete.
- OK'd by Nguyen.

## 2026-10-27 — v512–v516 (new blessing avatars, test place only)
- 12 blessings got new 3D avatars made with the Phantom method (one approved concept -> 3D -> fitted onto the R6 body): v512 Phantom; v513 Judas, Keyboard Warrior, Necromancer, Flash; v514 Web Shooter, Builderman, Phoenix, Seraph; v515 Hot Potato, Berserker; v516 Chronos.
- Each has its own animations (idle, walk, run, jump + a signature move tied to the ability), uploaded as real animation assets.
- Abilities keep their gameplay and balance numbers; only the signature animation and new client-side effects were added.
- Chronos: the flat disc behind his head was removed; the sky hourglass now rises from his hip charm.
- Old rigs were moved to ServerStorage, not deleted. Locked systems unchanged. The test place stays private; nothing went to the live game.
- Asked for by the owner (all steps overnight, without waiting for review); not yet reviewed by him in game. Real-client checks: 5 of 12 passed so far, the rest still running.
- Decision (owner, 2026-10-26): every blessing avatar from now on uses the Phantom method; no hand-built avatars.
