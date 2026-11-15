"""Shared stylized builder for the SOP item roster.

Models are chunky, bevelled and flat-shaded. Two or three colours plus one
emissive accent. An inverted hull (solidify, flipped normals, black) is joined
into the mesh because Roblox has no outline shader. While mesh ids are empty,
the game uses a Highlight instead (see ItemAssets.lua).

Units: 1 Blender unit = 1 Roblox stud. Grip is the world origin. Blender is
Z-up; the FBX export sets Y-up so the grip stays in the hand.
"""
from __future__ import annotations

import math
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
EXPORT = ROOT / "export"
PREVIEW = ROOT / "previews"

# Hard-edge bevel. One segment keeps the tri count inside a Roblox tool budget.
BEVEL = 0.028
BEVEL_SEGS = 1


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0


def _link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _material(name, rgb, emit=0.0, roughness=0.45):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    r, g, b = rgb
    color = (r, g, b, 1.0)
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    spec = bsdf.inputs.get("Specular IOR Level") or bsdf.inputs.get("Specular")
    if spec is not None:
        spec.default_value = 0.2
    if emit > 0:
        emission = bsdf.inputs.get("Emission Color") or bsdf.inputs.get("Emission")
        if emission is not None:
            emission.default_value = color
        strength = bsdf.inputs.get("Emission Strength")
        if strength is not None:
            # Standard view clips strong emission to white. Keep the accent colour.
            strength.default_value = min(emit, 1.6)
    return mat


def _paint(obj, rgb):
    mesh = obj.data
    if "Col" not in mesh.color_attributes:
        mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    layer = mesh.color_attributes["Col"]
    for item in layer.data:
        item.color = (rgb[0], rgb[1], rgb[2], 1.0)


def _bevel(obj):
    dims = obj.dimensions
    smallest = min(dims.x, dims.y, dims.z)
    if smallest < 0.09:
        return
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = min(BEVEL, smallest * 0.22)
    mod.segments = BEVEL_SEGS
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(40)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)


def _shade_flat(obj):
    for poly in obj.data.polygons:
        poly.use_smooth = False


def _finish_piece(obj, rgb, emit):
    _bevel(obj)
    _shade_flat(obj)
    _paint(obj, rgb)
    mat = _material(obj.name, rgb, emit)
    obj.data.materials.append(mat)
    return obj


def box(name, loc, size, rgb, emit=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return _finish_piece(obj, rgb, emit)


def cyl(name, loc, radius, depth, rgb, rot=(0, 0, 0), emit=0.0, verts=12):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot
    )
    obj = bpy.context.active_object
    obj.name = name
    return _finish_piece(obj, rgb, emit)


def ball(name, loc, radius, rgb, emit=0.0, segs=12, rings=8):
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=segs, ring_count=rings, radius=radius, location=loc
    )
    obj = bpy.context.active_object
    obj.name = name
    return _finish_piece(obj, rgb, emit)


def cone(name, loc, r1, r2, depth, rgb, rot=(0, 0, 0), emit=0.0, verts=10):
    bpy.ops.mesh.primitive_cone_add(
        vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot
    )
    obj = bpy.context.active_object
    obj.name = name
    return _finish_piece(obj, rgb, emit)


def torus(name, loc, major, minor, rgb, rot=(0, 0, 0), emit=0.0):
    bpy.ops.mesh.primitive_torus_add(
        major_segments=14,
        minor_segments=6,
        major_radius=major,
        minor_radius=minor,
        location=loc,
        rotation=rot,
    )
    obj = bpy.context.active_object
    obj.name = name
    # A torus is already rounded. Skip the bevel so the ring stays under the tri budget.
    _shade_flat(obj)
    _paint(obj, rgb)
    obj.data.materials.append(_material(name, rgb, emit))
    return obj


def _meshes():
    return [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.startswith("Preview")]


def _inflate_flip(obj, amount):
    """Push vertices out along their normals, then flip them. One shell, no inner wall."""
    import bmesh

    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.normal_update()
    for vert in bm.verts:
        vert.co += vert.normal * amount
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()


def add_outline():
    """Duplicate every solid piece as a slightly larger black shell with inward normals.

    Roblox MeshParts cull backfaces, so the shell only reads as a silhouette outline.
    The preview material culls backfaces the same way.
    """
    sources = [src for src in _meshes() if not src.name.endswith("_Hull")]
    hulls = []
    black = (0.015, 0.015, 0.018)
    for src in sources:
        bpy.ops.object.select_all(action="DESELECT")
        src.select_set(True)
        bpy.context.view_layer.objects.active = src
        bpy.ops.object.duplicate()
        hull = bpy.context.active_object
        hull.name = src.name + "_Hull"
        _inflate_flip(hull, 0.014)
        _paint(hull, black)
        hull.data.materials.clear()
        hull.data.materials.append(_material(hull.name, black, 0, roughness=0.9))
        hull.visible_shadow = False
        hulls.append(hull)
    return hulls


def join_named(name):
    meshes = _meshes()
    if not meshes:
        raise RuntimeError("no mesh to join")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    obj.location = (0, 0, 0)
    return obj


def tri_count(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def _look_at(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def _item_bounds():
    pts = []
    for obj in _meshes():
        for corner in obj.bound_box:
            pts.append(obj.matrix_world @ Vector(corner))
    if not pts:
        return Vector((0, 0, 0.5)), 0.6
    center = sum(pts, Vector()) / len(pts)
    radius = max((point - center).length for point in pts)
    return center, max(radius, 0.3)


def _preview_rig():
    center, radius = _item_bounds()
    world = bpy.data.worlds.new("Studio")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.58, 0.7, 0.82, 1)
    bg.inputs["Strength"].default_value = 0.55

    bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 0, -0.02))
    floor = bpy.context.active_object
    floor.name = "PreviewFloor"
    floor.data.materials.append(_material("Floor", (0.46, 0.56, 0.66), 0, roughness=0.85))

    direction = Vector((0.9, -1.05, 0.62)).normalized()
    distance = radius * 3.15

    key = bpy.data.lights.new("Key", "AREA")
    key.energy = 160
    key.size = radius * 3.5
    key_obj = bpy.data.objects.new("Key", key)
    _link(key_obj)
    key_obj.location = center + Vector((1.4, -1.1, 1.8)).normalized() * distance
    _look_at(key_obj, center)

    fill = bpy.data.lights.new("Fill", "AREA")
    fill.energy = 70
    fill.size = radius * 4
    fill.color = (0.75, 0.85, 1.0)
    fill_obj = bpy.data.objects.new("Fill", fill)
    _link(fill_obj)
    fill_obj.location = center + Vector((-1.3, -0.4, 0.7)).normalized() * distance
    _look_at(fill_obj, center)

    rim = bpy.data.lights.new("Rim", "AREA")
    rim.energy = 40
    rim.size = radius * 2
    rim.color = (1.0, 0.9, 0.75)
    rim_obj = bpy.data.objects.new("Rim", rim)
    _link(rim_obj)
    rim_obj.location = center + Vector((-0.4, 1.4, 0.9)).normalized() * distance
    _look_at(rim_obj, center)

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.lens = 50
    cam_data.clip_start = 0.01
    cam_data.clip_end = 200
    cam = bpy.data.objects.new("Cam", cam_data)
    _link(cam)
    cam.location = center + direction * distance
    _look_at(cam, center + Vector((0, 0, radius * 0.05)))
    bpy.context.scene.camera = cam


def render_preview(path):
    _preview_rig()
    scene = bpy.context.scene
    scene.render.resolution_x = 640
    scene.render.resolution_y = 640
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0
    engine = "BLENDER_EEVEE"
    try:
        scene.render.engine = engine
    except TypeError:
        scene.render.engine = "BLENDER_EEVEE_NEXT"
    if hasattr(scene, "eevee"):
        scene.eevee.taa_render_samples = 8
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    floor = bpy.data.objects.get("PreviewFloor")
    if floor:
        bpy.data.objects.remove(floor, do_unlink=True)


def export_fbx(path):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in _meshes():
        obj.select_set(True)
    bpy.ops.export_scene.fbx(
        filepath=str(path),
        use_selection=True,
        apply_scale_options="FBX_SCALE_ALL",
        object_types={"MESH"},
        mesh_smooth_type="FACE",
        use_mesh_modifiers=True,
        colors_type="SRGB",
        add_leaf_bones=False,
        bake_anim=False,
        axis_forward="-Z",
        axis_up="Y",
    )


def publish(name, stem):
    """Outline, join, render a 3/4 preview, export FBX. Returns the tri count."""
    add_outline()
    obj = join_named(name)
    count = tri_count(obj)
    if count > 4000:
        print(f"WARN {name} tris {count} over 4000")
    else:
        print(f"{name} tris {count}")
    render_preview(PREVIEW / f"{stem}.png")
    export_fbx(EXPORT / f"{stem}.fbx")
    return count
