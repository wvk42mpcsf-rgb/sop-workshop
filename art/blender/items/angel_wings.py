"""Angel Wings. White wing wedges, gold halo."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

WHITE = (0.96, 0.96, 0.98)
GOLD = (1.0, 0.82, 0.35)
DARK = (0.22, 0.18, 0.12)


def build():
    style.reset_scene()
    style.box("WingL", (-0.38, 0, 0.5), (0.55, 0.08, 0.7), WHITE)
    style.box("WingR", (0.38, 0, 0.5), (0.55, 0.08, 0.7), WHITE)
    style.box("TipL", (-0.55, 0, 0.9), (0.28, 0.06, 0.28), WHITE)
    style.box("TipR", (0.55, 0, 0.9), (0.28, 0.06, 0.28), WHITE)
    style.box("Grip", (0, 0, 0.16), (0.1, 0.1, 0.28), DARK)
    style.torus("Halo", (0, 0, 1.15), 0.16, 0.028, GOLD, emit=5)
    style.torus("Orbit", (0, 0, 1.4), 0.26, 0.02, GOLD, rot=(1.1, 0.2, 0), emit=3)
    return style.publish("AngelWings", "angel-wings")


if __name__ == "__main__":
    build()
