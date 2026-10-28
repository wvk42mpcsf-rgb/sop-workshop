"""Dev tool: fill collidables that overlap existing (non-Fill) collidables in a dump. Samples each fill part's
interior and tests it against every existing collidable (the ground and boundary walls excluded)."""
import json, sys
import numpy as np

def local(p, pts):
    c = p["cf"]; R = np.array(c[3:12]).reshape(3, 3)
    return (pts - np.array(c[:3])) @ R

def inside(p, pts, shrink=0.0):
    l = local(p, pts); sx, sy, sz = np.array(p["size"]) / 2 - shrink
    sh = p["shape"]
    if sh == "Ball":
        return (l ** 2).sum(1) <= sx * sx
    if sh == "Cylinder":
        r = min(sy, sz)
        return (abs(l[:, 0]) <= sx) & (l[:, 1] ** 2 + l[:, 2] ** 2 <= r * r)
    box = (abs(l[:, 0]) <= sx) & (abs(l[:, 1]) <= sy) & (abs(l[:, 2]) <= sz)
    if sh == "WedgePart":
        box &= (l[:, 1] + sy) / (2 * sy) <= (l[:, 2] + sz) / (2 * sz)
    return box

def samples(p, n=6):
    s = np.array(p["size"]) / 2 * 0.92
    g = np.linspace(-1, 1, n)
    X, Y, Z = np.meshgrid(g, g, g)
    l = np.stack([X.ravel() * s[0], Y.ravel() * s[1], Z.ravel() * s[2]], 1)
    c = p["cf"]; R = np.array(c[3:12]).reshape(3, 3)
    w = l @ R.T + np.array(c[:3])
    return w[inside(p, w, 0.05)]

def floorlike(p):
    # ground, plaza tiers, courtyard slab, lawn: wide and at most 3 thick; fill may rest on or sink into these
    sx, sy, sz = p["size"]
    if p["shape"] == "Cylinder":
        return sx <= 3 and min(sy, sz) >= 40
    return sy <= 3 and min(sx, sz) >= 40

parts = json.load(open(sys.argv[1]))
fill = [p for p in parts if ".Fill." in p["path"] and p["collide"]]
old = [p for p in parts if ".Fill." not in p["path"] and p["collide"] and p["name"] != "Boundary"
       and not floorlike(p)]
bad = 0
for f in fill:
    pts = samples(f)
    pts = pts[pts[:, 1] > 0.05]
    if len(pts) == 0:
        continue
    fc = np.array(f["cf"][:3])
    for o in old:
        oc = np.array(o["cf"][:3])
        if np.linalg.norm((fc - oc)[[0, 2]]) > (max(f["size"]) + max(o["size"])):
            continue
        if inside(o, pts, 0.05).any():
            bad += 1
            print("OVERLAP", f["path"], [round(v, 1) for v in f["cf"][:3]], "with", o["path"], [round(v, 1) for v in o["cf"][:3]], o["size"])
            break
print(bad, "overlapping fill parts of", len(fill))
