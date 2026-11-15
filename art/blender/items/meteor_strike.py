"""Meteor Strike. Jagged dark rock, orange lava seams, small flame spikes."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

ROCK = (0.07, 0.05, 0.055)
CHAR = (0.03, 0.025, 0.03)
LAVA = (1.0, 0.32, 0.02)


def build():
    style.reset_scene()
    style.jagged("Core", (0, 0, 0.48), 0.36, ROCK, seed=4, subdiv=4)
    style.jagged("Chunk", (-0.1, 0.08, 0.4), 0.18, CHAR, seed=2, subdiv=3)
    style.jagged("Crust", (0.04, -0.08, 0.55), 0.2, CHAR, seed=9, subdiv=3)
    seams = (
        ((0.0, -0.34, 0.5), (0.045, 0.04, 0.42), (0.2, 0.15, 0.5)),
        ((0.18, -0.28, 0.46), (0.32, 0.04, 0.04), (0.1, 0.4, 0.3)),
        ((-0.16, -0.26, 0.58), (0.04, 0.04, 0.3), (0.5, 0.2, -0.2)),
        ((0.08, -0.32, 0.3), (0.26, 0.04, 0.04), (0.0, 0.3, 0.8)),
        ((-0.06, -0.22, 0.68), (0.04, 0.04, 0.22), (0.4, 0.2, 0.2)),
        ((0.14, -0.2, 0.34), (0.22, 0.04, 0.04), (0.2, 0.5, -0.3)),
    )
    for i, (loc, size, rot) in enumerate(seams):
        style.box(f"Seam{i}", loc, size, LAVA, rot=rot, emit=8, roughness=0.3)
    for i in range(8):
        ang = i / 8 * math.pi * 2
        lift = 0.12 if i % 2 == 0 else -0.02
        style.cone(
            f"Flame{i}",
            (math.cos(ang) * 0.42, math.sin(ang) * 0.42 - 0.08, 0.5 + lift),
            0.06,
            0.01,
            0.22,
            LAVA,
            rot=(0.9 * math.cos(ang), 0.9 * math.sin(ang), ang),
            emit=8,
            verts=5,
        )
    style.ball("Heart", (0, -0.16, 0.48), 0.07, LAVA, emit=10, segs=10, rings=6, roughness=0.2)
    for i, z in enumerate((0.38, 0.5, 0.62)):
        style.box(f"Crack{i}", (0.02 * (i - 1), -0.3, z), (0.22, 0.03, 0.035), LAVA, emit=8, rot=(0.2, 0, 0.4 * i))
    style.cone("Spike", (0.22, -0.18, 0.62), 0.04, 0.008, 0.14, LAVA, emit=7, verts=4, rot=(0.6, 0.3, 0.4))
    return style.publish("MeteorStrike", "meteor-strike")


if __name__ == "__main__":
    build()
