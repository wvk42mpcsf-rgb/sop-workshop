"""Bounce Pad. Bolted base, stacked coil, white top, glowing core."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

PINK = (0.95, 0.28, 0.58)
GOLD = (1.0, 0.78, 0.18)
WHITE = (0.95, 0.95, 0.97)
DARK = (0.16, 0.08, 0.12)


def build():
    style.reset_scene()
    style.cyl("Base", (0, 0, 0.06), 0.48, 0.1, PINK, verts=16)
    style.cyl("Rim", (0, 0, 0.12), 0.4, 0.04, DARK, verts=16)
    for i in range(5):
        style.torus(f"Coil{i}", (0, 0, 0.22 + i * 0.07), 0.16, 0.02, GOLD)
    style.ball("Core", (0, 0, 0.36), 0.06, GOLD, emit=6, segs=8, rings=5)
    style.cyl("Top", (0, 0, 0.58), 0.4, 0.08, WHITE, verts=16)
    style.cyl("Lip", (0, 0, 0.63), 0.44, 0.035, PINK, verts=16)
    for i in range(6):
        import math
        a = i / 6 * math.pi * 2
        style.cyl(
            "Bolt",
            (math.cos(a) * 0.36, math.sin(a) * 0.36, 0.1),
            0.03,
            0.04,
            GOLD,
            metal=0.6,
            verts=6,
            bevel=False,
        )
    style.box("Rune", (0, -0.28, 0.66), (0.22, 0.02, 0.22), GOLD, emit=4)
    for i, x in enumerate((-0.12, 0.0, 0.12)):
        style.box(f"Seam{i}", (x, -0.3, 0.66), (0.02, 0.02, 0.16), GOLD, emit=3)
    style.cyl("Hub", (0, 0, 0.5), 0.08, 0.16, DARK, verts=8)
    return style.publish("BouncePad", "bounce-pad")


if __name__ == "__main__":
    build()
