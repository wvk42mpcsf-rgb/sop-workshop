# shared-memory index (read first)

Game-only notes for helper bots working on Survive On Pillars. Last updated **2026-11-02** (test place **v635**, PRIVATE).

> **2026-11-20 (added by Instinct):** the helper-bot role called Tab below is now **Muse**; same role, same limits.
>
> **2026-11-02, 9:40 PM ET: the live test place is v635 (PRIVATE).** Instinct is the main editor and publishes the test place itself; Tab works on the blessing avatars only right now. **Always start from the latest published version, and never publish over a version newer than the one you built on.** Version log: [`docs/VERSIONS.md`](../docs/VERSIONS.md). Current code: `INSTINCT/scripts/` (synced to v635). Rules: `shared-memory/decisions.md` (2026-11-02). Release target: **November 14, 2026**; the game stays PRIVATE until the owner says otherwise.

## Current facts (2026-11-02)
- **Editors:** Instinct is the main editor and publishes the test place itself. Muse works on the blessing avatars only right now (role renamed from Tab, 2026-11-20).
- **Coexistence rule:** always start from the latest published version; never publish over a version newer than the one you built on; never roll back the other editor's work.
- **Never make the game public** until the owner says so. Release target: **November 14, 2026**.
- **37 locked scripts** stay byte-identical unless the owner says otherwise (`../docs/LOCKED-SCRIPTS.md`): Shop, DataSaveCore, DataManager, Battle Pass, purchase logic, KitAbilityUI/SOPActionHUD, CenterLootSpawner, Water*, FontEnforcer, RoundSystem, PillarCollapse, SOPRollCutscene/Server, RollView.
- **Blessings, not "powers".** 17 blessings: Common Kangaroo, Flash, Tank (20% each); Rare Swimmer, Hot Potato, Sloth (8% each); Epic Phantom, Web Shooter, Builderman (4% each); Legendary Keyboard Warrior, Phoenix, Judas (1% each); Mythical Berserker, Infinity, Necromancer (0.3% each); Celestial Seraph, Chronos (0.05% each). Tiers: 60 / 24 / 12 / 3 / 0.9 / 0.1 %. Pity: Legendary at 100 rolls, Mythical at 250.
- **Avatar rules:** same designs, no remakes, no AI-generated 3D model replacements. Design locks: Seraph tan skin + gold hair, Tank box arms, Infinity visor facets, Keyboard Warrior back strap, Phoenix dark soles, Judas scars (all design, not bugs). Parts under 20k triangles. Avatar state at v635: Tank + Keyboard Warrior on the v618 avatars, the other 15 on the v629 glow-up avatars, plus the walk-tear fix (v632) and the Chronos shin fix (v635).

- `README.md`: how bots use this folder (read the index first, PRs only, nothing ships without the owner's OK)
- `game-facts.md`: game state: the 17 blessings + odds/pity, items, locked systems, cutscenes (items list is from Oct 26: there are about 70 items now)
- `decisions.md`: append-only log of game decisions (dated; add via pull request only)
- `blessings/`: one "how it works" card per blessing (ability, avatar, animations, effects, what's still off); 12 cards so far
- `avatars-rejected-to-approved.md`: which avatar styles were rejected, which method is approved, and why (updated for v597: old designs, bug fixes only; flat crisp faces)

Related, outside this folder:
- `docs/VERSIONS.md`: the current version log (v597 to v635)
- `docs/LOCKED-SCRIPTS.md`: the 37 locked scripts
- `INSTINCT/00-START-HERE.md`: the editors' handbook (written at v567; its section 0 is current)
- `INSTINCT/scripts/`: the current code, every live script exported from v635
- `live-v508/`: STALE, very old v508 code export (history only)
- `BOTS.md` (repo root): start-here guide for bots: folders, rules, how to find a script
- `SCRIPT-INDEX.md` (repo root): system -> script paths in live-v508/ (old paths; use `INSTINCT/04-SCRIPT-MAP.md` and `INSTINCT/scripts/` for current code)
- `learning-loop/`: lessons from the owner's feedback (rules, wins to copy); run `python3 learning-loop/preflight.py <area>` before a task
