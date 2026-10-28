"""Dev tool: top-down PNG of a Neon Nexus dump. Usage: render.py dump.json out.png [title] [fill.json]"""
import json, sys, math
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon, Circle, Rectangle
sys.path.insert(0, __import__("os").path.dirname(__file__))
from coverage import DISTRICTS, cover_mask, report

def footprint(p):
    sx, sy, sz = p["size"]; c = p["cf"]
    R = np.array(c[3:12]).reshape(3, 3)
    pos = np.array(c[0:3])
    if p["shape"] in ("Cylinder",):
        # local X is the axis; draw the projection of the box
        pass
    pts = []
    for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        best = None
    corners = []
    for dx in (-1, 1):
        for dy in (-1, 1):
            for dz in (-1, 1):
                w = pos + R @ (np.array([dx * sx, dy * sy, dz * sz]) / 2)
                corners.append((w[0], w[2]))
    corners = np.array(corners)
    # convex hull of projected corners
    from math import atan2
    cx, cz = corners.mean(axis=0)
    hull = sorted(set(map(tuple, np.round(corners, 3))), key=lambda q: atan2(q[1] - cz, q[0] - cx))
    return hull, (pos[1] + 0.5 * (abs(R) @ np.array([sx, sy, sz]))[1])

def main():
    dump, out = sys.argv[1], sys.argv[2]
    title = sys.argv[3] if len(sys.argv) > 3 else ""
    layout = json.load(open(sys.argv[4])) if len(sys.argv) > 4 else None
    parts = json.load(open(dump))
    fig, ax = plt.subplots(figsize=(12, 12), dpi=110)
    ax.set_facecolor((0.57, 0.53, 0.49))
    parts = sorted(parts, key=lambda p: footprint(p)[1])
    for p in parts:
        if p["name"] == "Boundary" or p["size"][0] >= 600:
            continue
        hull, top = footprint(p)
        col = tuple(p["color"])
        alpha = 1.0 if p["collide"] else 0.55
        if p["transparency"] >= 0.6:
            alpha = 0.25
        shade = min(1, 0.55 + top / 140)
        face = tuple(min(1, c * shade) for c in col)
        if p["shape"] == "Cylinder" and abs(p["cf"][3 + 3]) > 0.9:  # axis up -> disc
            r = min(p["size"][1], p["size"][2]) / 2
            ax.add_patch(Circle((p["cf"][0], p["cf"][2]), r, facecolor=face, edgecolor=(0, 0, 0, 0.25 if p["collide"] else 0), lw=0.3, alpha=alpha))
        elif p["shape"] == "Ball":
            ax.add_patch(Circle((p["cf"][0], p["cf"][2]), p["size"][0] / 2, facecolor=face, edgecolor="none", alpha=alpha))
        else:
            ax.add_patch(Polygon(hull, closed=True, facecolor=face, edgecolor=(0, 0, 0, 0.35 if p["collide"] else 0), lw=0.3, alpha=alpha))
    for name, cx, cz, r in DISTRICTS:
        ax.add_patch(Circle((cx, cz), r, fill=False, ls="--", lw=1, color="white", alpha=0.7))
        ax.text(cx, cz + r - 8, name, color="white", ha="center", fontsize=10, weight="bold")
    if layout:
        for f in layout.get("fightCircles", []):
            ax.add_patch(Circle((f["x"], f["z"]), f["radius"], fill=False, lw=2, color=(1, 0.85, 0.2)))
        for s in layout.get("spawns", []):
            ax.plot(s["x"], s["z"], marker="*", color=(0.4, 0.9, 1), ms=12, mec="k")
        for c in layout.get("clusters", []):
            ax.plot(c["x"], c["z"], marker="+", color="k", ms=5, alpha=0.5)
        for l in layout.get("landmarks", []):
            ax.text(l["x"], l["z"], "★ " + l["label"], color=(1, 1, 0.6), fontsize=9, weight="bold", ha="center")
    ax.add_patch(Rectangle((-320, -320), 640, 640, fill=False, lw=2, color="red"))
    rows, n = report(dump)
    txt = "  ".join(f"{k} {v:.1f}%" for k, v in rows.items())
    ax.set_title(f"{title}\n{n} parts · cover at chest height: {txt}", fontsize=9)
    ax.set_xlim(-330, 330); ax.set_ylim(330, -330)  # -Z north at top
    ax.set_aspect("equal"); ax.set_xlabel("X (east)"); ax.set_ylabel("Z (south = down)")
    ax.grid(alpha=0.15)
    fig.tight_layout(); fig.savefig(out); print(out)

main()
