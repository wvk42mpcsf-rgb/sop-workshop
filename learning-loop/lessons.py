#!/usr/bin/env python3
"""lessons.py — rebuild game-lessons.md from itself + game-feedback.jsonl.

  python3 lessons.py            re-score every lesson and rewrite game-lessons.md
  python3 lessons.py --check    don't write; exit 1 if the file is out of date (run this before opening a PR)
  python3 lessons.py list       print lessons with scores

How a lesson is scored (same engine as Tab's own loop):
  * each piece of evidence counts 1 or 2 (how strong the reaction was) and halves every 21 days
  * a bad reaction matching a lesson's `match` pattern  = the mistake happened again (proves the lesson)
  * a good reaction matching its `keep` pattern         = the lesson was followed and it worked
  * RULE   = score 3+ from 2+ separate pieces of evidence
  * RETIRED= evidence against it (`contradict`) outweighs the evidence for it
New lines you add to game-lessons.md without an [id] get one on the next run.
Everything after "## NOTES" in game-lessons.md is kept exactly as written.
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import game_env  # noqa: F401
import loopcore as lc

TITLE = "# SOP game lessons — read before you work on Survive On Pillars"
INTRO = ("Lessons from building SOP: what the owner rejected (avoid), what he loved (copy), and how proven each one is. "
         "Run `python3 learning-loop/preflight.py <area>` for a short checklist.")
NOTES = "## NOTES"


def rebuild(write=True):
    path = lc.LESSONS_MD
    raw = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
    notes = raw[raw.index(NOTES):] if NOTES in raw else ""
    if os.path.exists(lc.DB_PATH):
        os.remove(lc.DB_PATH)  # the md file is the truth; the db is rebuilt every run
    con = lc.db()
    head = raw[:raw.index(NOTES)] if notes else raw
    tmp = path + ".parse"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write(head)
    items = lc.parse_md(tmp)
    os.remove(tmp)
    for it in items:
        m = it.get("meta") or {}
        lid = it["id"] if it["id"] and re.match(r"^G\d+$", it["id"]) else None
        lc.add_lesson(con, m.get("area") or lc.classify_area(it["text"]), it["text"], m.get("match", ""), m.get("keep", ""),
                      m.get("contradict", ""), prior=float(m.get("prior", 1.0)),
                      prior_date=(m.get("prior_date") or None) and lc.parse_ts(m["prior_date"] + "T12:00:00"),
                      prior_events=int(m.get("prior_events", 1)), prior_note=it.get("evidence", "") if not m else "",
                      lid=lid, prefix="G", kind=m.get("kind", "win" if it["section"] == "win" else "avoid"),
                      status="retired" if it["section"] == "retired" else "watching")
        if it["section"] == "retired":
            con.execute("UPDATE lessons SET pinned_retired=1 WHERE text=?", (it["text"],))
    con.commit()
    events = lc.read_events()
    lc.link_events(con, events)
    known = {r[0] for r in con.execute("SELECT id FROM lessons")}
    for e in events:  # explicit links written by add_feedback.py --lesson (or by hand)
        for lid in e.get("lesson_ids") or []:
            if lid in known and (e.get("signal") or 0) != 0:
                lc.link(con, e, lid, "violate" if e["signal"] < 0 else "confirm", float(abs(e["signal"])))
    con.commit()
    lc.rescore(con)
    text = lc.render_md(con, path="", title=TITLE, intro=INTRO, with_meta=True)
    text = re.sub(r"^_Scored by .*_$", "_Scored by learning-loop/lessons.py from game-feedback.jsonl. RULE = score 3+ from 2+ "
                  "pieces of evidence; evidence halves every 21 days; contradicted lessons retire._", text, flags=re.M)
    if notes:
        text = text.rstrip("\n") + "\n\n" + notes.rstrip("\n") + "\n"
    changed = text != raw
    if write and changed:
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(text)
    return con, changed


def main():
    args = sys.argv[1:]
    if args[:1] == ["list"]:
        con, _ = rebuild(write=False)
        for l in lc.lessons(con):
            print(f"{l['id']} {l['status']:8} {l['kind']:5} {l['area']:9} {l['score']:5.1f}  {l['text'][:90]}")
        return
    con, changed = rebuild(write="--check" not in args)
    if "--check" in args:
        print("game-lessons.md is " + ("OUT OF DATE: run python3 learning-loop/lessons.py" if changed else "up to date"))
        sys.exit(1 if changed else 0)
    r = con.execute("SELECT status, COUNT(*) n FROM lessons GROUP BY status").fetchall()
    print(("rewrote" if changed else "no change to") + " game-lessons.md:", {x["status"]: x["n"] for x in r})


if __name__ == "__main__":
    main()
