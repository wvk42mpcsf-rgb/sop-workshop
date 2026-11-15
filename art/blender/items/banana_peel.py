"""Banana Peel. Short stem and four wide petals lying open on the ground."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

YELLOW = (1.0, 0.82, 0.12)
PALE = (0.98, 0.93, 0.55)
BROWN = (0.4, 0.22, 0.08)


def build():
    style.reset_scene()
    style.ball("Crown", (0, 0, 0.07), 0.09, BROWN, segs=8, rings=5, roughness=0.6)
    style.cyl("Stem", (0, 0.04, 0.16), 0.035, 0.16, BROWN, rot=(0.7, 0, 0.3), roughness=0.6, verts=8)
    style.cyl("Band", (0, 0, 0.1), 0.06, 0.04, BROWN, verts=8)
    for i in range(4):
        ang = i * math.pi / 2 + 0.35
        out = 0.26
        style.box(
            f"Petal{i}",
            (math.sin(ang) * out, math.cos(ang) * out, 0.045),
            (0.26, 0.045, 0.55),
            YELLOW,
            rot=(1.2, 0, ang),
            taper=0.62,
            roughness=0.42,
        )
        style.box(
            f"Inner{i}",
            (math.sin(ang) * (out - 0.02), math.cos(ang) * (out - 0.02), 0.06),
            (0.12, 0.02, 0.36),
            PALE,
            rot=(1.2, 0, ang),
            taper=0.45,
        )
        style.box(
            f"Tip{i}",
            (math.sin(ang) * 0.48, math.cos(ang) * 0.48, 0.03),
            (0.1, 0.035, 0.12),
            BROWN,
            rot=(1.35, 0, ang),
            roughness=0.6,
        )
        style.box(
            f"Spot{i}",
            (math.sin(ang) * 0.18, math.cos(ang) * 0.18, 0.07),
            (0.07, 0.02, 0.09),
            BROWN,
            rot=(1.2, 0, ang + 0.4),
            roughness=0.7,
        )
    style.cone("Gem", (0, -0.06, 0.08), 0.03, 0.008, 0.05, (1, 0.95, 0.45), rot=(1.5708, 0, 0), emit=3, verts=4)
    return style.publish("BananaPeel", "banana-peel")


if __name__ == "__main__":
    build()
