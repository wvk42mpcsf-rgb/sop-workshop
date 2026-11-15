"""Rocket Dash. Twin-nozzle jetpack, fins, straps, emissive cores."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

WHITE = (0.9, 0.92, 0.94)
IRON = (0.05, 0.055, 0.07)
ORANGE = (1.0, 0.32, 0.02)
DARK = (0.08, 0.08, 0.1)


def build():
    style.reset_scene()
    style.box("Plate", (0, 0.05, 0.55), (0.7, 0.12, 0.85), IRON, metal=0.55, roughness=0.35)
    style.cyl("TankL", (-0.18, -0.02, 0.55), 0.13, 0.95, WHITE, roughness=0.35, verts=10)
    style.cyl("TankR", (0.18, -0.02, 0.55), 0.13, 0.95, WHITE, roughness=0.35, verts=10)
    style.cyl("BandL", (-0.18, -0.02, 0.85), 0.145, 0.06, ORANGE, verts=10)
    style.cyl("BandR", (0.18, -0.02, 0.85), 0.145, 0.06, ORANGE, verts=10)
    style.cyl("NozzleL", (-0.18, -0.02, 0.08), 0.09, 0.16, IRON, metal=0.8, roughness=0.25, verts=10)
    style.cyl("NozzleR", (0.18, -0.02, 0.08), 0.09, 0.16, IRON, metal=0.8, roughness=0.25, verts=10)
    style.cone("CoreL", (-0.18, -0.02, 0.02), 0.05, 0.02, 0.08, ORANGE, emit=9, verts=8)
    style.cone("CoreR", (0.18, -0.02, 0.02), 0.05, 0.02, 0.08, ORANGE, emit=9, verts=8)
    style.box("FinL", (-0.38, 0.02, 0.45), (0.08, 0.28, 0.42), ORANGE, taper=0.45)
    style.box("FinR", (0.38, 0.02, 0.45), (0.08, 0.28, 0.42), ORANGE, taper=0.45)
    style.box("FinT", (0, -0.16, 0.7), (0.36, 0.06, 0.16), ORANGE)
    style.box("Strap", (0, 0.12, 0.35), (0.55, 0.05, 0.08), DARK, roughness=0.6)
    style.box("StrapB", (0, 0.12, 0.75), (0.55, 0.05, 0.08), DARK, roughness=0.6)
    style.box("Slot", (0, -0.1, 0.55), (0.22, 0.04, 0.08), ORANGE, emit=2)
    style.cyl("Handle", (0, 0.02, 1.08), 0.05, 0.28, IRON, rot=(1.5708, 0, 0), metal=0.7, verts=8)
    for i, z in enumerate((0.35, 0.55, 0.75)):
        style.box(f"Vent{i}", (0, -0.12, z), (0.28, 0.02, 0.04), DARK)
    style.cone("FlameL", (-0.18, -0.02, -0.02), 0.04, 0.01, 0.12, ORANGE, emit=4, verts=6)
    style.cone("FlameR", (0.18, -0.02, -0.02), 0.04, 0.01, 0.12, ORANGE, emit=4, verts=6)
    style.box("Buckle", (0, 0.16, 0.55), (0.12, 0.04, 0.08), ORANGE, emit=2)
    return style.publish("RocketDash", "rocket-dash")


if __name__ == "__main__":
    build()
