"""Bubble Shield. Domed buckler, rim, boss gem, rivets, grip."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

CYAN = (0.45, 0.82, 0.95)
GOLD = (0.86, 0.66, 0.22)
DARK = (0.08, 0.14, 0.18)
WHITE = (0.95, 0.98, 1.0)


def build():
    style.reset_scene()
    style.ball("Dome", (0, 0.02, 0.48), 0.34, CYAN, emit=0.6, segs=28, rings=16, roughness=0.2)
    style.torus("Rim", (0, 0.0, 0.4), 0.32, 0.035, GOLD)
    style.ball("Boss", (0, -0.22, 0.5), 0.09, WHITE, emit=4, segs=8, rings=6)
    style.cone("Spike", (0, -0.32, 0.5), 0.05, 0.01, 0.12, GOLD, rot=(1.5708, 0, 0), metal=0.7, verts=4)
    style.box("Grip", (0, 0.12, 0.16), (0.1, 0.1, 0.32), DARK, metal=0.4)
    style.cyl("Handle", (0, 0.18, 0.36), 0.04, 0.22, GOLD, rot=(1.5708, 0, 0), metal=0.7, verts=8)
    for i in range(6):
        a = i / 6 * math.pi * 2
        style.cyl(
            "Rivet",
            (math.cos(a) * 0.26, math.sin(a) * 0.08 - 0.08, 0.4 + math.sin(a) * 0.05),
            0.028,
            0.03,
            GOLD,
            metal=0.6,
            verts=6,
            bevel=False,
        )
    for i in range(8):
        a = i / 8 * math.pi * 2
        style.cone(
            f"Spike{i}",
            (math.cos(a) * 0.34, math.sin(a) * 0.08, 0.4 + math.sin(a) * 0.06),
            0.03,
            0.006,
            0.1,
            GOLD,
            rot=(0, 0, a),
            metal=0.65,
            verts=4,
        )
    style.box("Seam", (0, -0.28, 0.62), (0.16, 0.02, 0.04), CYAN, emit=3)
    style.box("BossPlate", (0, -0.16, 0.48), (0.4, 0.12, 0.4), GOLD, metal=0.7)
    style.box("Back", (0, 0.18, 0.4), (0.45, 0.16, 0.5), DARK, metal=0.45)
    style.box("Brace", (0, 0.08, 0.22), (0.28, 0.08, 0.08), GOLD, metal=0.6)
    style.box("BraceB", (0.16, 0.02, 0.3), (0.06, 0.16, 0.28), DARK, metal=0.4)
    return style.publish("BubbleShield", "bubble-shield")


if __name__ == "__main__":
    build()
