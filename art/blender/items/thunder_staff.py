"""Thunder Staff. Crystal head, lightning prongs, energy ribbon, winged guard, wrapped grip."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

SLATE = (0.12, 0.14, 0.18)
GOLD = (0.84, 0.62, 0.2)
CYAN = (0.3, 0.88, 1.0)
DARK = (0.07, 0.08, 0.1)


def build():
    style.reset_scene()
    style.cyl("Shaft", (0, 0, 0.78), 0.055, 1.35, SLATE, metal=0.4, roughness=0.32, verts=10)
    style.cord("Wrap", 0.26, 1.12, 0.078, 3.2, DARK, depth=0.014, roughness=0.6)
    style.cyl("BandLow", (0, 0, 0.2), 0.09, 0.06, GOLD, metal=0.82, roughness=0.22, verts=10)
    style.cyl("BandMid", (0, 0, 1.28), 0.1, 0.07, GOLD, metal=0.82, roughness=0.22, verts=10)
    style.box("WingL", (-0.26, -0.02, 1.32), (0.07, 0.14, 0.7), GOLD, rot=(0, -0.85, 0), metal=0.78, taper=0.72)
    style.box("WingR", (0.26, -0.02, 1.32), (0.07, 0.14, 0.7), GOLD, rot=(0, 0.85, 0), metal=0.78, taper=0.72)
    style.box("FeatherL", (-0.18, 0.03, 1.2), (0.045, 0.09, 0.42), GOLD, rot=(0.25, -1.2, 0), metal=0.6, taper=0.65)
    style.box("FeatherR", (0.18, 0.03, 1.2), (0.045, 0.09, 0.42), GOLD, rot=(-0.25, 1.2, 0), metal=0.6, taper=0.65)
    style.cone("GuardGem", (0, -0.1, 1.32), 0.07, 0.014, 0.1, CYAN, rot=(1.5708, 0, 0), emit=5, verts=4)
    for i in range(5):
        ang = i * math.pi * 2 / 5
        style.cone(
            f"Shard{i}",
            (math.cos(ang) * 0.045, math.sin(ang) * 0.045, 1.72),
            0.1,
            0.012,
            0.78,
            CYAN,
            rot=(0.28 * math.cos(ang), 0.28 * math.sin(ang), ang),
            emit=0.28,
            verts=5,
        )
    style.ball("Core", (0, 0, 1.68), 0.055, (0.85, 1, 1), emit=4.5, segs=8, rings=5)
    prongs = (
        ((0.2, 0.0, 1.9), (0, 0.85, 0)),
        ((-0.2, 0.0, 2.0), (0, -0.85, 0)),
        ((0.0, -0.18, 1.78), (0.8, 0, 0)),
    )
    for i, (loc, rot) in enumerate(prongs):
        style.box(f"Prong{i}", loc, (0.035, 0.035, 0.46), CYAN, rot=rot, emit=1.1, taper=0.8)
    style.cord("Ribbon", 0.9, 1.3, 0.11, 2.0, CYAN, depth=0.012, emit=4)
    style.cyl("Pommel", (0, 0, 0.08), 0.08, 0.08, GOLD, metal=0.8, roughness=0.24, verts=8)
    style.cone("PommelGem", (0, 0, 0.0), 0.05, 0.01, 0.08, CYAN, emit=5, verts=4)
    return style.publish("ThunderStaff", "thunder-staff")


if __name__ == "__main__":
    build()
