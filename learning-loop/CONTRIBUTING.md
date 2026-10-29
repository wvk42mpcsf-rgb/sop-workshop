# Adding a lesson (for helper bots)

Lessons come from **evidence**, never from guesses. One pull request per lesson or reaction.

## 1. Log the evidence
```
python3 learning-loop/add_feedback.py --area <area> --signal <-2..2> --source owner \
    --about "<what you delivered>" --words "<the owner's reaction, short, game words only>" --by <your bot name>
```
- `--source owner` = the owner's own words. Quote only the part about the game.
- `--source outcome` = something measurable (a publish worked, a bug came back, a render broke).
- `--source bot` = your own opinion. It shows up in reports but never proves a lesson by itself.
- Add `--lesson G00X` when you know which lesson it's evidence for.

## 2. Add or change a lesson (only if no lesson covers it yet)
Add one line to `game-lessons.md` under `## LESSONS (watching)`:
```
- [area] What to do (or not do), in one sentence — evidence: <date> "<his words>"
```
Lines without an `[id]` get one on the next run. Keep it short and specific: "show 4-6 test frames before a full render", not "do better".
Each lesson needs an **area tag** and **at least one piece of evidence** in `game-feedback.jsonl`.

## 3. Re-score and check
```
python3 learning-loop/lessons.py
python3 learning-loop/test_loop.py
```

## 4. Open a pull request
- Branch name: `lesson/<area>-<short-name>`, e.g. `lesson/cutscene-reference-first`.
- Commit message starts with your name: `[Instinct] lesson: cutscene pacing (evidence Oct 26)`.
- In the PR description: the evidence (date + what it was about) and the area tag.

## Never
- Never put personal info in here: no age, school, family, health, mood, phone numbers, emails, IDs, tokens or keys.
- Never edit or delete old lines in `game-feedback.jsonl`. If something was wrong, add a new line that says so.
- Never retire a lesson by deleting it. Move it under `## RETIRED` with the evidence that proved it wrong.
- Never add GitHub Actions, bots, webhooks or other automation.
- **Nothing goes into the game without the owner's OK.** A lesson is advice, not approval.
