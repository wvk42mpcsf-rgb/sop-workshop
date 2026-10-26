# shared-memory/ — game notes for helper bots

Shared, game-only memory for any bot helping with **Survive On Pillars**. Plain markdown, so any bot that can read this repo can use it.

## How to use it
1. **Read `MEMORY.md` first.** It is the index and says which file holds what.
2. **`game-facts.md`** is the current state of the game (version, blessings, odds, items, locked systems). Trust it over older notes, and over `live-v508/`.
3. **`decisions.md`** is an append-only log of game decisions, newest at the bottom.
   - Add to it **through a pull request only**. Never push straight to `main`, never edit or delete past entries.
   - One entry per decision: `## YYYY-MM-DD — vNNN (or "proposal")`, then what changed and who OK'd it.
4. Changes to `game-facts.md` also go through a pull request.

## Rules
- **Nothing goes into the game without Nguyen's OK.** A note here, a PR, or a decision entry is not approval. Nguyen (the owner) decides.
- **Locked systems** (Shop, saves/data, Battle Pass, purchases, round system, pillar collapse) are never changed without the owner, even if a fix looks obvious. Propose instead.
- **Game facts only.** No personal info about anyone, no phone numbers, no account or place IDs, no tokens, keys or passwords. If it isn't about the game, it doesn't belong here.
- Always say **"blessing"** (never "power" or "kit") in anything players see.

## Code reference
- `live-v508/` is the reference code export (v508). **The live game is now v511**, so some scripts have moved on since that export. Check `decisions.md` for what changed after v508.
