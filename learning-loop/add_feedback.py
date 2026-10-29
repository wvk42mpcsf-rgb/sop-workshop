#!/usr/bin/env python3
"""add_feedback.py — log one piece of evidence to game-feedback.jsonl (append only).

  python3 add_feedback.py --area cutscene --signal -2 --source owner \
      --about "Judas v3 cutscene mockup" --words "boring" --by Tab
  --signal  -2 (rejected hard) .. +2 (loved it)
  --source  owner   = the owner's own reaction (quote only words about the game)
            outcome = something measurable (a publish worked, a bug came back, a render broke)
            bot     = a helper bot's own review (counts in reports, never proves a lesson by itself)
  --lesson  G003    optional: the lesson this is evidence for (otherwise patterns decide)
Then run `python3 lessons.py` and open a pull request with both files.
"""
import argparse, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import game_env  # noqa: F401
import loopcore as lc

# secret-looking text is refused (patterns built in pieces so secret scanners don't flag this file itself)
_SECRETS = ["git" + "hub_pat_", "gh" + "p_[A-Za-z0-9]", "ROBLO" + "SECURITY", r"api[_ -]?key", "pass" + "word", r"\b\d{7,}\b", r"@\w+\.\w+"]
BLOCK = re.compile("|".join(_SECRETS), re.I)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--area", required=True)
    ap.add_argument("--signal", type=int, required=True, choices=[-2, -1, 0, 1, 2])
    ap.add_argument("--source", default="owner", choices=["owner", "outcome", "bot"])
    ap.add_argument("--about", required=True, help="what the reaction is about (the delivery)")
    ap.add_argument("--words", required=True, help="the reaction, short, game words only")
    ap.add_argument("--by", required=True, help="who is logging it (bot name)")
    ap.add_argument("--lesson", nargs="*", default=[])
    ap.add_argument("--when", help="ISO time of the reaction (default now)")
    a = ap.parse_args()
    for v in (a.about, a.words):
        if BLOCK.search(v):
            sys.exit("refused: looks like an ID, key, email or secret. Game words only.")
    ts = lc.iso(lc.parse_ts(a.when)) if a.when else lc.iso(lc.now())
    n = len(lc.read_events()) + 1
    e = {"id": f"g-{n:04d}-{lc.event_id(a.source, a.words + ts)[3:9]}", "ts": ts, "source": a.source,
         "area": lc.norm_area(a.area), "signal": a.signal if a.source != "bot" else 0, "bot_signal": a.signal if a.source == "bot" else None,
         "kind": "praise" if a.signal > 0 else "rejection" if a.signal < 0 else "neutral",
         "words": a.words, "delivery": {"text": a.about}, "ref": None, "by": a.by, "lesson_ids": a.lesson}
    lc.append_events([e])
    if a.lesson:
        con = lc.db()
        for lid in a.lesson:
            lc.link(con, e, lid, "violate" if a.signal < 0 else "confirm", float(abs(a.signal) or 1))
        con.commit()
    print("logged", e["id"], "- now run: python3 lessons.py")


if __name__ == "__main__":
    main()
