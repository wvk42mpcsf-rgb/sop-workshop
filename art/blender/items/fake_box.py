"""Fake Item Box. Slat crate, corner brackets, pink ribbon, glowing gem."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

WOOD = (0.55, 0.28, 0.06)
GOLD = (0.95, 0.68, 0.1)
PINK = (0.95, 0.08, 0.32)
DARK = (0.12, 0.06, 0.03)


def build():
    style.reset_scene()
    for i, x in enumerate((-0.22, 0.0, 0.22)):
        style.box(f"Slat{i}", (x, 0, 0.38), (0.16, 0.7, 0.7), WOOD, roughness=0.55)
    style.box("Lid", (0, 0, 0.76), (0.72, 0.72, 0.08), WOOD, roughness=0.5)
    for x, y in ((0.32, 0.32), (-0.32, 0.32), (0.32, -0.32), (-0.32, -0.32)):
        style.box(f"Bracket{x}{y}", (x, y, 0.4), (0.1, 0.1, 0.72), GOLD, metal=0.75, roughness=0.28)
    style.box("Ribbon", (0, 0, 0.4), (0.1, 0.76, 0.76), PINK)
    style.box("RibbonB", (0, 0, 0.4), (0.76, 0.1, 0.76), PINK)
    style.box("BowL", (-0.12, 0, 0.88), (0.2, 0.08, 0.12), PINK, rot=(0, 0.4, 0.5), taper=0.4)
    style.box("BowR", (0.12, 0, 0.88), (0.2, 0.08, 0.12), PINK, rot=(0, -0.4, -0.5), taper=0.4)
    style.cone("Gem", (0, -0.38, 0.4), 0.08, 0.015, 0.12, GOLD, rot=(1.5708, 0, 0), emit=8, verts=4)
    style.box("Mark", (0, -0.4, 0.4), (0.04, 0.03, 0.16), (1, 1, 1), emit=3)
    style.box("MarkB", (0, -0.4, 0.4), (0.16, 0.03, 0.04), (1, 1, 1), emit=3)
    for i, (x, y) in enumerate(((-0.28, -0.28), (0.28, -0.28), (-0.28, 0.28), (0.28, 0.28))):
        style.cyl(f"Nail{i}", (x, y, 0.8), 0.03, 0.04, GOLD, metal=0.7, verts=6)
    style.cone("Knot", (0, 0, 0.96), 0.05, 0.012, 0.08, PINK, emit=2, verts=4)
    return style.publish("FakeBox", "fake-box")


if __name__ == "__main__":
    build()
