"""Fake Item Box. Gold crate, pink ribbon, glowing mark. Reads as loot."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

GOLD = (1.0, 0.75, 0.16)
PINK = (1.0, 0.32, 0.62)
WHITE = (1.0, 1.0, 1.0)


def build():
    style.reset_scene()
    style.box("Crate", (0, 0, 0.42), (0.85, 0.85, 0.85), GOLD)
    style.box("Ribbon", (0, 0, 0.42), (0.14, 0.9, 0.9), PINK)
    style.box("RibbonB", (0, 0, 0.42), (0.9, 0.14, 0.9), PINK)
    style.box("Bow", (0, 0, 0.9), (0.28, 0.28, 0.12), PINK)
    style.ball("Mark", (0, -0.44, 0.42), 0.1, WHITE, emit=2, segs=8, rings=5)
    style.torus("Orbit", (0, 0, 1.1), 0.32, 0.025, PINK, rot=(1.1, 0.3, 0), emit=3)
    return style.publish("FakeBox", "fake-box")


if __name__ == "__main__":
    build()
