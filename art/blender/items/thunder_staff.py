"""Thunder Staff. One faceted crystal, jagged gold lightning prongs, energy ribbon."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

NAVY = (0.05, 0.06, 0.1)
GOLD = (0.92, 0.68, 0.12)
CYAN = (0.2, 0.85, 1.0)
DARK = (0.04, 0.04, 0.05)


def build():
    style.reset_scene()
    style.cyl("Shaft", (0, 0, 0.72), 0.05, 1.25, NAVY, metal=0.55, roughness=0.28, verts=10)
    style.cord("Wrap", 0.22, 1.05, 0.072, 3.2, DARK, depth=0.014, roughness=0.62)
    style.cyl("BandLow", (0, 0, 0.18), 0.085, 0.06, GOLD, metal=0.88, roughness=0.18, verts=10)
    style.cyl("BandMid", (0, 0, 1.22), 0.1, 0.07, GOLD, metal=0.88, roughness=0.18, verts=10)
    style.box("FeatherL", (-0.16, 0.02, 1.16), (0.04, 0.08, 0.36), GOLD, rot=(0.2, -1.15, 0), metal=0.6, taper=0.6)
    style.box("FeatherR", (0.16, 0.02, 1.16), (0.04, 0.08, 0.36), GOLD, rot=(-0.2, 1.15, 0), metal=0.6, taper=0.6)
    style.box("WingL", (-0.26, -0.02, 1.26), (0.07, 0.12, 0.62), GOLD, rot=(0, -0.85, 0), metal=0.82, taper=0.7)
    style.box("WingR", (0.26, -0.02, 1.26), (0.07, 0.12, 0.62), GOLD, rot=(0, 0.85, 0), metal=0.82, taper=0.7)
    style.cone("GuardGem", (0, -0.1, 1.26), 0.06, 0.012, 0.09, CYAN, rot=(1.5708, 0, 0), emit=8, verts=4)
    style.cone(
        "Crystal",
        (0, 0, 1.78),
        0.16,
        0.02,
        0.72,
        CYAN,
        emit=0.4,
        verts=6,
        roughness=0.05,
        transmission=0.72,
    )
    style.cone(
        "CrystalBase",
        (0, 0, 1.46),
        0.02,
        0.16,
        0.22,
        CYAN,
        emit=0.4,
        verts=6,
        roughness=0.05,
        transmission=0.72,
    )
    style.ball("Core", (0, 0, 1.62), 0.05, (0.7, 1.0, 1.0), emit=9, segs=8, rings=5, roughness=0.1)
    prongs = (
        ((0.2, 0.02, 1.85), (0.2, 0.9, 0.3)),
        ((-0.2, 0.0, 1.95), (-0.15, -0.85, -0.2)),
        ((0.04, -0.18, 1.72), (0.85, 0.1, 0.2)),
        ((-0.06, 0.16, 1.7), (-0.7, 0.2, -0.15)),
        ((0.12, -0.08, 2.05), (0.15, 0.45, 0.55)),
    )
    for i, (loc, rot) in enumerate(prongs):
        style.box(f"Prong{i}", loc, (0.035, 0.03, 0.42), GOLD, rot=rot, emit=2.5, metal=0.75, roughness=0.2, taper=0.8)
    style.cord("Ribbon", 0.95, 1.32, 0.1, 1.8, CYAN, depth=0.012, emit=7)
    style.cyl("Pommel", (0, 0, 0.08), 0.08, 0.08, GOLD, metal=0.85, roughness=0.2, verts=8)
    style.cone("PommelGem", (0, -0.08, 0.08), 0.04, 0.01, 0.07, CYAN, rot=(1.5708, 0, 0), emit=8, verts=4)
    return style.publish("ThunderStaff", "thunder-staff")


if __name__ == "__main__":
    build()
