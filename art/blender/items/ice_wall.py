"""Ice Wall. A cluster of faceted crystals with glowing frost seams. No orbit ring."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

ICE = (0.45, 0.78, 0.95)
WHITE = (0.9, 0.97, 1.0)
GLOW = (0.2, 0.75, 1.0)
SLATE = (0.04, 0.07, 0.12)


def build():
    style.reset_scene()
    style.box("Base", (0, 0, 0.05), (0.85, 0.42, 0.12), SLATE, metal=0.35)
    style.box("Slab", (0, 0.02, 0.32), (0.55, 0.28, 0.4), ICE, emit=0.12)
    heights = (0.85, 1.05, 0.62, 0.78, 0.95, 0.55, 0.7)
    for i, h in enumerate(heights):
        x = (i - 3) * 0.11
        ang = i * 0.55
        style.cone(
            f"Shard{i}",
            (x, math.sin(ang) * 0.06, 0.1 + h * 0.5),
            0.09,
            0.012,
            h,
            ICE,
            rot=(0.12 * math.cos(ang), 0.1, ang * 0.2),
            emit=0.25,
            verts=5,
            roughness=0.06,
            transmission=0.8,
        )
    for i in range(5):
        style.box(
            f"Seam{i}",
            ((i - 2) * 0.12, -0.08, 0.28 + (i % 3) * 0.12),
            (0.02, 0.02, 0.2),
            GLOW,
            emit=8,
            rot=(0, 0.15, 0.35),
        )
    style.cone("Core", (0, -0.12, 0.4), 0.05, 0.01, 0.12, GLOW, rot=(1.5708, 0, 0), emit=8, verts=4)
    style.ball("Frost", (0, 0, 0.45), 0.16, ICE, emit=0.15, segs=20, rings=12)
    style.box("Cap", (0, -0.18, 0.52), (0.18, 0.05, 0.14), WHITE)
    for i in range(4):
        style.cyl(
            f"Rivet{i}",
            ((i - 1.5) * 0.18, -0.18, 0.08),
            0.025,
            0.03,
            WHITE,
            rot=(1.5708, 0, 0),
            metal=0.4,
            verts=6,
        )
    for i, x in enumerate((-0.28, -0.08, 0.12, 0.3)):
        style.box(f"Facet{i}", (x, -0.02, 0.35 + (i % 2) * 0.15), (0.14, 0.1, 0.32), ICE, emit=0.2, roughness=0.08, transmission=0.65)
    return style.publish("IceWall", "ice-wall")


if __name__ == "__main__":
    build()
