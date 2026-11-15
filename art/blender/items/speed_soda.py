"""Speed Soda. Red can, white band, cyan bolt."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

RED = (0.86, 0.12, 0.18)
WHITE = (0.95, 0.95, 0.96)
CYAN = (0.3, 0.85, 1.0)


def build():
    style.reset_scene()
    style.cyl("Can", (0, 0, 0.45), 0.16, 0.78, RED, verts=12)
    style.cyl("Top", (0, 0, 0.86), 0.15, 0.06, WHITE, verts=12)
    style.cyl("Band", (0, 0, 0.55), 0.17, 0.12, WHITE, verts=12)
    style.box("Bolt", (0, -0.16, 0.48), (0.08, 0.04, 0.32), CYAN, emit=2)
    style.torus("Orbit", (0, 0, 1.05), 0.2, 0.02, CYAN, rot=(1.0, 0.3, 0), emit=4)
    return style.publish("SpeedSoda", "speed-soda")


if __name__ == "__main__":
    build()
