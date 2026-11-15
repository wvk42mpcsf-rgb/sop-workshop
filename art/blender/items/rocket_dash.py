"""Rocket Dash. White body, orange nose and fins, glowing nozzle."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

WHITE = (0.92, 0.94, 0.96)
ORANGE = (1.0, 0.4, 0.1)
DARK = (0.12, 0.12, 0.14)


def build():
    style.reset_scene()
    style.cyl("Body", (0, 0, 0.55), 0.16, 1.15, WHITE, rot=(1.5708, 0, 0), verts=12)
    style.cone("Nose", (0, -0.72, 0.55), 0.16, 0.02, 0.32, ORANGE, rot=(1.5708, 0, 0), verts=10)
    style.box("Fin", (0.2, 0.35, 0.55), (0.28, 0.32, 0.06), ORANGE)
    style.box("FinB", (-0.2, 0.35, 0.55), (0.28, 0.32, 0.06), ORANGE)
    style.box("FinT", (0, 0.35, 0.78), (0.06, 0.32, 0.28), ORANGE)
    style.ball("Nozzle", (0, 0.62, 0.55), 0.1, ORANGE, emit=8, segs=8, rings=6)
    style.box("Grip", (0, 0.1, 0.22), (0.12, 0.2, 0.28), DARK)
    style.torus("Orbit", (0, 0, 0.95), 0.26, 0.025, ORANGE, rot=(0.8, 0.4, 0), emit=4)
    return style.publish("RocketDash", "rocket-dash")


if __name__ == "__main__":
    build()
