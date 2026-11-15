"""Snap Trap. Red base, toothed steel jaws, hinge bolts."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

RED = (0.8, 0.04, 0.05)
STEEL = (0.55, 0.58, 0.64)
DARK = (0.05, 0.05, 0.07)


def build():
    style.reset_scene()
    style.box("Base", (0, 0, 0.06), (1.05, 0.62, 0.1), RED, roughness=0.45)
    style.box("Plate", (0, 0, 0.12), (0.7, 0.4, 0.05), DARK, metal=0.4)
    style.box("JawL", (-0.28, 0, 0.28), (0.38, 0.5, 0.16), STEEL, metal=0.75, roughness=0.28)
    style.box("JawR", (0.28, 0, 0.28), (0.38, 0.5, 0.16), STEEL, metal=0.75, roughness=0.28)
    for i, y in enumerate((-0.14, 0.0, 0.14)):
        style.cone(f"ToothL{i}", (-0.12, y, 0.22), 0.045, 0.01, 0.12, RED, rot=(0, 1.5708, 0), verts=4)
        style.cone(f"ToothR{i}", (0.12, y, 0.22), 0.045, 0.01, 0.12, RED, rot=(0, -1.5708, 0), verts=4)
    style.cyl("Hinge", (0, 0, 0.2), 0.06, 0.78, DARK, rot=(0, 1.5708, 0), metal=0.6, verts=8)
    style.torus("Spring", (0, 0.22, 0.2), 0.1, 0.02, RED, rot=(0, 1.5708, 0))
    style.ball("Gem", (0, -0.28, 0.14), 0.05, RED, emit=8, segs=8, rings=5)
    for x in (-0.4, 0.4):
        style.cyl("Bolt", (x, -0.22, 0.1), 0.03, 0.04, STEEL, metal=0.6, verts=6, bevel=False)
    for i, x in enumerate((-0.42, 0.42)):
        style.cone(f"Spike{i}", (x, 0, 0.18), 0.04, 0.008, 0.12, RED, emit=2, verts=4, rot=(0, 0, 1.2 if x < 0 else -1.2))
    style.box("Seam", (0, -0.32, 0.14), (0.2, 0.02, 0.04), RED, emit=3)
    style.box("PlateB", (0, 0.18, 0.14), (0.22, 0.06, 0.04), STEEL, metal=0.5)
    for i, x in enumerate((-0.38, -0.18, 0.18, 0.38)):
        style.box(f"Rail{i}", (x, 0, 0.08), (0.1, 0.48, 0.06), DARK, metal=0.45)
    style.box("Cheek", (0, 0.05, 0.16), (0.7, 0.28, 0.22), DARK, metal=0.4)
    style.box("JawLipL", (-0.28, -0.22, 0.38), (0.3, 0.06, 0.08), STEEL, metal=0.7)
    style.box("JawLipR", (0.28, -0.22, 0.38), (0.3, 0.06, 0.08), STEEL, metal=0.7)
    return style.publish("SnapTrap", "snap-trap")


if __name__ == "__main__":
    build()
