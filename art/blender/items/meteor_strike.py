"""Meteor Strike. Jagged rock, glowing lava seams, no orbit ring."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

ROCK = (0.14, 0.1, 0.11)
LAVA = (1.0, 0.42, 0.08)
DARK = (0.08, 0.05, 0.06)


def build():
    style.reset_scene()
    style.rock("Core", (0, 0, 0.48), 0.28, ROCK)
    style.box("CrustCore", (0, 0, 0.4), (0.4, 0.36, 0.32), ROCK)
    style.box("CrustDark", (0.05, -0.06, 0.55), (0.32, 0.28, 0.26), DARK)
    for i in range(8):
        ang = i / 8 * math.pi * 2
        lift = 0.08 if i % 2 == 0 else -0.04
        style.rock(
            f"Chunk{i}",
            (math.cos(ang) * 0.22, math.sin(ang) * 0.22, 0.46 + lift),
            0.12,
            ROCK if i % 2 == 0 else DARK,
        )
    seams = (
        ((0, -0.2, 0.5), (0.025, 0.025, 0.32), (0.2, 0, 0.4)),
        ((0.14, -0.14, 0.4), (0.22, 0.02, 0.025), (0, 0.3, 0.2)),
        ((-0.12, -0.12, 0.56), (0.025, 0.02, 0.2), (0.4, 0, -0.3)),
        ((0.04, -0.16, 0.34), (0.16, 0.02, 0.025), (0, 0, 0.8)),
        ((-0.06, 0.1, 0.54), (0.025, 0.02, 0.18), (0.5, 0.2, 0.2)),
        ((0.1, 0.08, 0.38), (0.14, 0.02, 0.025), (0, 0.4, -0.5)),
    )
    for i, (loc, size, rot) in enumerate(seams):
        style.box(f"Seam{i}", loc, size, LAVA, rot=rot, emit=2.2)
    style.ball("Heart", (0, -0.06, 0.48), 0.05, LAVA, emit=2.5, segs=8, rings=5)
    for i in range(6):
        ang = i / 6 * math.pi * 2
        style.box(
            f"Crust{i}",
            (math.cos(ang) * 0.18, math.sin(ang) * 0.18, 0.42 + (i % 2) * 0.1),
            (0.16, 0.1, 0.14),
            ROCK,
            rot=(0.3, ang, 0.2),
        )
    return style.publish("MeteorStrike", "meteor-strike")


if __name__ == "__main__":
    build()
