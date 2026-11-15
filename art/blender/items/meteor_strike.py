"""Meteor Strike. Dark rock, lava cracks, gold orbit."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

ROCK = (0.16, 0.12, 0.13)
LAVA = (1.0, 0.45, 0.1)
GOLD = (1.0, 0.75, 0.22)


def build():
    style.reset_scene()
    style.ball("Rock", (0, 0, 0.48), 0.4, ROCK, segs=12, rings=8)
    style.box("Crack", (0, -0.32, 0.5), (0.08, 0.06, 0.45), LAVA, emit=2)
    style.box("CrackB", (0.16, -0.28, 0.42), (0.32, 0.06, 0.08), LAVA, emit=2)
    style.box("CrackC", (-0.1, -0.26, 0.58), (0.08, 0.06, 0.28), LAVA, emit=2)
    style.torus("Orbit", (0, 0, 1.0), 0.38, 0.03, GOLD, rot=(1.15, 0.35, 0), emit=3)
    return style.publish("MeteorStrike", "meteor-strike")


if __name__ == "__main__":
    build()
