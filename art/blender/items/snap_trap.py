"""Snap Trap. Red base, steel jaws, neon tooth."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

RED = (0.75, 0.14, 0.14)
STEEL = (0.68, 0.7, 0.74)
DARK = (0.16, 0.17, 0.2)


def build():
    style.reset_scene()
    style.box("Base", (0, 0, 0.08), (1.05, 0.7, 0.12), RED)
    style.box("JawL", (-0.28, 0, 0.28), (0.42, 0.55, 0.22), STEEL)
    style.box("JawR", (0.28, 0, 0.28), (0.42, 0.55, 0.22), STEEL)
    style.box("Tooth", (0, -0.22, 0.24), (0.08, 0.08, 0.18), RED, emit=2)
    style.cyl("Hinge", (0, 0, 0.22), 0.08, 0.9, DARK, rot=(0, 1.5708, 0), verts=8)
    style.torus("Orbit", (0, 0, 0.55), 0.42, 0.025, RED, rot=(1.1, 0.2, 0), emit=3)
    return style.publish("SnapTrap", "snap-trap")


if __name__ == "__main__":
    build()
