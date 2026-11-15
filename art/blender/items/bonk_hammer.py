"""Bonk Hammer. Chunky wood mallet, iron caps, cyan crack."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

WOOD = (0.62, 0.38, 0.18)
DARK = (0.28, 0.16, 0.1)
IRON = (0.28, 0.3, 0.34)
CYAN = (0.28, 0.86, 1.0)


def build():
    style.reset_scene()
    style.cyl("Grip", (0, 0, 0.55), 0.11, 1.1, DARK, verts=10)
    style.cyl("Wrap", (0, 0, 0.35), 0.14, 0.22, (0.15, 0.12, 0.1), verts=10)
    style.box("Head", (0, 0, 1.35), (1.25, 0.85, 0.72), WOOD)
    style.box("CapL", (-0.58, 0, 1.35), (0.14, 0.72, 0.62), IRON)
    style.box("CapR", (0.58, 0, 1.35), (0.14, 0.72, 0.62), IRON)
    style.box("Crack", (0, -0.4, 1.38), (0.18, 0.06, 0.48), CYAN, emit=2)
    style.torus("Orbit", (0, 0, 1.85), 0.28, 0.03, CYAN, rot=(1.2, 0.4, 0), emit=4)
    return style.publish("BonkHammer", "bonk-hammer")


if __name__ == "__main__":
    build()
