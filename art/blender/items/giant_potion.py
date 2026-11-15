"""Giant Potion. Glass bottle, cork, label, glowing liquid."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

GLASS = (0.55, 0.82, 0.45)
GLOW = (0.7, 1.0, 0.35)
CORK = (0.45, 0.26, 0.12)
GOLD = (0.9, 0.72, 0.28)


def build():
    style.reset_scene()
    style.cyl("Bottle", (0, 0, 0.42), 0.22, 0.55, GLASS, roughness=0.25, verts=12)
    style.cyl("Shoulder", (0, 0, 0.72), 0.14, 0.12, GLASS, roughness=0.25, verts=10)
    style.cyl("Neck", (0, 0, 0.86), 0.07, 0.2, GLASS, roughness=0.22, verts=8)
    style.cyl("Cork", (0, 0, 1.02), 0.06, 0.14, CORK, roughness=0.65, verts=8)
    style.cyl("Wax", (0, 0, 0.94), 0.08, 0.05, (0.7, 0.15, 0.18), verts=8)
    style.cyl("Liquid", (0, 0, 0.32), 0.16, 0.32, GLOW, emit=4, verts=10)
    style.box("Label", (0, -0.2, 0.4), (0.2, 0.03, 0.22), GOLD, metal=0.3)
    style.cone("Gem", (0, -0.22, 0.4), 0.05, 0.01, 0.08, GLOW, rot=(1.5708, 0, 0), emit=5, verts=4)
    style.cyl("Foot", (0, 0, 0.06), 0.16, 0.06, (0.2, 0.4, 0.22), verts=10)
    style.cord("Vine", 0.18, 0.9, 0.2, 2.4, (0.15, 0.45, 0.18), depth=0.012, roughness=0.6)
    for i, z in enumerate((0.28, 0.42, 0.56)):
        style.box(f"Leaf{i}", (0.16, -0.08, z), (0.1, 0.03, 0.06), (0.3, 0.7, 0.25), rot=(0.2, 0.4, 0.6), taper=0.5)
    for i, z in enumerate((0.96, 0.9, 0.84)):
        style.ball(f"Drip{i}", (0.04, -0.04, z), 0.025, (0.7, 0.15, 0.18), segs=6, rings=4)
    style.box("LabelGem", (0, -0.23, 0.48), (0.04, 0.02, 0.08), GLOW, emit=4)
    style.box("LabelBand", (0, -0.2, 0.28), (0.22, 0.03, 0.06), GOLD, metal=0.4)
    style.box("LabelBandB", (0, -0.2, 0.52), (0.22, 0.03, 0.06), GOLD, metal=0.4)
    style.cyl("Ring", (0, 0, 0.78), 0.16, 0.04, GOLD, metal=0.7, verts=10)
    return style.publish("GiantPotion", "giant-potion")


if __name__ == "__main__":
    build()
