#!/usr/bin/env python3
"""test_loop.py — check the game loop works. Uses a scratch copy; your files are not changed.

  python3 learning-loop/test_loop.py
"""
import os, shutil, sys, tempfile, unittest, io
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
TMP = tempfile.mkdtemp(prefix="sop-loop-")
for f in ("game-lessons.md", "game-feedback.jsonl"):
    shutil.copy(os.path.join(HERE, f), TMP)
os.environ["LOOP_DIR"] = TMP
os.environ["LESSONS_MD"] = os.path.join(TMP, "game-lessons.md")
os.environ["LOOP_FEEDBACK"] = os.path.join(TMP, "game-feedback.jsonl")
os.environ["LOOP_DB"] = os.path.join(TMP, "t.db")
sys.path.insert(0, HERE)
import loopcore as lc  # noqa: E402
import lessons, preflight, report  # noqa: E402


def run(fn, *a):
    buf = io.StringIO()
    with redirect_stdout(buf):
        try:
            fn(*a)
        except SystemExit:
            pass
    return buf.getvalue()


class T(unittest.TestCase):
    def test_1_rebuild_is_stable(self):
        lessons.rebuild()
        first = open(os.environ["LESSONS_MD"]).read()
        con, changed = lessons.rebuild()
        self.assertFalse(changed, "a second rebuild must not change the file")
        for h in ("## RULES (proven)", "## WINS", "## LESSONS (watching)", "## NOTES"):
            self.assertIn(h, first)
        self.assertIn("3 styles were rejected", first)

    def test_2_preflight(self):
        out = run(preflight.main, ["cutscene"])
        self.assertIn("reference clip", out.lower())
        self.assertLessEqual(len(out.strip().splitlines()), 11)
        self.assertIn("render", run(preflight.main, ["render"]).lower())

    def test_3_feedback_moves_scores(self):
        con, _ = lessons.rebuild()
        before = con.execute("SELECT score FROM lessons WHERE id='G007'").fetchone()[0]
        lc.append_events([{"id": "g-test", "ts": lc.iso(lc.now()), "source": "owner", "area": "bugfix", "signal": -2,
                           "words": "none of those are real bugs (test)", "ref": None, "lesson_ids": ["G007"]}])
        con, _ = lessons.rebuild()
        after = con.execute("SELECT score, status FROM lessons WHERE id='G007'").fetchone()
        self.assertGreater(after[0], before)
        self.assertEqual(after[1], "rule")

    def test_4_report(self):
        self.assertIn("| area |", report.build(30, save=False))

    def test_5_privacy(self):
        import re
        bad = re.compile("|".join(["git" + "hub_pat_", "gh" + "p_[A-Za-z0-9]{8}", "ROBLO" + "SECURITY", r"\b\d{7,}\b",
                                   r"@\w+\.(?:com|net|org)"]), re.I)
        for f in os.listdir(HERE):
            if f.endswith((".md", ".jsonl", ".py")):
                with open(os.path.join(HERE, f), encoding="utf-8") as fh:
                    self.assertFalse(bad.search(fh.read()), f)


if __name__ == "__main__":
    ok = unittest.main(exit=False, verbosity=2).result.wasSuccessful()
    shutil.rmtree(TMP, ignore_errors=True)
    sys.exit(0 if ok else 1)
