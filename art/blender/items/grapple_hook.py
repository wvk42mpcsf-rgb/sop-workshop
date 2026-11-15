"""Grapple Hook. Brass spool, wound cable, teal hook with a barb and latch gem."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

TEAL = (0.08, 0.62, 0.58)
GOLD = (0.86, 0.66, 0.22)
DARK = (0.1, 0.12, 0.14)
STEEL = (0.68, 0.7, 0.74)


def build():
    style.reset_scene()
    style.cyl("Spool", (0, 0, 0.28), 0.2, 0.22, GOLD, metal=0.8, roughness=0.28, verts=14)
    style.cyl("Core", (0, 0, 0.28), 0.08, 0.28, DARK, metal=0.4, verts=8)
    for i, z in enumerate((0.2, 0.28, 0.36)):
        style.cyl(f"Cable{i}", (0, 0, z), 0.16, 0.035, TEAL, verts=14)
    style.box("Housing", (0, 0.02, 0.55), (0.16, 0.16, 0.28), DARK, metal=0.5, roughness=0.35)
    style.box("Shank", (0, 0.02, 0.95), (0.1, 0.1, 0.55), TEAL, metal=0.55, roughness=0.32)
    style.box("Bill", (0.22, 0.02, 1.22), (0.4, 0.1, 0.1), TEAL, metal=0.55, roughness=0.32)
    style.cone("Barb", (0.42, 0.02, 1.14), 0.06, 0.015, 0.14, STEEL, rot=(0, 0.6, 1.2), metal=0.7, verts=4)
    style.ball("Latch", (0.38, -0.02, 1.22), 0.055, GOLD, emit=5, segs=8, rings=5)
    style.box("Plate", (0, -0.1, 0.55), (0.12, 0.04, 0.18), GOLD, metal=0.6)
    for z in (0.48, 0.64):
        style.cyl("Rivet", (0.09, 0.02, z), 0.025, 0.03, STEEL, rot=(0, 1.5708, 0), metal=0.6, verts=6, bevel=False)
    style.box("Grip", (0, 0, 0.06), (0.12, 0.12, 0.1), DARK)
    style.cord("Cable", 0.16, 0.42, 0.18, 2.2, TEAL, depth=0.012, metal=0.4)
    style.box("BillB", (0.08, 0.02, 1.18), (0.22, 0.08, 0.08), TEAL, metal=0.55)
    style.cone("BarbB", (0.48, 0.06, 1.28), 0.04, 0.01, 0.12, STEEL, rot=(0.2, 0.4, 0.4), metal=0.7, verts=4)
    style.cone("BarbC", (0.34, -0.08, 1.3), 0.035, 0.008, 0.1, GOLD, emit=3, verts=4)
    for i, z in enumerate((0.7, 0.85, 1.0)):
        style.box(f"Slot{i}", (0, -0.06, z), (0.06, 0.02, 0.08), DARK)
    return style.publish("GrappleHook", "grapple-hook")


if __name__ == "__main__":
    build()
