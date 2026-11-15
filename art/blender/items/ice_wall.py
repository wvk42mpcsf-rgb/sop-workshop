"""Ice Wall seed. Cyan brick with a frost rune. The held form of the wall."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

ICE = (0.7, 0.9, 0.97)
WHITE = (0.95, 0.98, 1.0)
GLOW = (0.45, 0.82, 1.0)


def build():
    style.reset_scene()
    style.box("Brick", (0, 0, 0.4), (0.42, 0.28, 0.62), ICE)
    style.box("BrickB", (0.22, 0, 0.55), (0.28, 0.22, 0.4), WHITE)
    style.box("Rune", (0, -0.15, 0.4), (0.2, 0.04, 0.34), GLOW, emit=2)
    style.box("Cap", (0, 0, 0.76), (0.3, 0.2, 0.1), WHITE)
    style.torus("Orbit", (0, 0, 0.98), 0.22, 0.02, GLOW, rot=(1.0, 0.3, 0), emit=3)
    return style.publish("IceWall", "ice-wall")


if __name__ == "__main__":
    build()
