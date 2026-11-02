#!/usr/bin/env python3
"""selfreview.py — after a delivery, predict the owner's reaction; later, check the prediction.

  selfreview.py predict --area cutscene --delivery <msg ref or short text> --expect -1 --note "pacing still slow"
        -> logs a self_review event: what I delivered, what I think the owner will say (-2..+2), why
  selfreview.py resolve
        -> pairs each open prediction with his first reaction in the 24 h after it
           (same delivery ref first, else same area), logs the result (hit / miss / silent)
  selfreview.py outcome --area bugfix --signal +1 --note "v511 published, 0 errors in F9" [--delivery ref]
        -> logs an objective outcome (a publish that worked, a render that broke) as evidence
  selfreview.py calibration [--days 30]
        -> how well my guesses match the owner's reactions: sign hit-rate, mean error, bias
"""
import argparse, datetime as dt, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import game_env  # noqa: F401  (paths for the game files)
import loopcore as lc


def predict(area, delivery, expect, note):
    ts = lc.now()
    ref = delivery if (delivery and len(delivery) == 8 and all(c in "0123456789abcdef" for c in delivery)) else None
    e = {"id": lc.event_id("self_review", f"{delivery}|{ts.isoformat()}"), "ts": lc.iso(ts), "source": "self_review",
         "kind": "predict", "area": lc.norm_area(area), "signal": 0, "predicted": max(-2, min(2, int(expect))),
         "delivery": {"ref": ref, "text": "" if ref else (delivery or "")[:240]}, "note": note, "ref": None, "lesson_ids": []}
    lc.append_events([e])
    return e


def resolve(now=None, window_h=24):
    now = now or lc.now()
    evs = lc.read_events()
    done = {e.get("predict_id") for e in evs if e.get("source") == "self_review" and e.get("kind") == "resolve"}
    reacts = sorted([e for e in evs if e.get("source") in lc.REACTION_SOURCES], key=lambda e: e["ts"])
    out = []
    for p in [e for e in evs if e.get("source") == "self_review" and e.get("kind") == "predict" and e["id"] not in done]:
        t0 = lc.parse_ts(p["ts"])
        cands = [r for r in reacts if t0 < lc.parse_ts(r["ts"]) <= t0 + dt.timedelta(hours=window_h)]
        dref = (p.get("delivery") or {}).get("ref")
        hit = next((r for r in cands if dref and ((r.get("delivery") or {}).get("ref") == dref
                                                  or (r.get("artifact") or {}).get("ref") == dref)), None) \
            or next((r for r in cands if r.get("area") == p.get("area")), None)
        if not hit and now < t0 + dt.timedelta(hours=window_h):
            continue  # still waiting for him
        res = {"id": lc.event_id("self_review", "resolve:" + p["id"]), "ts": lc.iso(now), "source": "self_review",
               "kind": "resolve", "predict_id": p["id"], "area": p.get("area"), "predicted": p.get("predicted"),
               "actual": hit["signal"] if hit else None, "reaction_ref": hit.get("ref") if hit else None,
               "words": hit.get("words", "") if hit else "", "signal": 0, "ref": None, "lesson_ids": []}
        if hit:
            res["error"] = abs(res["predicted"] - res["actual"])
            res["sign_hit"] = (res["predicted"] > 0) == (res["actual"] > 0) and (res["predicted"] < 0) == (res["actual"] < 0)
            res["result"] = "hit" if res["sign_hit"] else "miss"
        else:
            res["result"] = "silent"
        out.append(res)
    lc.append_events(out)
    return out


def outcome(area, signal, note, delivery=None):
    ts = lc.now()
    e = {"id": lc.event_id("outcome", f"{note}|{ts.isoformat()}"), "ts": lc.iso(ts), "source": "outcome", "kind": "outcome",
         "area": lc.norm_area(area), "signal": max(-2, min(2, int(signal))), "note": note, "words": note,
         "delivery": {"ref": delivery} if delivery else None, "ref": None, "lesson_ids": []}
    con = lc.db()
    e["lesson_ids"] = [lid for lid, _, _ in lc.match_event(con, e)]
    lc.append_events([e])
    lc.link_events(con, [e]); lc.rescore(con)
    return e


def calibration(days=30, area=None):
    cut = lc.now() - dt.timedelta(days=days)
    rs = [e for e in lc.read_events() if e.get("source") == "self_review" and e.get("kind") == "resolve"
          and lc.parse_ts(e["ts"]) >= cut and (not area or e.get("area") == area)]
    scored = [r for r in rs if r.get("actual") is not None]
    if not scored:
        return {"resolved": len(rs), "scored": 0, "silent": len(rs)}
    return {"resolved": len(rs), "scored": len(scored), "silent": len(rs) - len(scored),
            "sign_hit_rate": round(sum(1 for r in scored if r["sign_hit"]) / len(scored), 2),
            "mean_abs_error": round(sum(r["error"] for r in scored) / len(scored), 2),
            "bias": round(sum(r["predicted"] - r["actual"] for r in scored) / len(scored), 2)}  # >0 = I'm too optimistic


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = ap.add_subparsers(dest="cmd", required=True)
    p = s.add_parser("predict"); p.add_argument("--area", required=True); p.add_argument("--delivery", required=True)
    p.add_argument("--expect", type=int, required=True); p.add_argument("--note", default="")
    s.add_parser("resolve")
    p = s.add_parser("outcome"); p.add_argument("--area", required=True); p.add_argument("--signal", type=int, required=True)
    p.add_argument("--note", required=True); p.add_argument("--delivery")
    p = s.add_parser("calibration"); p.add_argument("--days", type=float, default=30); p.add_argument("--area")
    a = ap.parse_args(argv)
    if a.cmd == "predict":
        print(json.dumps(predict(a.area, a.delivery, a.expect, a.note)["id"]))
    elif a.cmd == "resolve":
        r = resolve()
        for x in r:
            print(f"{x['area']:9} predicted {x['predicted']:+d} actual {x['actual'] if x['actual'] is not None else '—'} {x['result']}")
        print(f"{len(r)} predictions resolved")
    elif a.cmd == "outcome":
        print(outcome(a.area, a.signal, a.note, a.delivery)["id"])
    elif a.cmd == "calibration":
        print(json.dumps(calibration(a.days, a.area)))


if __name__ == "__main__":
    main()
