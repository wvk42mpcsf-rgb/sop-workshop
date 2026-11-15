"""Tornado Fan. Green hub, white blades, glowing core."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

GREEN = (0.14, 0.7, 0.35)
WHITE = (0.95, 0.97, 0.96)
DARK = (0.08, 0.14, 0.1)
GLOW = (0.8, 1.0, 0.85)


def build():
    style.reset_scene()
    style.cyl("Hub", (0, 0, 0.4), 0.16, 0.16, GREEN, verts=12)
    style.box("Blade", (0, 0, 0.4), (1.05, 0.12, 0.08), WHITE)
    style.box("BladeB", (0, 0, 0.4), (0.12, 1.05, 0.08), WHITE)
    style.box("Handle", (0, -0.1, 0.12), (0.1, 0.12, 0.32), DARK)
    style.ball("Core", (0, 0, 0.4), 0.08, GLOW, emit=8, segs=8, rings=5)
    style.torus("Orbit", (0, 0, 0.75), 0.32, 0.022, GLOW, rot=(1.0, 0.3, 0), emit=3)
    return style.publish("TornadoFan", "tornado-fan")


if __name__ == "__main__":
    build()
