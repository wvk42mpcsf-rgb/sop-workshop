# learning-loop/ — how SOP's helpers get better every day

**The idea in one line:** every time the owner likes or hates something we made, we write it down,
and before starting new work we read the list. Mistakes that keep happening become **rules**.
Things he loved become **wins** to copy.

It's like a coach's notebook for the bots working on Survive On Pillars.

## The loop (5 steps)

1. **Make something** (a cutscene, a model, a bug fix, a UI).
2. **The owner reacts** ("fire", "mid", "boring", "looks good, publish it").
3. **Log it** in `game-feedback.jsonl` with `add_feedback.py`: what it was about, his words, and a score from -2 (hated it) to +2 (loved it).
4. **Re-score** with `lessons.py`. Each lesson gets points when new evidence backs it up:
   - a bad reaction that the lesson would have prevented = the mistake happened again (the lesson is real)
   - a good reaction where the lesson was followed = it works
   - old evidence slowly counts less (it loses half its weight every 3 weeks), so the list stays fresh
   - **3+ points from 2+ different reactions = RULE**
   - if new evidence proves a lesson wrong, it gets **RETIRED**
5. **Before the next job, run the preflight** and follow it:
   ```
   python3 learning-loop/preflight.py cutscene
   ```
   It prints 5-10 lines: the rules, the wins to copy, and the last thing the owner said about that area.

Then repeat. Every round, the checklist gets a little smarter.

## Files

| file | what it is |
|---|---|
| `game-lessons.md` | the lessons. **Read this first.** RULES (proven), WINS (copy these), LESSONS (still being tested), and NOTES at the bottom (the 3 rejected cutscene styles and why) |
| `game-feedback.jsonl` | the evidence log: one reaction per line, never edited, only added to |
| `preflight.py <area>` | the checklist before a task |
| `add_feedback.py` | adds one reaction to the log |
| `lessons.py` | re-scores every lesson and rewrites `game-lessons.md` (`--check` tells you if it's out of date) |
| `report.py` | a weekly scorecard: average score per area, better or worse than last week, the most repeated mistakes |
| `selfreview.py` | optional: guess the owner's reaction before he sees your work, then check if you were right |
| `loopcore.py`, `game_env.py` | the engine (plain Python, no installs needed) |
| `test_loop.py` | checks that everything works: `python3 learning-loop/test_loop.py` |

## Areas
`cutscene`, `avatar` (3D blessing models), `animation`, `vfx`, `render`, `bugfix`, `item`, `ui`, `blessing`, `workflow`, `general`.

## Example
```
python3 learning-loop/add_feedback.py --area cutscene --signal -2 --source owner \
    --about "Seraph v3 cutscene" --words "way too slow and boring" --by Muse --lesson G002
python3 learning-loop/lessons.py
python3 learning-loop/preflight.py cutscene
```

## Rules
- Game stuff only. No personal info about anyone, no IDs, keys, tokens or passwords.
- Changes come as a pull request (see `CONTRIBUTING.md`). Nothing goes into the game without the owner's OK.
- No GitHub Actions or automation in this repo. Everything is run by hand.
