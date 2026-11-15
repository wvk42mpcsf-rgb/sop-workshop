"""Boom Blaster. Round crimson bomb, gold band, glowing fuse."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

RED = (0.82, 0.12, 0.14)
GOLD = (1.0, 0.75, 0.18)
DARK = (0.12, 0.05, 0.06)


def build():
    style.reset_scene()
    style.ball("Body", (0, 0, 0.55), 0.48, RED, segs=14, rings=8)
    style.cyl("Band", (0, 0, 0.55), 0.5, 0.12, GOLD, rot=(1.5708, 0, 0), verts=14)
    style.cyl("Fuse", (0, 0, 1.1), 0.045, 0.28, DARK, verts=8)
    style.ball("Spark", (0, 0, 1.28), 0.09, GOLD, emit=8, segs=8, rings=6)
    style.box("Grip", (0, 0, 0.08), (0.16, 0.16, 0.16), DARK)
    style.torus("Orbit", (0, 0, 0.95), 0.42, 0.03, GOLD, rot=(1.2, 0.2, 0), emit=3)
    return style.publish("BoomBlaster", "boom-blaster")


if __name__ == "__main__":
    build()
