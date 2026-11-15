"""Bubble Shield. Gold ring handle and a faceted cyan bubble."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

CYAN = (0.45, 0.85, 1.0)
GOLD = (0.83, 0.66, 0.25)
DARK = (0.08, 0.2, 0.28)


def build():
    style.reset_scene()
    style.torus("Handle", (0, 0, 0.28), 0.22, 0.045, GOLD, rot=(1.5708, 0, 0))
    style.ball("Bubble", (0, 0.05, 0.55), 0.32, CYAN, emit=2, segs=10, rings=6)
    style.box("Grip", (0, -0.05, 0.08), (0.1, 0.1, 0.2), DARK)
    style.torus("Orbit", (0, 0, 1.0), 0.28, 0.022, CYAN, rot=(0.9, 0.4, 0), emit=4)
    return style.publish("BubbleShield", "bubble-shield")


if __name__ == "__main__":
    build()
