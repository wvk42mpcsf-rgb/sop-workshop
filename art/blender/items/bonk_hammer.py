"""Bonk Hammer. Head bands, centre emblem, rivets, spike, spiral grip, collar, pommel."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

WOOD = (0.45, 0.16, 0.04)
DARK = (0.05, 0.03, 0.02)
IRON = (0.06, 0.07, 0.09)
STEEL = (0.75, 0.78, 0.84)
CYAN = (0.1, 0.85, 1.0)


def build():
    style.reset_scene()
    style.cyl("Haft", (0, 0, 0.62), 0.07, 1.12, WOOD, roughness=0.55, verts=12)
    style.cord("Wrap", 0.2, 1.08, 0.09, 3.0, DARK, depth=0.02, roughness=0.6)
    style.cyl("Pommel", (0, 0, 0.08), 0.13, 0.1, IRON, metal=0.88, roughness=0.25, verts=12)
    style.cyl("PommelCap", (0, 0, 0.14), 0.09, 0.04, STEEL, metal=0.75, roughness=0.22, verts=10)
    style.cone("PommelGem", (0, -0.12, 0.08), 0.05, 0.012, 0.08, CYAN, rot=(1.5708, 0, 0), emit=8, verts=4)
    style.cyl("Collar", (0, 0, 1.18), 0.12, 0.1, IRON, metal=0.9, roughness=0.22, verts=12)
    style.cyl("CollarRing", (0, 0, 1.25), 0.09, 0.03, STEEL, metal=0.7, roughness=0.25, verts=10)
    style.box("Head", (0, 0, 1.58), (1.28, 0.7, 0.55), WOOD, roughness=0.48)
    style.box("BandL", (-0.52, 0, 1.58), (0.16, 0.78, 0.62), IRON, metal=0.9, roughness=0.22)
    style.box("BandR", (0.52, 0, 1.58), (0.16, 0.78, 0.62), IRON, metal=0.9, roughness=0.22)
    style.box("Centre", (0, -0.37, 1.58), (0.46, 0.06, 0.4), STEEL, metal=0.75, roughness=0.24)
    style.cone("Emblem", (0, -0.44, 1.58), 0.1, 0.02, 0.12, CYAN, rot=(1.5708, 0, 0), emit=8, verts=4)
    for i, (x, z) in enumerate(((-0.14, 1.72), (0.14, 1.72), (-0.14, 1.44), (0.14, 1.44))):
        style.cyl(f"Stud{i}", (x, -0.42, z), 0.025, 0.03, STEEL, rot=(1.5708, 0, 0), metal=0.7, verts=6)
    style.cyl("SpikeBase", (0, 0, 1.88), 0.1, 0.06, STEEL, metal=0.75, roughness=0.25, verts=8)
    style.cone("Spike", (0, 0, 2.08), 0.09, 0.012, 0.32, STEEL, metal=0.7, verts=4)
    for i, (x, z) in enumerate(((-0.52, 1.8), (-0.52, 1.4), (0.52, 1.8), (0.52, 1.4))):
        style.cyl(f"Rivet{i}", (x, -0.4, z), 0.04, 0.05, STEEL, rot=(1.5708, 0, 0), metal=0.65, verts=6)
    style.box("Crack", (-0.12, -0.4, 1.4), (0.03, 0.025, 0.18), CYAN, emit=7, rot=(0, 0, 0.6))
    style.box("CrackB", (0.14, -0.4, 1.72), (0.03, 0.025, 0.16), CYAN, emit=7, rot=(0, 0, -0.55))
    style.cord("Ribbon", 0.98, 1.2, 0.12, 1.5, CYAN, depth=0.012, emit=7)
    return style.publish("BonkHammer", "bonk-hammer")


if __name__ == "__main__":
    build()
