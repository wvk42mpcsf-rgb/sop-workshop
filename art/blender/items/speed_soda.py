"""Speed Soda. Red can, label band, pull tab, cyan bolt."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

RED = (0.82, 0.1, 0.16)
WHITE = (0.95, 0.95, 0.96)
CYAN = (0.3, 0.9, 1.0)
STEEL = (0.75, 0.78, 0.82)


def build():
    style.reset_scene()
    style.cyl("Can", (0, 0, 0.48), 0.16, 0.78, RED, roughness=0.35, verts=14)
    style.cyl("Top", (0, 0, 0.88), 0.15, 0.05, STEEL, metal=0.8, roughness=0.22, verts=14)
    style.cyl("Bottom", (0, 0, 0.08), 0.15, 0.05, STEEL, metal=0.75, roughness=0.25, verts=14)
    style.cyl("Label", (0, 0, 0.48), 0.17, 0.28, WHITE, verts=14)
    style.box("Bolt", (0, -0.16, 0.48), (0.08, 0.03, 0.22), CYAN, emit=5)
    style.box("BoltB", (0.05, -0.16, 0.4), (0.06, 0.03, 0.08), CYAN, emit=4, rot=(0, 0, 0.6))
    style.box("Tab", (0.06, -0.02, 0.93), (0.1, 0.04, 0.02), STEEL, metal=0.8)
    style.cyl("TabRing", (0.1, -0.02, 0.95), 0.035, 0.015, STEEL, metal=0.8, verts=8, bevel=False)
    style.box("Stripe", (0, -0.16, 0.68), (0.22, 0.02, 0.04), CYAN, emit=2)
    for i, z in enumerate((0.28, 0.4, 0.62, 0.74)):
        style.ball(f"Bubble{i}", (0.08, -0.14, z), 0.03, CYAN, emit=2, segs=16, rings=12)
    style.box("Slot", (0.12, 0, 0.9), (0.04, 0.08, 0.015), STEEL, metal=0.7)
    style.cyl("Rim", (0, 0, 0.9), 0.155, 0.02, STEEL, metal=0.8, verts=14)
    for i, x in enumerate((-0.06, 0.06)):
        style.box(f"BoltArm{i}", (x, -0.17, 0.5), (0.04, 0.02, 0.12), CYAN, emit=3, rot=(0, 0, 0.5 if x > 0 else -0.5))
    style.box("LabelPlate", (0, -0.18, 0.48), (0.24, 0.08, 0.36), WHITE)
    for i, z in enumerate((0.38, 0.48, 0.58)):
        style.box(f"Dash{i}", (0.05, -0.2, z), (0.08, 0.02, 0.03), CYAN, emit=2)
    return style.publish("SpeedSoda", "speed-soda")


if __name__ == "__main__":
    build()
