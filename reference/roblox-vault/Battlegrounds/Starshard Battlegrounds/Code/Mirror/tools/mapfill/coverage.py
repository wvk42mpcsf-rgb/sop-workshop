"""Dev tool: cover coverage of a Neon Nexus dump (tools/mapfill/dump.luau).
Cover = floor where a collidable part occupies chest height (y = 3.25, above the 3-stud plaza tiers)."""
import json, sys, math
import numpy as np

H = 3.25
STEP = 1.0
DISTRICTS = [("Plaza", 0, 0, 70), ("Skyline", -190, -40, 120), ("Atomic", 190, -40, 120),
             ("Academy", 0, -210, 110), ("Grove", 0, 200, 105)]

def load(path):
    return json.load(open(path))

def cover_mask(parts, h=H, step=STEP):
    xs = np.arange(-320 + step / 2, 320, step)
    X, Z = np.meshgrid(xs, xs)
    mask = np.zeros_like(X, dtype=bool)
    for p in parts:
        if not p["collide"]:
            continue
        sx, sy, sz = p["size"]
        c = p["cf"]
        px, py, pz = c[0], c[1], c[2]
        R = np.array(c[3:12]).reshape(3, 3)  # columns are the local axes
        ext = 0.5 * (abs(R) @ np.array([sx, sy, sz]))
        if not (py - ext[1] <= h <= py + ext[1]):
            continue
        x0, x1, z0, z1 = px - ext[0], px + ext[0], pz - ext[2], pz + ext[2]
        i0 = max(0, int((x0 + 320) / step)); i1 = min(len(xs), int((x1 + 320) / step) + 1)
        j0 = max(0, int((z0 + 320) / step)); j1 = min(len(xs), int((z1 + 320) / step) + 1)
        if i0 >= i1 or j0 >= j1:
            continue
        gx = X[j0:j1, i0:i1] - px; gy = h - py; gz = Z[j0:j1, i0:i1] - pz
        lx = R[0, 0] * gx + R[1, 0] * gy + R[2, 0] * gz
        ly = R[0, 1] * gx + R[1, 1] * gy + R[2, 1] * gz
        lz = R[0, 2] * gx + R[1, 2] * gy + R[2, 2] * gz
        shape = p["shape"]
        if shape == "Ball":
            r = sx / 2
            inside = lx * lx + ly * ly + lz * lz <= r * r
        elif shape == "Cylinder":
            r = min(sy, sz) / 2
            inside = (abs(lx) <= sx / 2) & (ly * ly + lz * lz <= r * r)
        elif shape == "WedgePart":
            # Roblox wedge: the slope rises toward local +Z (full height at +Z, zero at -Z)
            inside = (abs(lx) <= sx / 2) & (abs(ly) <= sy / 2) & (abs(lz) <= sz / 2) & ((ly + sy / 2) / sy <= (lz + sz / 2) / sz)
        else:
            inside = (abs(lx) <= sx / 2) & (abs(ly) <= sy / 2) & (abs(lz) <= sz / 2)
        mask[j0:j1, i0:i1] |= inside
    return X, Z, mask

def report(path):
    parts = load(path)
    X, Z, m = cover_mask(parts)
    rows = {}
    for name, cx, cz, r in DISTRICTS:
        inside = (X - cx) ** 2 + (Z - cz) ** 2 <= r * r
        rows[name] = 100 * m[inside].mean()
    allin = np.zeros_like(m)
    for name, cx, cz, r in DISTRICTS:
        allin |= (X - cx) ** 2 + (Z - cz) ** 2 <= r * r
    rows["Streets"] = 100 * m[~allin].mean()
    rows["Whole map"] = 100 * m.mean()
    return rows, len(parts)

if __name__ == "__main__":
    for path in sys.argv[1:]:
        rows, n = report(path)
        print(path, n, "parts")
        for k, v in rows.items():
            print(f"  {k:10s} {v:5.1f}%")
