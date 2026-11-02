"""game_env — point the loop at the game files in this folder. Every script imports this first.

  game-lessons.md      the lessons (the source of truth, edited by pull request)
  game-feedback.jsonl  the evidence log (one JSON per line, append only)
  .local/              scratch: the rebuilt sqlite db, preflight log, reports (git-ignored)
"""
import os
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
LOCAL = os.path.join(HERE, ".local")
os.makedirs(LOCAL, exist_ok=True)
os.environ.setdefault("LOOP_DIR", LOCAL)
os.environ.setdefault("LOOP_FEEDBACK", os.path.join(HERE, "game-feedback.jsonl"))
os.environ.setdefault("LESSONS_MD", os.path.join(HERE, "game-lessons.md"))
os.environ.setdefault("LOOP_DB", os.path.join(LOCAL, "game-lessons.db"))
os.environ.setdefault("LOOP_REACTION_SOURCES", "owner")
