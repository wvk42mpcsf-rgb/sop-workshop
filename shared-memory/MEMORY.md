# shared-memory index (read first)

Game-only notes for helper bots working on Survive On Pillars. Last updated 2026-10-26 (live v511).

- `README.md`: how bots use this folder (read the index first, PRs only, nothing ships without Nguyen's OK)
- `game-facts.md`: current game state: version, the 17 blessings + odds/pity, the 25 items, latest fixes, locked systems, cutscenes
- `decisions.md`: append-only log of game decisions (dated; add via pull request only)

Related, outside this folder:
- `live-v508/`: reference code export from v508 (the live game is v511)
- `BOTS.md` (repo root): start-here guide for bots: folders, rules, how to find a script
- `SCRIPT-INDEX.md` (repo root): system -> script paths in live-v508/
- `learning-loop/`: lessons from Nguyen's feedback (rules, wins to copy); run `python3 learning-loop/preflight.py <area>` before a task
