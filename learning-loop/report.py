#!/usr/bin/env python3
"""report.py — weekly scorecard per area.

  report.py                 this week (last 7 days) vs the 7 days before; prints and saves reports/<year>-W<week>.md
  report.py --days 14       a different window
Columns: reactions, average signal (-2..+2), trend vs the previous window, praise/rejection counts,
the lessons broken most often (my recurring mistakes), and my prediction calibration.
"""
import argparse, collections, datetime as dt, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import game_env  # noqa: F401  (paths for the game files)
import loopcore as lc
import selfreview


def window(evs, start, end):
    return [e for e in evs if e.get("source") in lc.REACTION_SOURCES | {"outcome"} and start <= lc.parse_ts(e["ts"]) < end]


def arrow(cur, prev):
    if cur is None or prev is None:
        return "new" if cur is not None else "—"
    d = cur - prev
    return "↑ better" if d > 0.25 else "↓ worse" if d < -0.25 else "→ same"


def build(days=7, ref=None, save=True):
    ref = ref or lc.now()
    evs = lc.read_events()
    cur = window(evs, ref - dt.timedelta(days=days), ref)
    prev = window(evs, ref - dt.timedelta(days=2 * days), ref - dt.timedelta(days=days))
    con = lc.db()
    lc.rescore(con, ref)
    areas = sorted({e["area"] for e in cur + prev}, key=lambda a: -sum(1 for e in cur if e["area"] == a))
    yr, wk, _ = ref.isocalendar()
    out = [f"# SOP scorecard — week {yr}-W{wk:02d} (last {days:g} days to {ref.strftime('%b %d')})", "",
           "| area | reactions | avg | trend | + | − | top recurring mistake |", "|---|---|---|---|---|---|---|"]
    tot = [e["signal"] for e in cur]
    for a in areas:
        c = [e["signal"] for e in cur if e["area"] == a]
        p = [e["signal"] for e in prev if e["area"] == a]
        ca = sum(c) / len(c) if c else None
        pa = sum(p) / len(p) if p else None
        ids = {e["id"] for e in cur if e["area"] == a}
        viol = collections.Counter()
        for x in con.execute("SELECT lesson_id, event_id FROM evidence WHERE kind='violate'"):
            if x["event_id"] in ids:
                viol[x["lesson_id"]] += 1
        top = ""
        if viol:
            lid, n = viol.most_common(1)[0]
            t = con.execute("SELECT text FROM lessons WHERE id=?", (lid,)).fetchone()
            top = f"{lid} ×{n}: {t['text'][:60]}" if t else lid
        out.append(f"| {a} | {len(c)} | {'%+.1f' % ca if ca is not None else '—'} | {arrow(ca, pa)} | "
                   f"{sum(1 for s in c if s > 0)} | {sum(1 for s in c if s < 0)} | {top} |")
    out += ["", f"Overall: {len(tot)} reactions, avg {sum(tot) / len(tot):+.2f}" if tot else "Overall: no reactions this window."]
    worst = sorted([e for e in cur if e["signal"] <= -2], key=lambda e: e["ts"])[-3:]
    best = sorted([e for e in cur if e["signal"] >= 2], key=lambda e: e["ts"])[-3:]
    if best:
        out += ["", "Best moments:"] + [f"- {lc.short_date(e['ts'])} {e['area']}: \"{' '.join(e['words'].split())[:100]}\"" for e in best]
    if worst:
        out += ["", "Worst moments:"] + [f"- {lc.short_date(e['ts'])} {e['area']}: \"{' '.join(e['words'].split())[:100]}\"" for e in worst]
    rules = lc.lessons(con, status="rule")
    out += ["", f"Lessons: {len(rules)} rules, {len(lc.lessons(con, status='watching'))} watching, "
                f"{len(lc.lessons(con, status='retired'))} retired."]
    cal = selfreview.calibration(days)
    if cal.get("scored"):
        out.append(f"Calibration: {cal['scored']} predictions checked, sign right {int(cal['sign_hit_rate'] * 100)}%, "
                   f"mean error {cal['mean_abs_error']}, bias {cal['bias']:+} (positive = I expect better than he says).")
    else:
        out.append(f"Calibration: no checked predictions yet ({cal['resolved']} resolved, {cal['silent']} with no reaction).")
    text = "\n".join(out) + "\n"
    if save:
        os.makedirs(os.path.join(lc.LOOP_DIR, "reports"), exist_ok=True)
        with open(os.path.join(lc.LOOP_DIR, "reports", f"{yr}-W{wk:02d}.md"), "w", encoding="utf-8") as fh:
            fh.write(text)
    return text


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--days", type=float, default=7)
    ap.add_argument("--no-save", action="store_true")
    a = ap.parse_args(argv)
    print(build(a.days, save=not a.no_save), end="")


if __name__ == "__main__":
    main()
