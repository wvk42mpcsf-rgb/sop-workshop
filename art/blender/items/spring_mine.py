"""Spring Mine. Purple casing, yellow coil, glowing cap, bolted feet."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

PURPLE = (0.5, 0.05, 0.85)
GOLD = (1.0, 0.72, 0.08)
DARK = (0.05, 0.03, 0.08)
STEEL = (0.25, 0.26, 0.3)


def build():
    style.reset_scene()
    style.box("Plate", (0, 0, 0.04), (0.7, 0.7, 0.06), DARK, metal=0.45)
    style.cyl("Body", (0, 0, 0.2), 0.32, 0.22, PURPLE, verts=12)
    style.box("Panel", (0, -0.3, 0.2), (0.28, 0.04, 0.12), GOLD, metal=0.4)
    for i in range(4):
        style.torus(f"Coil{i}", (0, 0, 0.38 + i * 0.07), 0.12, 0.02, GOLD)
    style.cyl("Neck", (0, 0, 0.66), 0.1, 0.08, STEEL, metal=0.7, verts=8)
    style.ball("Cap", (0, 0, 0.76), 0.09, GOLD, emit=9, segs=8, rings=5)
    for x, y in ((0.28, 0.28), (-0.28, 0.28), (0.28, -0.28), (-0.28, -0.28)):
        style.cyl("Foot", (x, y, 0.05), 0.04, 0.08, STEEL, metal=0.65, verts=6, bevel=False)
    style.cone("Spike", (0.28, -0.28, 0.0), 0.04, 0.01, 0.08, GOLD, emit=2, verts=4)
    for i, ang in enumerate((0.4, 1.2, 2.0, 2.8)):
        import math
        style.cone(
            f"Crystal{i}",
            (math.cos(ang) * 0.28, math.sin(ang) * 0.28, 0.16),
            0.035,
            0.008,
            0.12,
            GOLD,
            emit=2.4,
            verts=4,
        )
    style.box("Stripe", (0, -0.34, 0.2), (0.2, 0.02, 0.04), GOLD, emit=3)
    for i, x in enumerate((-0.22, 0.0, 0.22)):
        style.box(f"Panel{i}", (x, -0.28, 0.18), (0.12, 0.05, 0.14), PURPLE)
    style.box("Lip", (0, 0, 0.28), (0.5, 0.5, 0.04), DARK, metal=0.4)
    return style.publish("SpringMine", "spring-mine")


if __name__ == "__main__":
    build()
