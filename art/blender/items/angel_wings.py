"""Angel Wings. A pair of layered feathers on one clasp. No floating ring."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

WHITE = (0.93, 0.94, 0.97)
CREAM = (0.98, 0.9, 0.7)
GOLD = (0.95, 0.68, 0.08)
DARK = (0.08, 0.06, 0.04)


def build():
    style.reset_scene()
    style.box("Clasp", (0, 0, 0.42), (0.18, 0.12, 0.32), GOLD, metal=0.75, roughness=0.28)
    style.cone("Gem", (0, -0.08, 0.55), 0.07, 0.014, 0.12, GOLD, rot=(1.5708, 0, 0), emit=8, verts=4)
    style.torus("Halo", (0, 0, 0.95), 0.16, 0.012, GOLD, rot=(1.5708, 0.2, 0), emit=4, metal=0.8, roughness=0.18)
    style.box("Grip", (0, 0.02, 0.14), (0.1, 0.1, 0.22), DARK)
    # Long axis is local Z. A Y rotation swings each feather out while the root stays at the clasp.
    layers = (
        (0.7, 0.55, 0.55),
        (0.85, 0.3, 0.7),
        (0.5, 0.8, 0.42),
        (0.95, 0.12, 0.82),
        (0.6, 1.0, 0.35),
    )
    for i, (length, yaw, z) in enumerate(layers):
        for sign, side in ((-1, "L"), (1, "R")):
            style.box(
                f"Feather{i}{side}",
                (sign * (0.12 + length * 0.28), 0.0, z),
                (0.1, 0.14, length),
                WHITE if i % 2 == 0 else CREAM,
                rot=(0.12, sign * yaw, 0),
                taper=0.72,
                roughness=0.4,
            )
    style.box("TrimL", (-0.28, 0, 0.95), (0.05, 0.06, 0.55), GOLD, rot=(0, -0.25, 0), metal=0.65, taper=0.6)
    style.box("TrimR", (0.28, 0, 0.95), (0.05, 0.06, 0.55), GOLD, rot=(0, 0.25, 0), metal=0.65, taper=0.6)
    for i, z in enumerate((0.38, 0.55, 0.72)):
        for sign, side in ((-1, "L"), (1, "R")):
            style.box(
                f"Pin{i}{side}",
                (sign * 0.1, -0.04, z),
                (0.12, 0.04, 0.14),
                GOLD,
                metal=0.6,
            )
    return style.publish("AngelWings", "angel-wings")


if __name__ == "__main__":
    build()
