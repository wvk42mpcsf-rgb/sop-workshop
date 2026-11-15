"""Grapple Hook. Gold spool, teal hook, glowing latch."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

TEAL = (0.1, 0.66, 0.6)
GOLD = (0.83, 0.66, 0.25)
DARK = (0.08, 0.16, 0.18)


def build():
    style.reset_scene()
    style.cyl("Spool", (0, 0, 0.28), 0.22, 0.28, GOLD, verts=12)
    style.cyl("Core", (0, 0, 0.28), 0.1, 0.32, DARK, verts=8)
    style.box("Shank", (0, 0.05, 0.85), (0.1, 0.1, 0.7), TEAL)
    style.box("Bill", (0.22, 0.05, 1.18), (0.38, 0.1, 0.1), TEAL)
    style.ball("Latch", (0.4, 0.05, 1.18), 0.08, GOLD, emit=6, segs=8, rings=5)
    style.torus("Orbit", (0, 0, 0.7), 0.28, 0.025, GOLD, rot=(1.1, 0.2, 0), emit=3)
    return style.publish("GrappleHook", "grapple-hook")


if __name__ == "__main__":
    build()
