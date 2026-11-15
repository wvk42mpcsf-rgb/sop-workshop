"""Blink Crystal. Faceted purple gem in a gold setting, glowing core."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

PURPLE = (0.42, 0.05, 0.95)
GOLD = (0.95, 0.72, 0.12)
DARK = (0.05, 0.03, 0.08)


def build():
    style.reset_scene()
    style.cone("Gem", (0, 0, 0.78), 0.2, 0.02, 0.62, PURPLE, emit=0.3, verts=6, roughness=0.05, transmission=0.8)
    style.cone("GemB", (0, 0, 0.48), 0.02, 0.2, 0.28, PURPLE, emit=0.3, verts=6, roughness=0.05, transmission=0.8)
    style.ball("Core", (0, 0, 0.62), 0.07, (1, 0.9, 0.4), emit=9, segs=8, rings=5, roughness=0.15)
    for rot in ((0.4, 0, 0), (-0.4, 0, 0), (0, 0.5, 0), (0, -0.5, 0)):
        style.cone("Shard", (0, 0, 0.7), 0.06, 0.01, 0.28, PURPLE, rot=rot, emit=1.5, verts=4)
    for x, y in ((0.12, 0), (-0.12, 0), (0, 0.12), (0, -0.12)):
        style.box("Prong", (x, y, 0.95), (0.04, 0.04, 0.28), GOLD, metal=0.8, roughness=0.25, taper=0.4)
    style.cyl("Cap", (0, 0, 0.28), 0.14, 0.1, GOLD, metal=0.8, roughness=0.25, verts=8)
    style.box("Grip", (0, 0, 0.12), (0.1, 0.1, 0.18), DARK, metal=0.4)
    style.cone("Pommel", (0, 0, 0.02), 0.06, 0.015, 0.08, GOLD, emit=8, verts=4)
    style.cord("Ribbon", 0.4, 0.95, 0.16, 2.0, GOLD, depth=0.01, emit=6)
    style.cyl("Band", (0, 0, 0.36), 0.16, 0.04, GOLD, metal=0.75, verts=10)
    for i, x in enumerate((-0.08, 0.08)):
        style.box(f"Wing{i}", (x, 0, 0.32), (0.22, 0.04, 0.08), GOLD, rot=(0, 0, x * 4), metal=0.6, taper=0.5)
    style.box("Setting", (0, -0.12, 0.62), (0.16, 0.04, 0.28), GOLD, metal=0.7)
    style.box("SettingB", (0.12, 0, 0.7), (0.04, 0.12, 0.24), GOLD, metal=0.65)
    return style.publish("BlinkCrystal", "blink-crystal")


if __name__ == "__main__":
    build()
