"""Boom Blaster. Dark iron bomb, crimson plates, brass band, glowing fuse."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

IRON = (0.05, 0.055, 0.07)
RED = (0.8, 0.04, 0.06)
BRASS = (0.95, 0.62, 0.08)
DARK = (0.04, 0.03, 0.04)


def build():
    style.reset_scene()
    style.ball("Body", (0, 0, 0.62), 0.46, IRON, segs=12, rings=8, roughness=0.35, metal=0.75)
    style.cyl("Band", (0, 0, 0.62), 0.49, 0.1, BRASS, rot=(1.5708, 0, 0), metal=0.8, roughness=0.28, verts=16)
    for i, (x, y, z) in enumerate(
        ((0, -0.38, 0.72), (0.32, -0.2, 0.78), (-0.3, -0.18, 0.5), (0, -0.28, 0.42))
    ):
        style.box(f"Plate{i}", (x, y, z), (0.22, 0.06, 0.16), RED, roughness=0.4)
    style.cyl("Cap", (0, 0, 1.08), 0.16, 0.1, IRON, metal=0.85, roughness=0.25, verts=10)
    style.cyl("Fuse", (0, 0, 1.22), 0.04, 0.22, DARK, verts=8, roughness=0.6)
    style.ball("Spark", (0, 0, 1.36), 0.07, BRASS, emit=9, segs=8, rings=5, roughness=0.2)
    style.box("Lug", (0, 0, 0.12), (0.16, 0.16, 0.18), DARK, roughness=0.55)
    style.box("Stripe", (0.0, -0.46, 0.62), (0.5, 0.04, 0.06), BRASS, metal=0.5)
    for ang, x, y in ((0, 0.42, 0), (1, 0, 0.42), (2, -0.42, 0), (3, 0, -0.42)):
        style.cyl(f"Bolt{ang}", (x, y, 0.62), 0.035, 0.04, BRASS, metal=0.6, verts=6, bevel=False)
    style.cone("Nose", (0, -0.42, 0.62), 0.08, 0.02, 0.12, RED, rot=(1.5708, 0, 0), verts=6)
    for i, z in enumerate((0.48, 0.62, 0.76, 0.9)):
        style.box(f"Seam{i}", (0.05 * (i - 1), -0.42, z), (0.03, 0.03, 0.16), BRASS, emit=7, rot=(0, 0, 0.4 + i * 0.2))
    style.cone("SpikeL", (-0.28, -0.28, 0.85), 0.05, 0.01, 0.16, RED, rot=(0.4, 0, 0.8), verts=4)
    style.cone("SpikeR", (0.28, -0.28, 0.85), 0.05, 0.01, 0.16, RED, rot=(0.4, 0, -0.8), verts=4)
    style.cyl("Collar", (0, 0, 1.0), 0.2, 0.06, BRASS, metal=0.75, verts=12)
    return style.publish("BoomBlaster", "boom-blaster")


if __name__ == "__main__":
    build()
