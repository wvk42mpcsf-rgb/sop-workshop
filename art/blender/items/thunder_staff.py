"""Thunder Staff. Dark shaft, gold bands, cyan crystal."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

SLATE = (0.2, 0.24, 0.32)
GOLD = (0.83, 0.66, 0.25)
CYAN = (0.34, 0.84, 1.0)


def build():
    style.reset_scene()
    style.cyl("Shaft", (0, 0, 0.9), 0.07, 1.7, SLATE, verts=8)
    style.cyl("Band", (0, 0, 1.35), 0.12, 0.08, GOLD, verts=8)
    style.cyl("BandB", (0, 0, 0.35), 0.11, 0.08, GOLD, verts=8)
    style.ball("Crystal", (0, 0, 1.9), 0.18, CYAN, emit=7, segs=8, rings=6)
    style.box("Prong", (0.12, 0, 1.85), (0.05, 0.05, 0.32), GOLD)
    style.box("ProngB", (-0.12, 0, 1.85), (0.05, 0.05, 0.32), GOLD)
    style.torus("Orbit", (0, 0, 2.2), 0.22, 0.025, CYAN, rot=(1.1, 0.3, 0), emit=5)
    return style.publish("ThunderStaff", "thunder-staff")


if __name__ == "__main__":
    build()
