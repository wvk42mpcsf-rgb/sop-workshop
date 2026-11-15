"""Giant Potion. Round glass flask, glowing liquid, cork, mushroom emblem."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

GLASS = (0.15, 0.72, 0.28)
GLOW = (0.55, 1.0, 0.15)
CORK = (0.4, 0.2, 0.08)
GOLD = (0.9, 0.68, 0.16)
RED = (0.75, 0.05, 0.08)
NAVY = (0.04, 0.08, 0.05)


def build():
    style.reset_scene()
    style.ball("Flask", (0, 0, 0.42), 0.28, GLASS, segs=24, rings=16, roughness=0.02, transmission=0.96)
    style.cyl("Neck", (0, 0, 0.78), 0.07, 0.28, GLASS, roughness=0.08, transmission=0.8, verts=12)
    style.cyl("Lip", (0, 0, 0.92), 0.09, 0.04, GOLD, metal=0.75, roughness=0.22, verts=12)
    style.cyl("Cork", (0, 0, 1.04), 0.055, 0.16, CORK, roughness=0.7, verts=8)
    style.ball("Wax", (0.03, -0.02, 0.94), 0.03, RED, segs=6, rings=4, roughness=0.55)
    style.ball("Drip", (0.04, -0.03, 0.88), 0.02, RED, segs=6, rings=4, roughness=0.55)
    style.ball("Liquid", (0, 0, 0.34), 0.2, GLOW, emit=10, segs=16, rings=10, roughness=0.15)
    style.cyl("Fill", (0, 0, 0.48), 0.12, 0.16, GLOW, emit=6, verts=12, roughness=0.2)
    style.box("Label", (0, -0.26, 0.4), (0.18, 0.03, 0.2), GOLD, metal=0.35, roughness=0.4)
    style.cyl("Stem", (0, -0.3, 0.36), 0.02, 0.08, (0.95, 0.92, 0.85), rot=(1.5708, 0, 0), roughness=0.45, verts=6)
    style.ball("Cap", (0, -0.34, 0.4), 0.055, RED, segs=10, rings=6, roughness=0.4, scale=(1.3, 0.7, 1.0))
    style.ball("Spot", (0.02, -0.37, 0.43), 0.015, (1, 0.95, 0.9), segs=6, rings=4)
    style.ball("SpotB", (-0.02, -0.37, 0.38), 0.012, (1, 0.95, 0.9), segs=6, rings=4)
    style.cone("Gem", (0, -0.29, 0.5), 0.035, 0.008, 0.06, GLOW, rot=(1.5708, 0, 0), emit=8, verts=4)
    style.cord("Vine", 0.55, 0.9, 0.1, 2.2, NAVY, depth=0.012, roughness=0.65)
    style.box("Leaf", (0.1, -0.04, 0.7), (0.08, 0.025, 0.05), (0.2, 0.65, 0.18), rot=(0.3, 0.4, 0.5), taper=0.5, roughness=0.5)
    style.box("LeafB", (-0.08, 0.02, 0.62), (0.07, 0.02, 0.045), (0.25, 0.7, 0.2), rot=(0.2, -0.5, -0.4), taper=0.5)
    style.cyl("Foot", (0, 0, 0.08), 0.12, 0.05, GOLD, metal=0.6, roughness=0.3, verts=10)
    style.box("Arrow", (0, -0.3, 0.28), (0.04, 0.02, 0.1), GLOW, emit=8, roughness=0.2)
    style.cyl("Ring", (0, 0, 0.7), 0.1, 0.03, GOLD, metal=0.75, roughness=0.22, verts=10)
    return style.publish("GiantPotion", "giant-potion")


if __name__ == "__main__":
    build()
