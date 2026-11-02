#!/usr/bin/env python3
"""preflight.py <area> — the 5-10 line checklist to read BEFORE starting a task.

  preflight.py cutscene        rules + wins ("copy this") + watching lessons for the area,
                               the 2 strongest general rules, and the last thing he said about it
  preflight.py bugfix --json   same, as JSON (for scripts)
Areas: cutscene avatar animation vfx render bugfix item ui blessing workflow general
       (aliases: bug, sweep, model, 3d, video, render, menu, items, ...)
Every run is logged to preflight_log.jsonl, so the weekly report can tell whether reading it helped.
"""
import argparse, datetime as dt, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import game_env  # noqa: F401  (paths for the game files)
import loopcore as lc


def build(area, limit=10):
    area = lc.norm_area(area)
    con = lc.db()
    lc.rescore(con)
    rows = [l for l in lc.lessons(con, area) if l["status"] != "retired"]
    rules = [l for l in rows if l["kind"] == "avoid" and l["status"] == "rule"]
    wins = [l for l in rows if l["kind"] == "win"]
    watch = [l for l in rows if l["kind"] == "avoid" and l["status"] == "watching"]
    general = [l for l in lc.lessons(con, "general", "rule") + lc.lessons(con, "comms", "rule")
               if l["kind"] == "avoid" and area not in ("general", "comms")][:2]
    week = [e for e in lc.read_events() if lc.norm_area(e.get("area")) == area and e.get("source") in lc.REACTION_SOURCES
            and lc.parse_ts(e["ts"]) >= lc.now() - dt.timedelta(days=7)]
    strong = [e for e in week if abs(e["signal"]) >= 2]
    last = max(strong or week, key=lambda e: e["ts"]) if week else None
    lines = []
    for l in rules[:4]:
        lines.append(("RULE", l))
    for l in wins[:3]:
        lines.append(("COPY", l))
    for l in watch[:2]:
        lines.append(("WATCH", l))
    for l in general:
        lines.append(("ALWAYS", l))
    return area, lines[:limit], week, last


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("area")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--task", default="", help="what you are about to do (logged)")
    a = ap.parse_args(argv)
    area, lines, week, last = build(a.area)
    avg = (sum(e["signal"] for e in week) / len(week)) if week else None
    with open(os.path.join(lc.LOOP_DIR, "preflight_log.jsonl"), "a", encoding="utf-8") as fh:
        fh.write(json.dumps({"ts": lc.iso(lc.now()), "area": area, "task": a.task,
                             "lessons": [l["id"] for _, l in lines]}) + "\n")
    if a.json:
        print(json.dumps({"area": area, "items": [{"tag": t, "id": l["id"], "text": l["text"], "score": l["score"]}
                                                  for t, l in lines], "week_reactions": len(week), "week_avg": avg}))
        return
    head = f"PREFLIGHT {area} — " + (f"last 7 days: {len(week)} reactions, avg {avg:+.1f}" if week else "no reactions in the last 7 days")
    print(head)
    if not lines:
        print("  (no lessons for this area yet: ask what good looks like, get a reference, show a test first)")
    for i, (tag, l) in enumerate(lines, 1):
        print(f" {i}. {tag:6} {l['text']}  [{l['id']}]")
    if last:
        print(f"  last word ({lc.short_date(last['ts'])}, {last['signal']:+d}): \"{' '.join(last['words'].split())[:110]}\"")


if __name__ == "__main__":
    main()
