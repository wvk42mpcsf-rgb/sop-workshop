"""Banana Peel. Yellow peel wedges and a brown stem."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

YELLOW = (1.0, 0.82, 0.16)
DEEP = (0.95, 0.7, 0.08)
BROWN = (0.42, 0.24, 0.1)


def build():
    style.reset_scene()
    style.box("Peel", (0, 0.05, 0.1), (0.28, 0.7, 0.12), YELLOW)
    style.box("PeelB", (0.16, -0.12, 0.08), (0.22, 0.5, 0.1), DEEP)
    style.box("PeelC", (-0.16, -0.08, 0.08), (0.2, 0.46, 0.1), DEEP)
    style.cyl("Stem", (0, -0.42, 0.16), 0.045, 0.22, BROWN, rot=(1.2, 0, 0), verts=8)
    style.torus("Orbit", (0, 0, 0.4), 0.28, 0.02, YELLOW, rot=(1.2, 0.2, 0), emit=2)
    return style.publish("BananaPeel", "banana-peel")


if __name__ == "__main__":
    build()
