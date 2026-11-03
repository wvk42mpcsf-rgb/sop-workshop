# shared-memory index (read first)

Game-only notes for helper bots working on Survive On Pillars. Last updated 2026-11-01 (test place **v597**, PRIVATE). **Build on v597**; re-publishing an older version wipes the avatar fixes.

- `README.md`: how bots use this folder (read the index first, PRs only, nothing ships without the owner's OK)
- `game-facts.md`: current game state: version, the 17 blessings + odds/pity, the 25 items, latest fixes, locked systems, cutscenes
- `decisions.md`: append-only log of game decisions (dated; add via pull request only)
- `blessings/`: one "how it works" card per blessing (ability, avatar, animations, effects, what's still off); 12 cards so far
- `avatars-rejected-to-approved.md`: which avatar styles were rejected, which method is approved, and why (updated for v597: old designs, bug fixes only; flat crisp faces)

Related, outside this folder:
- `docs/VERSIONS.md`: the current version log (v597 and later), with what is pending
- `INSTINCT/00-START-HERE.md`: the editors' handbook (written at v567)
- `live-v508/`: very old reference code export from v508; current code is in `INSTINCT/scripts/` (v567) plus the editors' later changes
- `BOTS.md` (repo root): start-here guide for bots: folders, rules, how to find a script
- `SCRIPT-INDEX.md` (repo root): system -> script paths in live-v508/
- `learning-loop/`: lessons from the owner's feedback (rules, wins to copy); run `python3 learning-loop/preflight.py <area>` before a task
