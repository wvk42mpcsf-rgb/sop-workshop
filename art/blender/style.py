"""Shared stylized builder for the SOP item roster.

Chunky bevelled hard-surface. Deep metal or navy bases, one vivid colour, and
one emissive accent. No outline hull. Glass and crystal use transmission.

Units: 1 Blender unit = 1 Roblox stud. Grip is the world origin. Blender is
Z-up; the FBX export sets Y-up so the grip stays in the hand.
"""
from __future__ import annotations

import math
import random
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
EXPORT = ROOT / "export"
PREVIEW = ROOT / "previews"

# Smooth chamfer. Two segments on small parts, three on the big forms. Angle-limited.
BEVEL = 0.028
BEVEL_SEGS = 2


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0


def _link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _material(name, rgb, emit=0.0, roughness=0.42, metal=0.0, transmission=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = transmission <= 0
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    color = (rgb[0], rgb[1], rgb[2], 1.0)
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    metallic = bsdf.inputs.get("Metallic")
    if metallic is not None:
        metallic.default_value = metal
    spec = bsdf.inputs.get("Specular IOR Level") or bsdf.inputs.get("Specular")
    if spec is not None:
        spec.default_value = 0.7 if metal > 0.2 else (0.5 if transmission > 0 else 0.3)
    if transmission > 0:
        trans = bsdf.inputs.get("Transmission Weight")
        if trans is not None:
            trans.default_value = transmission
        ior = bsdf.inputs.get("IOR")
        if ior is not None:
            ior.default_value = 1.45
        mat.use_raytrace_refraction = True
        mat.surface_render_method = "BLENDED"
        mat.refraction_depth = 0.5
    if emit > 0:
        emission = bsdf.inputs.get("Emission Color") or bsdf.inputs.get("Emission")
        if emission is not None:
            emission.default_value = color
        strength = bsdf.inputs.get("Emission Strength")
        if strength is not None:
            strength.default_value = emit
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
    if smallest < 0.03:
        return False
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = min(BEVEL, smallest * 0.14)
    mod.segments = 3 if smallest > 0.22 else BEVEL_SEGS
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(32)
    mod.harden_normals = True
    mod.miter_outer = "MITER_ARC"
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)
    return True


def _shade_smooth(obj):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    wn = obj.modifiers.new("WN", "WEIGHTED_NORMAL")
    wn.keep_sharp = True
    wn.weight = 50
    wn.thresh = math.radians(45)
    bpy.ops.object.modifier_apply(modifier=wn.name)
    obj.select_set(False)


def _taper_z(obj, amount):
    mesh = obj.data
    zs = [v.co.z for v in mesh.vertices]
    z0, z1 = min(zs), max(zs)
    span = z1 - z0
    if span < 1e-6:
        return
    for vert in mesh.vertices:
        t = (vert.co.z - z0) / span
        scale = 1.0 - amount * t
        vert.co.x *= scale
        vert.co.y *= scale
    mesh.update()


def _finish_piece(obj, rgb, emit, roughness=0.42, metal=0.0, bevel=True, transmission=0.0):
    if bevel:
        _bevel(obj)
    _shade_smooth(obj)
    _paint(obj, rgb)
    mat = _material(obj.name, rgb, emit, roughness, metal, transmission)
    obj.data.materials.append(mat)
    return obj


def box(name, loc, size, rgb, rot=(0, 0, 0), emit=0.0, roughness=0.48, metal=0.0, taper=0.0, transmission=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0))
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if taper:
        _taper_z(obj, taper)
    obj.rotation_euler = rot
    obj.location = loc
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(rotation=True)
    return _finish_piece(obj, rgb, emit, roughness, metal, transmission=transmission)


def cyl(name, loc, radius, depth, rgb, rot=(0, 0, 0), emit=0.0, verts=10, roughness=0.4, metal=0.0, bevel=True, transmission=0.0):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot
    )
    obj = bpy.context.active_object
    obj.name = name
    return _finish_piece(obj, rgb, emit, roughness, metal, bevel=bevel, transmission=transmission)


def ball(name, loc, radius, rgb, emit=0.0, segs=12, rings=8, roughness=0.4, metal=0.0, scale=(1, 1, 1), transmission=0.0):
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=segs, ring_count=rings, radius=radius, location=loc
    )
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(scale=True)
    return _finish_piece(obj, rgb, emit, roughness, metal, bevel=False, transmission=transmission)


def cord(name, z0, z1, radius, turns, rgb, depth=0.018, emit=0.0, roughness=0.45, metal=0.0):
    """One bevelled spiral cord. This is the wrap, not a scatter of bars."""
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = depth
    curve.bevel_resolution = 2
    spline = curve.splines.new("POLY")
    steps = max(12, int(turns * 18))
    spline.points.add(steps)
    for i in range(steps + 1):
        t = i / steps
        ang = t * turns * math.pi * 2
        z = z0 + (z1 - z0) * t
        spline.points[i].co = (math.cos(ang) * radius, math.sin(ang) * radius, z, 1)
    obj = bpy.data.objects.new(name, curve)
    _link(obj)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    _shade_smooth(obj)
    _paint(obj, rgb)
    obj.data.materials.append(_material(name, rgb, emit, roughness, metal))
    return obj


def helix(prefix, z0, z1, radius, turns, rgb, emit=0.0, thickness=0.04, roughness=0.5, metal=0.0):
    """Overlapping bars lying on a cylinder so a wrap reads as one cord."""
    count = max(6, int(turns * 6))
    for i in range(count):
        t = i / max(count - 1, 1)
        ang = t * turns * math.pi * 2
        z = z0 + (z1 - z0) * t
        length = max(0.12, (z1 - z0) / count * 2.4)
        box(
            f"{prefix}{i}",
            (math.cos(ang) * radius, math.sin(ang) * radius, z),
            (length, thickness, thickness * 0.65),
            rgb,
            rot=(turns * 0.15, 0, ang + math.pi / 2),
            emit=emit,
            roughness=roughness,
            metal=metal,
        )


def rock(name, loc, radius, rgb, roughness=0.72):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    return _finish_piece(obj, rgb, 0.0, roughness, 0.0, bevel=False)


def jagged(name, loc, radius, rgb, roughness=0.86, seed=1, subdiv=2):
    """Ico rock with pushed vertices so the silhouette is broken, not a smooth ball."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=radius, location=(0, 0, 0))
    obj = bpy.context.active_object
    obj.name = name
    rng = random.Random(seed)
    for vert in obj.data.vertices:
        direction = vert.co.normalized()
        vert.co = direction * radius * (0.58 + rng.random() * 0.75)
    obj.data.update()
    obj.location = loc
    return _finish_piece(obj, rgb, 0.0, roughness, 0.08, bevel=False)


def strip(name, pts, width, thickness, rgb, emit=0.0, roughness=0.45, metal=0.0):
    """Flat ribbon following a polyline. Used for peels and labels."""
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.resolution_u = 3
    curve.use_fill_caps = True
    spline = curve.splines.new("POLY")
    spline.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        spline.points[i].co = (p[0], p[1], p[2], 1)
    profile = bpy.data.curves.new(name + "Prof", "CURVE")
    profile.dimensions = "2D"
    loop = profile.splines.new("POLY")
    loop.points.add(3)
    hw, hh = width * 0.5, thickness * 0.5
    for i, co in enumerate(((-hw, -hh, 0, 1), (hw, -hh, 0, 1), (hw, hh, 0, 1), (-hw, hh, 0, 1))):
        loop.points[i].co = co
    loop.use_cyclic_u = True
    prof = bpy.data.objects.new("Preview" + name, profile)
    _link(prof)
    obj = bpy.data.objects.new(name, curve)
    _link(obj)
    curve.bevel_object = prof
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    bpy.data.objects.remove(prof, do_unlink=True)
    _shade_smooth(obj)
    _paint(obj, rgb)
    obj.data.materials.append(_material(name, rgb, emit, roughness, metal))
    return obj


def cone(name, loc, r1, r2, depth, rgb, rot=(0, 0, 0), emit=0.0, verts=8, roughness=0.35, metal=0.0, transmission=0.0):
    bpy.ops.mesh.primitive_cone_add(
        vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot
    )
    obj = bpy.context.active_object
    obj.name = name
    return _finish_piece(obj, rgb, emit, roughness, metal, bevel=False, transmission=transmission)


def torus(name, loc, major, minor, rgb, rot=(0, 0, 0), emit=0.0, roughness=0.28, metal=0.7):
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
    _shade_smooth(obj)
    _paint(obj, rgb)
    metal_v = 0.0 if emit > 1.5 else metal
    obj.data.materials.append(_material(name, rgb, emit, roughness, metal_v))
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


def _gradient_world():
    world = bpy.data.worlds.new("Studio")
    bpy.context.scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes.get("Background")
    coord = nt.nodes.new("ShaderNodeTexCoord")
    grad = nt.nodes.new("ShaderNodeTexGradient")
    grad.gradient_type = "LINEAR"
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.05
    ramp.color_ramp.elements[0].color = (0.015, 0.03, 0.07, 1)
    ramp.color_ramp.elements[1].position = 0.95
    ramp.color_ramp.elements[1].color = (0.05, 0.1, 0.22, 1)
    nt.links.new(coord.outputs["Window"], grad.inputs["Vector"])
    nt.links.new(grad.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 1.0


def _freestyle():
    scene = bpy.context.scene
    scene.render.use_freestyle = True
    scene.render.line_thickness_mode = "ABSOLUTE"
    fs = bpy.context.view_layer.freestyle_settings
    fs.crease_angle = math.radians(80)
    if not fs.linesets:
        fs.linesets.new("Ink")
    for lineset in fs.linesets:
        lineset.select_silhouette = True
        lineset.select_crease = True
        lineset.select_border = True
        for flag, value in (
            ("select_edge_mark", False),
            ("select_contour", False),
            ("select_external_contour", True),
            ("select_material_boundary", False),
            ("select_suggestive_contour", False),
            ("select_ridge_valley", False),
        ):
            if hasattr(lineset, flag):
                setattr(lineset, flag, value)
        ink = lineset.linestyle
        if ink is None:
            ink = bpy.data.linestyles.new(lineset.name + "Style")
            lineset.linestyle = ink
        ink.color = (0.01, 0.01, 0.012)
        ink.thickness = 2.4
        ink.alpha = 1.0


def _preview_rig():
    center, radius = _item_bounds()
    _gradient_world()

    bpy.ops.mesh.primitive_plane_add(size=16, location=(0, 0, -0.04))
    floor = bpy.context.active_object
    floor.name = "PreviewFloor"
    floor.data.materials.append(_material("Floor", (0.02, 0.03, 0.055), 0, roughness=0.92))

    direction = Vector((1.05, -0.92, 0.48)).normalized()
    distance = radius * 3.05

    key = bpy.data.lights.new("Key", "AREA")
    key.energy = 70
    key.size = radius * 2.2
    key.color = (1.0, 0.96, 0.9)
    key_obj = bpy.data.objects.new("Key", key)
    _link(key_obj)
    key_obj.location = center + Vector((1.2, -1.3, 1.7)).normalized() * distance
    _look_at(key_obj, center)

    fill = bpy.data.lights.new("Fill", "AREA")
    fill.energy = 14
    fill.size = radius * 4
    fill.color = (0.7, 0.78, 1.0)
    fill_obj = bpy.data.objects.new("Fill", fill)
    _link(fill_obj)
    fill_obj.location = center + Vector((-1.2, -0.2, 0.5)).normalized() * distance
    _look_at(fill_obj, center)

    rim = bpy.data.lights.new("Rim", "AREA")
    rim.energy = 26
    rim.size = radius * 1.6
    rim.color = (1.0, 0.92, 0.8)
    rim_obj = bpy.data.objects.new("Rim", rim)
    _link(rim_obj)
    rim_obj.location = center + Vector((-0.3, 1.5, 0.8)).normalized() * distance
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
        scene.eevee.taa_render_samples = 24
        scene.eevee.use_bloom = True
        scene.eevee.bloom_threshold = 0.85
        scene.eevee.bloom_knee = 0.4
        scene.eevee.bloom_radius = 5.0
        scene.eevee.bloom_intensity = 0.12
        scene.eevee.bloom_clamp = 0
        scene.eevee.use_raytracing = True
    scene.use_nodes = True
    tree = scene.node_tree
    tree.nodes.clear()
    layers = tree.nodes.new("CompositorNodeRLayers")
    glare = tree.nodes.new("CompositorNodeGlare")
    glare.glare_type = "FOG_GLOW"
    glare.quality = "HIGH"
    glare.threshold = 0.9
    glare.size = 6
    glare.mix = -0.35
    out = tree.nodes.new("CompositorNodeComposite")
    tree.links.new(layers.outputs["Image"], glare.inputs["Image"])
    tree.links.new(glare.outputs["Image"], out.inputs["Image"])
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
        mesh_smooth_type="OFF",
        use_mesh_modifiers=True,
        colors_type="SRGB",
        add_leaf_bones=False,
        bake_anim=False,
        axis_forward="-Z",
        axis_up="Y",
    )


def publish(name, stem):
    """Render on the dark backdrop, then export the smooth mesh. No outline hull."""
    meshes = _meshes()
    names = [obj.name for obj in meshes]
    print(f"{name} parts {len(meshes)}")
    print("PARTS " + ", ".join(names))
    render_preview(PREVIEW / f"{stem}.png")
    obj = join_named(name)
    count = tri_count(obj)
    flag = "OK"
    if count > 5200 or count < 1800:
        flag = "WARN"
    print(f"{flag} {name} tris {count}")
    export_fbx(EXPORT / f"{stem}.fbx")
    return count
