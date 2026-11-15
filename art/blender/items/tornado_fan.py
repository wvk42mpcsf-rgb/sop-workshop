"""Tornado Fan. Caged blades, emissive hub, handle. Cage rings are the guard, not an idle orbit."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

GREEN = (0.02, 0.62, 0.22)
WHITE = (0.94, 0.96, 0.95)
DARK = (0.04, 0.05, 0.06)
GLOW = (0.6, 1.0, 0.7)
STEEL = (0.2, 0.22, 0.26)


def build():
    style.reset_scene()
    style.cyl("Hub", (0, 0, 0.42), 0.12, 0.14, GREEN, verts=12)
    style.ball("Core", (0, -0.04, 0.42), 0.06, GLOW, emit=9, segs=20, rings=12)
    for i in range(3):
        ang = i * math.pi / 3
        style.box(
            f"Blade{i}",
            (math.cos(ang) * 0.28, math.sin(ang) * 0.28, 0.42),
            (0.55, 0.08, 0.04),
            WHITE,
            rot=(0, 0, ang),
            taper=0.45,
        )
    style.torus("CageA", (0, 0, 0.42), 0.42, 0.018, STEEL, rot=(1.5708, 0, 0))
    style.torus("CageB", (0, 0, 0.42), 0.42, 0.018, STEEL, rot=(0, 1.5708, 0))
    for i in range(8):
        ang = i / 8 * math.pi * 2
        style.box(
            f"Bar{i}",
            (math.cos(ang) * 0.42, math.sin(ang) * 0.42, 0.42),
            (0.03, 0.03, 0.36),
            STEEL,
            metal=0.6,
        )
    style.box("Handle", (0, -0.08, 0.12), (0.1, 0.12, 0.28), DARK, roughness=0.55)
    style.box("Grip", (0, -0.08, 0.04), (0.12, 0.14, 0.1), GREEN)
    style.cone("Gem", (0, -0.16, 0.18), 0.03, 0.008, 0.06, GLOW, rot=(1.5708, 0, 0), emit=4, verts=4)
    style.cyl("Collar", (0, -0.02, 0.26), 0.07, 0.05, STEEL, metal=0.7, verts=8)
    style.box("Housing", (0, 0.08, 0.42), (0.36, 0.16, 0.36), DARK, metal=0.45)
    style.box("Motor", (0, 0.12, 0.42), (0.28, 0.12, 0.24), GREEN)
    style.box("GuardLip", (0, -0.22, 0.42), (0.55, 0.04, 0.12), STEEL, metal=0.6)
    style.box("GuardLipB", (0.22, 0, 0.42), (0.04, 0.4, 0.1), STEEL, metal=0.6)
    return style.publish("TornadoFan", "tornado-fan")


if __name__ == "__main__":
    build()
