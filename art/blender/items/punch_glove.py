"""Punch Glove Gun. Black barrel, gold spring, red boxing glove."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

BLACK = (0.08, 0.08, 0.1)
RED = (0.86, 0.14, 0.16)
GOLD = (1.0, 0.8, 0.22)
WHITE = (0.95, 0.95, 0.96)


def build():
    style.reset_scene()
    style.box("Body", (0, 0.05, 0.32), (0.26, 0.26, 0.85), BLACK)
    style.box("Band", (0.15, 0.05, 0.5), (0.06, 0.22, 0.22), GOLD)
    style.cyl("Spring", (0, -0.32, 0.55), 0.08, 0.42, GOLD, rot=(1.5708, 0, 0), verts=10)
    style.cyl("Cuff", (0, -0.48, 0.55), 0.13, 0.1, WHITE, rot=(1.5708, 0, 0), verts=10)
    style.ball("Glove", (0, -0.72, 0.55), 0.24, RED, segs=12, rings=8)
    style.torus("Orbit", (0, 0, 0.85), 0.22, 0.025, GOLD, rot=(0.6, 0.4, 0), emit=4)
    return style.publish("PunchGlove", "punch-glove")


if __name__ == "__main__":
    build()
