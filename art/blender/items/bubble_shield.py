"""Bubble Shield. Translucent dome, hex pattern, glowing core, emitter handle."""
import math
import sys
from pathlib import Path

import bmesh
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

CYAN = (0.2, 0.75, 1.0)
GOLD = (0.9, 0.66, 0.16)
NAVY = (0.04, 0.06, 0.1)
WHITE = (0.85, 0.97, 1.0)


def build():
    style.reset_scene()
    style.ball(
        "Dome",
        (0, 0.0, 0.5),
        0.36,
        CYAN,
        emit=0.35,
        segs=40,
        rings=24,
        roughness=0.04,
        transmission=0.92,
    )
    dome = bpy.data.objects["Dome"]
    bm = bmesh.new()
    bm.from_mesh(dome.data)
    bm.faces.ensure_lookup_table()
    zs = [face.calc_center_median().z for face in bm.faces]
    mid = (min(zs) + max(zs)) * 0.5
    low = [face for face in bm.faces if face.calc_center_median().z < mid]
    bmesh.ops.delete(bm, geom=low, context="FACES")
    bm.to_mesh(dome.data)
    bm.free()
    dome.data.update()
    style.torus("Rim", (0, 0.0, 0.48), 0.36, 0.028, GOLD, metal=0.85, roughness=0.2)
    style.ball("Core", (0, -0.02, 0.48), 0.1, WHITE, emit=9, segs=10, rings=6, roughness=0.15)
    style.box("Base", (0, 0.06, 0.12), (0.28, 0.22, 0.16), NAVY, metal=0.55, roughness=0.32)
    style.box("Grip", (0, 0.16, 0.16), (0.1, 0.1, 0.28), NAVY, metal=0.4, roughness=0.45)
    style.cyl("Handle", (0, 0.22, 0.32), 0.035, 0.2, GOLD, rot=(1.5708, 0, 0), metal=0.8, roughness=0.22, verts=8)
    style.cone("Emitter", (0, -0.08, 0.16), 0.06, 0.02, 0.08, CYAN, rot=(1.5708, 0, 0), emit=6, verts=6)
    hexes = (
        (0, -0.38, 0.55),
        (0.12, -0.34, 0.68),
        (-0.12, -0.34, 0.68),
        (0.12, -0.34, 0.42),
        (-0.12, -0.34, 0.42),
        (0, -0.3, 0.78),
        (0, -0.3, 0.34),
    )
    for i, loc in enumerate(hexes):
        style.cyl(f"Hex{i}", loc, 0.07, 0.025, (0.05, 0.35, 0.7), rot=(1.5708, 0, 0), emit=6, verts=6, roughness=0.1, bevel=False)
    for i in range(6):
        a = i / 6 * math.pi * 2
        style.cyl(
            f"Rivet{i}",
            (math.cos(a) * 0.28, math.sin(a) * 0.06, 0.38),
            0.025,
            0.03,
            GOLD,
            metal=0.75,
            roughness=0.22,
            verts=6,
            bevel=False,
        )
    return style.publish("BubbleShield", "bubble-shield")


if __name__ == "__main__":
    build()
