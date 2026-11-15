"""Spring Mine. Purple body, yellow coil, glowing cap."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

PURPLE = (0.55, 0.22, 0.82)
GOLD = (1.0, 0.85, 0.16)
DARK = (0.14, 0.08, 0.2)


def build():
    style.reset_scene()
    style.cyl("Body", (0, 0, 0.14), 0.42, 0.22, PURPLE, verts=12)
    style.cyl("Coil", (0, 0, 0.4), 0.14, 0.32, GOLD, verts=10)
    style.ball("Cap", (0, 0, 0.62), 0.12, GOLD, emit=7, segs=8, rings=6)
    style.box("Plate", (0, 0, 0.04), (0.7, 0.7, 0.06), DARK)
    style.torus("Orbit", (0, 0, 0.85), 0.32, 0.025, GOLD, rot=(1.15, 0.25, 0), emit=4)
    return style.publish("SpringMine", "spring-mine")


if __name__ == "__main__":
    build()
