"""Giant Potion. Green bottle, cork, glowing liquid."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

GREEN = (0.2, 0.75, 0.25)
GLOW = (0.65, 1.0, 0.35)
CORK = (0.45, 0.28, 0.14)


def build():
    style.reset_scene()
    style.cyl("Bottle", (0, 0, 0.42), 0.22, 0.62, GREEN, verts=12)
    style.cyl("Neck", (0, 0, 0.82), 0.08, 0.22, GREEN, verts=8)
    style.cyl("Cork", (0, 0, 0.98), 0.07, 0.12, CORK, verts=8)
    style.cyl("Liquid", (0, 0, 0.32), 0.16, 0.32, GLOW, emit=5, verts=10)
    style.torus("Orbit", (0, 0, 1.2), 0.2, 0.022, GLOW, rot=(1.0, 0.4, 0), emit=4)
    return style.publish("GiantPotion", "giant-potion")


if __name__ == "__main__":
    build()
