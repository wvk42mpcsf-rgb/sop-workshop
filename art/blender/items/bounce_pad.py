"""Bounce Pad. Pink base, yellow coil, white top."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

PINK = (1.0, 0.32, 0.62)
GOLD = (1.0, 0.85, 0.2)
WHITE = (0.97, 0.96, 0.98)


def build():
    style.reset_scene()
    style.cyl("Base", (0, 0, 0.08), 0.55, 0.12, PINK, verts=14)
    style.cyl("Spring", (0, 0, 0.32), 0.16, 0.36, GOLD, verts=10)
    style.cyl("Top", (0, 0, 0.55), 0.42, 0.08, WHITE, verts=14)
    style.torus("Orbit", (0, 0, 0.72), 0.36, 0.028, GOLD, rot=(1.15, 0.3, 0), emit=4)
    return style.publish("BouncePad", "bounce-pad")


if __name__ == "__main__":
    build()
