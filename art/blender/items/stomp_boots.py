"""Stomp Boots. Yellow boot, metal toe, laces, tread, orange ankle rune."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

YELLOW = (0.95, 0.72, 0.12)
SOLE = (0.12, 0.09, 0.08)
WHITE = (0.93, 0.93, 0.95)
STEEL = (0.62, 0.64, 0.68)
ORANGE = (1.0, 0.38, 0.08)


def build():
    style.reset_scene()
    style.box("Boot", (0, -0.02, 0.38), (0.52, 0.95, 0.42), YELLOW, roughness=0.48)
    style.box("Toe", (0, -0.48, 0.22), (0.56, 0.38, 0.28), YELLOW, roughness=0.45)
    style.box("ToeCap", (0, -0.62, 0.16), (0.5, 0.22, 0.16), STEEL, metal=0.75, roughness=0.28)
    style.box("Sole", (0, -0.05, 0.07), (0.62, 1.2, 0.12), SOLE, roughness=0.7)
    style.box("Heel", (0, 0.42, 0.16), (0.48, 0.28, 0.22), SOLE, roughness=0.65)
    style.box("Cuff", (0, 0.28, 0.62), (0.46, 0.32, 0.18), WHITE, roughness=0.4)
    for i, y in enumerate((-0.15, 0.0, 0.15)):
        style.box(f"Lace{i}", (0, y, 0.52), (0.16, 0.04, 0.04), WHITE)
    style.box("Tongue", (0, -0.05, 0.58), (0.16, 0.22, 0.08), WHITE)
    style.box("Strap", (0, 0.22, 0.48), (0.56, 0.08, 0.08), STEEL, metal=0.65, roughness=0.3)
    style.box("Buckle", (0.22, 0.22, 0.5), (0.1, 0.1, 0.06), ORANGE, emit=2)
    style.box("Rune", (0.27, 0.05, 0.4), (0.04, 0.16, 0.16), ORANGE, emit=5)
    for i, y in enumerate((-0.35, -0.05, 0.25)):
        style.box(f"Tread{i}", (0, y, 0.02), (0.5, 0.08, 0.04), (0.22, 0.16, 0.12))
    style.cone("Spike", (0, -0.7, 0.1), 0.06, 0.01, 0.1, STEEL, rot=(1.5708, 0, 0), metal=0.7, verts=4)
    for i, x in enumerate((-0.16, -0.05, 0.06, 0.16)):
        style.cone(f"Crystal{i}", (x, -0.55, 0.28), 0.04, 0.008, 0.14, ORANGE, emit=2.2, verts=4)
    style.box("Seam", (0, -0.2, 0.16), (0.28, 0.02, 0.03), ORANGE, emit=3)
    style.cyl("RivetL", (-0.22, 0.22, 0.5), 0.03, 0.04, STEEL, rot=(0, 1.5708, 0), metal=0.6, verts=6)
    style.cyl("RivetR", (0.22, 0.22, 0.5), 0.03, 0.04, STEEL, rot=(0, 1.5708, 0), metal=0.6, verts=6)
    return style.publish("StompBoots", "stomp-boots")


if __name__ == "__main__":
    build()
