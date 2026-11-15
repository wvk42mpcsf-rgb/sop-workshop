"""Speed Soda. Saturated red can, silver ends, lightning label, fizz."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

RED = (0.78, 0.02, 0.05)
WHITE = (0.95, 0.95, 0.97)
CYAN = (0.15, 0.85, 1.0)
STEEL = (0.72, 0.76, 0.82)
NAVY = (0.05, 0.07, 0.12)


def build():
    style.reset_scene()
    style.cyl("Can", (0, 0, 0.5), 0.16, 0.78, RED, roughness=0.28, metal=0.15, verts=28)
    style.cyl("Top", (0, 0, 0.9), 0.15, 0.06, STEEL, metal=0.9, roughness=0.18, verts=16)
    style.cyl("Bottom", (0, 0, 0.08), 0.15, 0.06, STEEL, metal=0.85, roughness=0.22, verts=16)
    style.cyl("Rim", (0, 0, 0.94), 0.155, 0.025, STEEL, metal=0.9, roughness=0.16, verts=16)
    style.cyl("Band", (0, 0, 0.22), 0.168, 0.07, NAVY, metal=0.55, roughness=0.28, verts=24)
    style.cyl("BandTop", (0, 0, 0.78), 0.168, 0.05, NAVY, metal=0.55, roughness=0.28, verts=24)
    style.box("Label", (0, -0.17, 0.5), (0.2, 0.035, 0.4), WHITE, roughness=0.35)
    style.box("Bolt", (-0.045, -0.22, 0.64), (0.03, 0.02, 0.2), CYAN, emit=9, rot=(0, 0.65, 0), roughness=0.2)
    style.box("BoltB", (0.045, -0.22, 0.5), (0.03, 0.02, 0.2), CYAN, emit=9, rot=(0, -0.65, 0), roughness=0.2)
    style.box("BoltC", (-0.04, -0.22, 0.36), (0.03, 0.02, 0.18), CYAN, emit=9, rot=(0, 0.65, 0), roughness=0.2)
    style.box("Tab", (0.07, -0.02, 0.98), (0.1, 0.04, 0.02), STEEL, metal=0.85, roughness=0.2)
    style.cyl("TabRing", (0.12, -0.02, 1.0), 0.03, 0.015, STEEL, metal=0.85, roughness=0.2, verts=8, bevel=False)
    style.box("Slot", (0.1, 0.0, 0.94), (0.04, 0.07, 0.015), NAVY, roughness=0.4)
    for i, z in enumerate((0.35, 0.5, 0.66, 0.82, 1.02, 1.12)):
        style.ball(f"Fizz{i}", (0.02, -0.22 - i * 0.01, z), 0.03, CYAN, emit=6, segs=8, rings=5, roughness=0.15)
    style.box("LabelEdge", (0, -0.16, 0.5), (0.22, 0.02, 0.46), NAVY, roughness=0.4)
    style.box("Stripe", (0, -0.17, 0.3), (0.22, 0.02, 0.035), CYAN, emit=5)
    style.box("StripeB", (0, -0.17, 0.72), (0.22, 0.02, 0.035), CYAN, emit=5)
    return style.publish("SpeedSoda", "speed-soda")


if __name__ == "__main__":
    build()
