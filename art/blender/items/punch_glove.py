"""Punch Glove Gun. Panelled blaster, vents, muzzle, grooved mag, spring, built glove."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

BODY = (0.05, 0.055, 0.07)
RED = (0.82, 0.03, 0.06)
GOLD = (1.0, 0.72, 0.08)
STEEL = (0.55, 0.58, 0.64)
WHITE = (0.95, 0.94, 0.92)
LACE = (0.08, 0.08, 0.09)


def build():
    style.reset_scene()
    style.box("Grip", (0, 0.28, 0.18), (0.2, 0.16, 0.42), BODY, roughness=0.5)
    style.box("GripBack", (0, 0.36, 0.2), (0.14, 0.05, 0.28), GOLD, metal=0.45)
    style.box("Mag", (0, 0.22, 0.02), (0.16, 0.12, 0.22), BODY, metal=0.35)
    for i, z in enumerate((-0.02, 0.04, 0.1)):
        style.box(f"Groove{i}", (0.09, 0.22, z), (0.02, 0.1, 0.025), GOLD, metal=0.4)
    style.box("Body", (0, 0.02, 0.46), (0.26, 0.48, 0.28), BODY, metal=0.25, roughness=0.4)
    style.box("BodyTop", (0, -0.02, 0.62), (0.22, 0.36, 0.08), (0.16, 0.17, 0.2), metal=0.5)
    style.box("Inlay", (0.145, 0.0, 0.5), (0.02, 0.28, 0.1), GOLD, metal=0.55)
    style.box("Panel", (0, -0.24, 0.48), (0.2, 0.03, 0.18), (0.2, 0.16, 0.22), metal=0.45)
    for i, z in enumerate((0.54, 0.46, 0.38)):
        style.box(f"Vent{i}", (0, -0.26, z), (0.12, 0.02, 0.025), (0.02, 0.02, 0.03))
    for i, y in enumerate((-0.08, 0.02, 0.12)):
        style.cone(f"Spike{i}", (0, y, 0.7), 0.035, 0.008, 0.1, GOLD, emit=7, verts=4)
    style.box("Barrel", (0, -0.28, 0.48), (0.16, 0.22, 0.16), STEEL, metal=0.75, roughness=0.25)
    style.cyl("Muzzle", (0, -0.42, 0.48), 0.11, 0.06, GOLD, rot=(1.5708, 0, 0), metal=0.8, roughness=0.22, verts=12)
    style.box("Trigger", (0, 0.08, 0.3), (0.04, 0.05, 0.1), STEEL, metal=0.6)
    style.box("GuardA", (-0.08, 0.06, 0.26), (0.04, 0.16, 0.04), STEEL, metal=0.65)
    style.box("GuardB", (0.08, 0.06, 0.26), (0.04, 0.16, 0.04), STEEL, metal=0.65)
    style.box("GuardC", (0, 0.12, 0.22), (0.16, 0.04, 0.04), STEEL, metal=0.65)
    style.cone("Sight", (0, -0.08, 0.72), 0.04, 0.01, 0.1, GOLD, emit=8, verts=4)
    for i in range(5):
        style.torus(f"Spring{i}", (0, -0.5 - i * 0.05, 0.48), 0.08, 0.015, GOLD, rot=(1.5708, 0, 0))
    style.cyl("Cuff", (0, -0.98, 0.48), 0.16, 0.16, WHITE, rot=(1.5708, 0, 0), verts=14, roughness=0.35)
    # Dark laces across the white cuff, on the side facing the camera.
    for i, z in enumerate((0.42, 0.48, 0.54)):
        style.box(f"LaceC{i}", (0.18, -0.98, z), (0.03, 0.12, 0.018), LACE, roughness=0.5)
        style.box(f"LaceD{i}", (0.18, -0.98, z), (0.03, 0.018, 0.1), LACE, roughness=0.5)
    style.ball("Mitt", (0, -1.32, 0.5), 0.28, RED, segs=16, rings=10, roughness=0.38, scale=(1.05, 1.2, 0.92))
    style.box("Thumb", (0.32, -1.18, 0.66), (0.16, 0.14, 0.3), RED, rot=(0.4, 0.2, 0.9), taper=0.55)
    for i, x in enumerate((-0.12, 0.0, 0.12)):
        style.ball(f"Knuckle{i}", (x, -1.62, 0.66), 0.045, WHITE, segs=8, rings=5)
    style.box("Eye0", (0.18, -1.02, 0.44), (0.035, 0.035, 0.035), GOLD, metal=0.6, roughness=0.25)
    style.box("Eye1", (0.18, -0.94, 0.52), (0.035, 0.035, 0.035), GOLD, metal=0.6, roughness=0.25)
    style.box("Strap", (0.16, -0.98, 0.34), (0.04, 0.16, 0.045), WHITE)
    style.cone("Gem", (0.15, 0.02, 0.58), 0.04, 0.01, 0.07, GOLD, rot=(0, 1.5708, 0), emit=8, verts=4)
    return style.publish("PunchGlove", "punch-glove")


if __name__ == "__main__":
    build()
