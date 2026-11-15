"""Blink Crystal. Purple gem, gold cap, glowing core."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

PURPLE = (0.58, 0.28, 1.0)
GOLD = (1.0, 0.88, 0.45)
DARK = (0.12, 0.06, 0.18)


def build():
    style.reset_scene()
    style.cone("Gem", (0, 0, 0.7), 0.22, 0.02, 0.7, PURPLE, verts=6)
    style.cone("GemB", (0, 0, 0.35), 0.02, 0.22, 0.4, PURPLE, verts=6)
    style.ball("Core", (0, 0, 0.55), 0.1, GOLD, emit=8, segs=8, rings=5)
    style.cyl("Cap", (0, 0, 0.12), 0.16, 0.1, GOLD, verts=8)
    style.box("Grip", (0, 0, 0.02), (0.1, 0.1, 0.08), DARK)
    style.torus("Orbit", (0, 0, 1.15), 0.24, 0.025, GOLD, rot=(1.0, 0.4, 0), emit=4)
    return style.publish("BlinkCrystal", "blink-crystal")


if __name__ == "__main__":
    build()
