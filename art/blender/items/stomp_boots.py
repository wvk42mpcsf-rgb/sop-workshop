"""Stomp Boots. Round toe, ankle cuff, thick sole, rocket heels."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

YELLOW = (0.95, 0.58, 0.02)
SOLE = (0.04, 0.035, 0.035)
WHITE = (0.94, 0.94, 0.96)
STEEL = (0.12, 0.13, 0.16)
ORANGE = (1.0, 0.28, 0.02)


def build():
    style.reset_scene()
    style.box("Sole", (0, 0.0, 0.06), (0.52, 1.2, 0.1), SOLE, roughness=0.78)
    style.box("HeelBlock", (0, 0.42, 0.16), (0.46, 0.28, 0.16), SOLE, roughness=0.7)
    style.ball("Toe", (0, -0.4, 0.22), 0.22, YELLOW, segs=16, rings=10, roughness=0.42, scale=(1.15, 1.25, 0.85))
    style.box("ToeCap", (0, -0.58, 0.16), (0.42, 0.16, 0.1), STEEL, metal=0.88, roughness=0.2)
    style.cone("Ankle", (0, 0.08, 0.42), 0.16, 0.22, 0.4, YELLOW, roughness=0.4, verts=14)
    style.cyl("Cuff", (0, 0.12, 0.64), 0.23, 0.1, WHITE, roughness=0.32, verts=14)
    style.box("Tongue", (0, -0.08, 0.48), (0.14, 0.06, 0.22), WHITE, roughness=0.35)
    for i, z in enumerate((0.32, 0.4, 0.48, 0.56)):
        style.box(f"Lace{i}", (0, -0.18, z), (0.16, 0.02, 0.03), WHITE, roughness=0.3)
    style.box("Strap", (0, 0.05, 0.5), (0.46, 0.06, 0.06), STEEL, metal=0.82, roughness=0.22)
    style.box("Buckle", (0.18, -0.02, 0.52), (0.08, 0.06, 0.05), ORANGE, emit=7, roughness=0.25)
    style.box("Rune", (0.22, -0.02, 0.36), (0.025, 0.04, 0.14), ORANGE, emit=8)
    # Heel rockets stick out the side the camera sees.
    style.cyl("Nozzle0", (0.36, 0.32, 0.16), 0.06, 0.18, STEEL, rot=(0, 1.5708, 0), metal=0.88, roughness=0.18, verts=10)
    style.cone("Flame0", (0.54, 0.32, 0.16), 0.055, 0.012, 0.2, ORANGE, rot=(0, 1.5708, 0), emit=9, verts=6)
    style.cyl("Nozzle1", (0.18, 0.52, 0.14), 0.05, 0.14, STEEL, rot=(1.5708, 0, 0), metal=0.88, roughness=0.18, verts=10)
    style.cone("Flame1", (0.18, 0.68, 0.14), 0.048, 0.01, 0.16, ORANGE, rot=(1.5708, 0, 0), emit=9, verts=6)
    for i, y in enumerate((-0.35, -0.05, 0.25)):
        style.box(f"Tread{i}", (0, y, 0.012), (0.42, 0.08, 0.025), (0.1, 0.07, 0.06), roughness=0.85)
    style.cone("Spike", (0, -0.68, 0.1), 0.04, 0.008, 0.08, STEEL, rot=(1.5708, 0, 0), metal=0.8, verts=4)
    return style.publish("StompBoots", "stomp-boots")


if __name__ == "__main__":
    build()
