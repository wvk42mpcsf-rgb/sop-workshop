"""Banana Peel. One curved fruit, stem, and three skins curled back."""
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

YELLOW = (1.0, 0.78, 0.02)
PALE = (0.98, 0.94, 0.62)
BROWN = (0.36, 0.16, 0.04)
DARK = (0.2, 0.09, 0.03)


def _curve(name, points, radii, rgb, depth=0.1, roughness=0.4, bevel=None):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.resolution_u = 16
    curve.bevel_resolution = 5
    curve.use_fill_caps = True
    if bevel is None:
        curve.bevel_depth = depth
    else:
        curve.bevel_object = bevel
    spline = curve.splines.new("BEZIER")
    spline.bezier_points.add(len(points) - 1)
    for i, point in enumerate(points):
        knot = spline.bezier_points[i]
        knot.co = point
        knot.radius = radii[i]
        knot.handle_left_type = "AUTO"
        knot.handle_right_type = "AUTO"
    obj = bpy.data.objects.new(name, curve)
    bpy.context.scene.collection.objects.link(obj)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    return style._finish_piece(obj, rgb, 0.0, roughness, 0.0, bevel=False)


def _ribbon(name):
    curve = bpy.data.curves.new(name + "Prof", "CURVE")
    curve.dimensions = "2D"
    spline = curve.splines.new("POLY")
    spline.points.add(3)
    for i, co in enumerate(((-0.07, -0.012, 0, 1), (0.07, -0.012, 0, 1), (0.07, 0.012, 0, 1), (-0.07, 0.012, 0, 1))):
        spline.points[i].co = co
    spline.use_cyclic_u = True
    obj = bpy.data.objects.new("Preview" + name, curve)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def build():
    style.reset_scene()
    # Crescent in the plane the camera sees, thick in the middle, pointed at the ends.
    _curve(
        "Fruit",
        ((0.0, -0.42, 0.16), (0.02, -0.05, 0.34), (0.0, 0.36, 0.14)),
        (0.35, 1.15, 0.4),
        YELLOW,
        depth=0.13,
    )
    style.ball("Crown", (0, -0.46, 0.2), 0.05, BROWN, segs=8, rings=5, roughness=0.75)
    style.cyl("Stem", (0.02, -0.52, 0.3), 0.02, 0.16, BROWN, rot=(1.05, 0, 0.2), roughness=0.7, verts=8)
    skins = (
        ("L", ((0.0, -0.28, 0.22), (-0.22, -0.08, 0.1), (-0.38, 0.16, 0.04))),
        ("R", ((0.0, -0.28, 0.22), (0.22, -0.08, 0.1), (0.38, 0.16, 0.04))),
        ("F", ((0.0, -0.28, 0.22), (0.0, -0.05, 0.08), (0.02, 0.22, 0.035))),
    )
    for name, points in skins:
        ribbon = _ribbon(name)
        _curve(f"Skin{name}", points, (0.7, 1.0, 0.45), YELLOW, roughness=0.42, bevel=ribbon)
        _curve(
            f"Inner{name}",
            [(p[0] * 0.92, p[1] * 0.92, p[2] + 0.02) for p in points],
            (0.45, 0.7, 0.3),
            PALE,
            roughness=0.28,
            bevel=ribbon,
        )
    for name, loc in (("L", (-0.06, -0.16, 0.36)), ("R", (0.07, 0.02, 0.4)), ("F", (0.0, 0.2, 0.26))):
        style.box(f"Tip{name}", loc, (0.05, 0.04, 0.035), BROWN, roughness=0.75)
    for i, y in enumerate((-0.22, -0.05, 0.12, 0.26)):
        style.box(f"Ridge{i}", (0.0, y, 0.3 - abs(y) * 0.15), (0.03, 0.08, 0.04), (0.85, 0.6, 0.02), roughness=0.45)
    style.box("Spot", (0.04, -0.08, 0.4), (0.04, 0.035, 0.05), DARK, roughness=0.8)
    style.box("SpotB", (-0.03, 0.12, 0.28), (0.035, 0.03, 0.045), DARK, roughness=0.8)
    style.box("SpotC", (0.02, 0.22, 0.2), (0.03, 0.03, 0.04), DARK, roughness=0.8)
    style.cone("Gem", (0, 0.0, 0.4), 0.016, 0.004, 0.03, (1, 0.9, 0.3), rot=(1.5708, 0, 0), emit=6, verts=4)
    return style.publish("BananaPeel", "banana-peel")


if __name__ == "__main__":
    build()
