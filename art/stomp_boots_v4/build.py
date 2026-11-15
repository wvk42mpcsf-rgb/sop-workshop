"""Stomp Boots v4. One quad mesh, modelled with lofted rings, then creased and subdivided.

Seraph v347 (blender/seraph/v347-princess/) is the scale and palette reference.
Those files have no .blend and no textures in the repo. The avatar in the
scale renders is rebuilt from the proportions and colours written in build.py
and IMPORT.md. It is a reference, not a claimed final asset.
"""
import math
import os
import sys

import bmesh
import bpy
import mathutils
import numpy as np

OUT = os.path.dirname(os.path.abspath(__file__))
ART = OUT

# Right boot, centred on the Seraph right ankle (x=0.5, y=0.02).
# One tube of rings: open rolled cuff, shaft, heel, vamp, closed toe.
N = 16
CX = 0.5

# front_y, front_z, back_y, back_z, half_width, sole_flatten, sole_z, role
STATIONS = [
    (0.34, 0.80, -0.30, 0.80, 0.42, 0.0, 0.80, "cuff"),
    (0.46, 0.96, -0.42, 0.96, 0.47, 0.0, 0.96, "cuff"),
    (0.38, 0.68, -0.34, 0.68, 0.44, 0.0, 0.68, "shaft"),
    (0.42, 0.52, -0.36, 0.52, 0.46, 0.0, 0.52, "shaft"),
    (0.46, 0.38, -0.34, 0.38, 0.46, 0.0, 0.38, "shaft"),
    (0.50, 0.42, -0.50, 0.16, 0.42, 0.50, 0.04, "heel"),
    (0.54, 0.46, -0.82, 0.02, 0.40, 0.96, 0.012, "heel"),
    (0.62, 0.46, -0.52, 0.012, 0.38, 0.96, 0.012, "heel"),
    (0.72, 0.42, -0.08, 0.07, 0.36, 0.95, 0.06, "foot"),
    (0.84, 0.38, 0.28, 0.03, 0.44, 0.95, 0.016, "foot"),
    (0.96, 0.34, 0.52, 0.02, 0.46, 0.95, 0.014, "foot"),
    (1.04, 0.30, 0.70, 0.045, 0.36, 0.88, 0.03, "toe"),
    (1.10, 0.26, 0.86, 0.07, 0.26, 0.70, 0.05, "toe"),
    (1.12, 0.22, 0.98, 0.11, 0.16, 0.35, 0.08, "toe"),
]


def lerp(a, b, t):
    return a + (b - a) * t


def ring_points(front_y, front_z, back_y, back_z, half_w, flatten, sole_z):
    """Superellipse from the vamp point, through the sides, to the sole point."""
    front = (CX, front_y, front_z)
    back = (CX, back_y, back_z)
    mid = tuple((front[k] + back[k]) * 0.5 for k in range(3))
    fwd = tuple(front[k] - mid[k] for k in range(3))
    fl = math.sqrt(sum(v * v for v in fwd)) or 1e-8
    fwd_n = tuple(v / fl for v in fwd)
    side = (1.0, 0.0, 0.0)
    dot = sum(side[k] * fwd_n[k] for k in range(3))
    side = tuple(side[k] - fwd_n[k] * dot for k in range(3))
    sl = math.sqrt(sum(v * v for v in side)) or 1e-8
    side = tuple(v / sl * half_w for v in side)
    pts = []
    for i in range(N):
        ang = 2 * math.pi * i / N
        c = math.cos(ang)
        s = math.sin(ang)
        e = 0.84
        cu = math.copysign(abs(c) ** e, c)
        su = math.copysign(abs(s) ** e, s)
        p = [mid[k] + fwd[k] * cu + side[k] * su for k in range(3)]
        sole_w = max(-c, 0.0) ** 0.45
        p[2] = p[2] + (sole_z - p[2]) * flatten * sole_w
        pts.append(tuple(p))
    return pts


def _ang(i):
    return 2 * math.pi * ((i + 0.5) % N) / N


def face_material(r, i, center):
    """0 ivory, 1 gold, 2 rubber, 3 stomp plate."""
    role0 = STATIONS[r][7]
    role1 = STATIONS[r + 1][7]
    ang = _ang(i)
    from_back = abs(ang - math.pi)
    cx, cy, cz = center
    on_sole = from_back < 0.52 * math.pi and max(STATIONS[r][5], STATIONS[r + 1][5]) > 0.5
    if on_sole and role0 in ("foot", "toe") and 0.18 < cy < 0.78 and abs(cx - CX) < 0.22:
        return 3
    if on_sole and role0 == "heel" and abs(cx - CX) < 0.11 and cy < -0.30:
        return 3
    if on_sole and role0 == "heel":
        return 1
    if on_sole:
        return 2
    if 0.48 * math.pi < from_back < 0.75 * math.pi and STATIONS[r][5] > 0.5:
        return 1
    if role0 == "cuff" or role1 == "cuff":
        return 1
    if role1 == "toe" and from_back > 0.45 * math.pi:
        return 1
    if role0 == "shaft" and role1 == "shaft" and abs(ang - math.pi / 2) < 0.28 and 0.48 < cz < 0.60:
        return 3
    return 0


def build_boot_arrays():
    V = []
    rings = []
    for st in STATIONS:
        pts = ring_points(*st[:7])
        ids = []
        for p in pts:
            ids.append(len(V))
            V.append(p)
        rings.append(ids)

    # Tread lugs and an inset stomp plate. The heel ribs read as a spring.
    for r, ids in enumerate(rings):
        if STATIONS[r][5] < 0.5:
            continue
        for i, vid in enumerate(ids):
            ang = 2 * math.pi * i / N
            if abs(ang - math.pi) > 0.70 * math.pi:
                continue
            x, y, z = V[vid]
            role = STATIONS[r][7]
            plate = role == "foot" and 0.12 < y < 0.70 and abs(x - CX) < 0.24
            heel_core = role == "heel" and abs(x - CX) < 0.12
            if plate or heel_core:
                V[vid] = (x, y, max(0.004, z - 0.008))
            elif r % 2 == 0:
                V[vid] = (x, y, max(0.0, z - 0.015))

    def circ(ids):
        total = 0.0
        for i in range(N):
            a, b = V[ids[i]], V[ids[(i + 1) % N]]
            total += math.dist(a, b)
        return total

    along = [0.0]
    for r in range(1, len(rings)):
        along.append(along[-1] + math.dist(V[rings[r - 1][0]], V[rings[r][0]]))

    # One cylindrical unwrap. u is a fraction of a reference girth so the
    # checker stays rectangular; v follows the front edge in studs.
    ref = 2.6
    F, UV, MAT, creases = [], [], [], []
    for r in range(len(rings) - 1):
        for i in range(N):
            j = (i + 1) % N
            a, d = rings[r][i], rings[r + 1][i]
            c, b = rings[r + 1][j], rings[r][j]
            F.append((a, d, c, b))
            u_i = (i / N) * ref
            u_j = ref if j == 0 else (j / N) * ref
            UV.append(((u_i, along[r]), (u_i, along[r + 1]), (u_j, along[r + 1]), (u_j, along[r])))
            center = tuple(sum(V[k][axis] for k in (a, d, c, b)) / 4 for axis in range(3))
            MAT.append(face_material(r, i, center))
        if (r + 1) in (1, 6, 7):
            for i in range(N):
                creases.append((rings[r + 1][i], rings[r + 1][(i + 1) % N]))

    # Close the toe with a fan. Catmull-Clark turns the triangles into quads.
    tip = [0.0, 0.0, 0.0]
    last = rings[-1]
    for vid in last:
        for axis in range(3):
            tip[axis] += V[vid][axis]
    tip = (tip[0] / N, tip[1] / N + 0.04, tip[2] / N)
    ci = len(V)
    V.append(tip)
    v_tip = along[-1] + 0.42
    for i in range(N):
        j = (i + 1) % N
        a, b = last[i], last[j]
        F.append((b, a, ci))
        # Own island: a small disk past the cylindrical map, so the tip does not pinch it.
        def polar(ang):
            return (ref * 0.5 + 0.2 * math.sin(ang), v_tip + 0.2 * math.cos(ang))
        UV.append((polar(2 * math.pi * j / N), polar(2 * math.pi * i / N), (ref * 0.5, v_tip)))
        MAT.append(1)
    return V, F, UV, MAT, creases


def mirror_pair(V, F, UV, MAT, creases):
    n = len(V)
    V2 = list(V) + [(-x, y, z) for x, y, z in V]
    F2 = list(F)
    UV2 = list(UV)
    MAT2 = list(MAT)
    for face, uv in zip(F, UV):
        rev = (face[0] + n,) + tuple(idx + n for idx in reversed(face[1:]))
        uv_rev = (uv[0],) + tuple(reversed(uv[1:]))
        F2.append(rev)
        UV2.append(uv_rev)
    MAT2 += MAT
    creases2 = list(creases) + [(a + n, b + n) for a, b in creases]
    return V2, F2, UV2, MAT2, creases2


def pack_uvs(uvs):
    """Uniform scale into 0-1. Right boot uses the left half, left boot the right half."""
    # Split was applied by duplicating faces in order: first half right, second half left.
    n = len(uvs) // 2
    halves = (uvs[:n], uvs[n:])
    packed = [None] * len(uvs)
    for h, chunk in enumerate(halves):
        pts = [p for face in chunk for p in face]
        minx = min(p[0] for p in pts)
        miny = min(p[1] for p in pts)
        maxx = max(p[0] for p in pts)
        maxy = max(p[1] for p in pts)
        span = max(maxx - minx, maxy - miny, 1e-6)
        scale = 0.46 / span
        ox = 0.02 + h * 0.50
        oy = 0.02
        out = []
        for face in chunk:
            out.append(tuple((ox + (u - minx) * scale, oy + (v - miny) * scale) for u, v in face))
        base = 0 if h == 0 else n
        for i, face in enumerate(out):
            packed[base + i] = face
    return packed, scale


def make_mesh(V, F, UV, MAT, creases):
    UV, scale = pack_uvs(UV)
    mesh = bpy.data.meshes.new("StompBoots")
    mesh.from_pydata(V, [], [list(f) for f in F])
    mesh.update()
    uv = mesh.uv_layers.new(name="UVMap")
    for poly, face_uv in zip(mesh.polygons, UV):
        for li, pair in zip(poly.loop_indices, face_uv):
            uv.data[li].uv = pair
        poly.material_index = MAT[poly.index]
    obj = bpy.data.objects.new("StompBoots", mesh)
    bpy.context.scene.collection.objects.link(obj)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.faces.ensure_lookup_table()
    outer = max(bm.faces, key=lambda f: f.calc_center_median().x)
    if outer.normal.x < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    cl = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
    wanted = {tuple(sorted((a, b))) for a, b in creases}
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    for edge in bm.edges:
        key = tuple(sorted((edge.verts[0].index, edge.verts[1].index)))
        if key in wanted or edge.calc_face_angle(3.14) > math.radians(48):
            edge[cl] = 0.85
            edge.smooth = False
    bm.to_mesh(mesh)
    bm.free()
    for poly in mesh.polygons:
        poly.use_smooth = True
    return obj, scale


def materials():
    spec = (
        ("Ivory", (0.86, 0.82, 0.75, 1), 0.0, 0.45, 0.0),
        ("Gold", (0.96, 0.72, 0.22, 1), 0.0, 0.28, 0.85),
        ("Rubber", (0.10, 0.08, 0.07, 1), 0.0, 0.72, 0.0),
        ("StompPlate", (0.35, 0.82, 1.0, 1), 2.4, 0.18, 0.0),
    )
    made = []
    for name, col, emit, rough, metal in spec:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        mat.use_backface_culling = False
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = col
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        bsdf.inputs["Emission Color"].default_value = col
        bsdf.inputs["Emission Strength"].default_value = emit
        if emit > 0:
            bsdf.inputs["Emission Color"].default_value = (0.55, 0.9, 1.0, 1)
        made.append(mat)
    return made


def apply_subsurf(obj):
    mod = obj.modifiers.new("Subsurf", "SUBSURF")
    mod.levels = 1
    mod.render_levels = 1
    if hasattr(mod, "use_creases"):
        mod.use_creases = True
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    wn = obj.modifiers.new("WN", "WEIGHTED_NORMAL")
    wn.keep_sharp = True
    wn.weight = 60
    bpy.ops.object.modifier_apply(modifier=wn.name)


def validate(obj):
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    tris = len(bm.calc_loop_triangles())
    ngons = sum(1 for f in bm.faces if len(f.verts) > 4)
    tris_faces = sum(1 for f in bm.faces if len(f.verts) == 3)
    quads = sum(1 for f in bm.faces if len(f.verts) == 4)
    nonmanifold = 0
    boundary = 0
    for e in bm.edges:
        n = len(e.link_faces)
        if n > 2 or n == 0:
            nonmanifold += 1
        elif n == 1:
            boundary += 1
    bad_vert = 0
    for v in bm.verts:
        if not v.link_faces:
            bad_vert += 1
    # Inconsistent winding: an edge whose two faces traverse it the same way.
    flipped_edges = 0
    for e in bm.edges:
        if len(e.link_faces) != 2:
            continue
        f0, f1 = e.link_faces
        w0 = any(
            f0.verts[i] == e.verts[0] and f0.verts[(i + 1) % len(f0.verts)] == e.verts[1]
            for i in range(len(f0.verts))
        )
        w1 = any(
            f1.verts[i] == e.verts[0] and f1.verts[(i + 1) % len(f1.verts)] == e.verts[1]
            for i in range(len(f1.verts))
        )
        if w0 == w1:
            flipped_edges += 1
    uv = mesh.uv_layers.active
    overlaps = uv_overlaps(mesh, uv)
    density = texel_density(mesh, uv, 1024)
    co = np.array([v.co for v in mesh.vertices])
    bm.free()
    report = {
        "tris": tris,
        "quads": quads,
        "tri_faces": tris_faces,
        "ngons": ngons,
        "nonmanifold_edges": nonmanifold,
        "boundary_edges": boundary,
        "loose_verts": bad_vert,
        "inconsistent_normal_edges": flipped_edges,
        "uv_overlaps": overlaps,
        "texel_px_per_stud_1024": density,
        "bounds_min": co.min(0).round(3).tolist(),
        "bounds_max": co.max(0).round(3).tolist(),
    }
    print("VALIDATE", report)
    return report


def uv_overlaps(mesh, uv, samples=1):
    tris = []
    uvdata = uv.data
    for poly in mesh.polygons:
        ids = list(poly.loop_indices)
        pts = [uvdata[i].uv for i in ids]
        if len(pts) == 4:
            tris.append((pts[0], pts[1], pts[2], poly.index))
            tris.append((pts[0], pts[2], pts[3], poly.index))
        elif len(pts) == 3:
            tris.append((pts[0], pts[1], pts[2], poly.index))
    overlaps = 0
    checked = 0
    for i in range(len(tris)):
        a = tris[i]
        ab = bbox(a[:3])
        for j in range(i + 1, len(tris)):
            b = tris[j]
            if a[3] == b[3]:
                continue
            bb = bbox(b[:3])
            if ab[2] <= bb[0] or bb[2] <= ab[0] or ab[3] <= bb[1] or bb[3] <= ab[1]:
                continue
            checked += 1
            if tri_overlap(a[:3], b[:3]):
                overlaps += 1
                if overlaps <= 4:
                    print("UV HIT", [(round(p[0], 4), round(p[1], 4)) for p in a[:3]], [(round(p[0], 4), round(p[1], 4)) for p in b[:3]])
                if overlaps > 60:
                    return overlaps
    print("UV pairs tested", checked)
    return overlaps


def bbox(pts):
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    return min(xs), min(ys), max(xs), max(ys)


def tri_overlap(t1, t2):
    inside = any(point_in_tri(p, t2) for p in t1) or any(point_in_tri(p, t1) for p in t2)
    crossed = False
    edges = ((0, 1), (1, 2), (2, 0))
    for a, b in edges:
        for c, d in edges:
            if segs(t1[a], t1[b], t2[c], t2[d]):
                crossed = True
    return inside or crossed


def point_in_tri(p, t):
    def sign(a, b, c):
        return (a[0] - c[0]) * (b[1] - c[1]) - (b[0] - c[0]) * (a[1] - c[1])
    d1, d2, d3 = sign(p, t[0], t[1]), sign(p, t[1], t[2]), sign(p, t[2], t[0])
    if abs(d1) <= 1e-6 or abs(d2) <= 1e-6 or abs(d3) <= 1e-6:
        return False
    neg = d1 < 0 or d2 < 0 or d3 < 0
    pos = d1 > 0 or d2 > 0 or d3 > 0
    return not (neg and pos)


def segs(a, b, c, d):
    def cross(p, q, r):
        return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    d1, d2 = cross(a, b, c), cross(a, b, d)
    d3, d4 = cross(c, d, a), cross(c, d, b)
    if min(abs(d1), abs(d2), abs(d3), abs(d4)) <= 1e-7:
        return False
    return (d1 > 0) != (d2 > 0) and (d3 > 0) != (d4 > 0)


def texel_density(mesh, uv, resolution):
    ratios = []
    uvdata = uv.data
    for poly in mesh.polygons:
        ids = list(poly.loop_indices)
        for i in range(len(ids)):
            a, b = ids[i], ids[(i + 1) % len(ids)]
            va = mesh.vertices[mesh.loops[a].vertex_index].co
            vb = mesh.vertices[mesh.loops[b].vertex_index].co
            world = (va - vb).length
            du = uvdata[a].uv - uvdata[b].uv
            uvlen = math.hypot(du.x, du.y)
            if world > 1e-5 and uvlen > 1e-6:
                ratios.append(uvlen / world)
    if not ratios:
        return 0.0
    ratios.sort()
    median = ratios[len(ratios) // 2]
    return round(resolution * median, 1)


# ---------- Seraph reference, rebuilt from v347 numbers ----------
def se(t, hx, hy, n=4):
    c, s = np.cos(t), np.sin(t)
    return hx * np.sign(c) * np.abs(c) ** (2 / n), hy * np.sign(s) * np.abs(s) ** (2 / n)


def arcparam(hx, hy, n, N):
    tt = np.linspace(0, 2 * np.pi, 2001)
    x, y = se(tt, hx, hy, n)
    d = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]
    d /= d[-1]
    u = np.arange(N) / N
    return np.interp(u, d, tt), u


def loft(cx, cy, zs, hxs, hys, n=4, N=16, nz=None, closetop=True, closebot=True):
    zz = np.linspace(zs[0], zs[-1], nz) if nz else np.array(zs, float)
    hx = np.interp(zz, zs, hxs)
    hy = np.interp(zz, zs, hys)
    P = np.zeros((len(zz), N, 3))
    UV = np.zeros((len(zz), N, 2))
    for i, z in enumerate(zz):
        t, u = arcparam(max(hx[i], 1e-3), max(hy[i], 1e-3), n, N)
        x, y = se(t, hx[i], hy[i], n)
        P[i, :, 0] = cx + x
        P[i, :, 1] = cy + y
        P[i, :, 2] = z
        UV[i, :, 0] = u
        UV[i, :, 1] = (z - zz[0]) / max(zz[-1] - zz[0], 1e-6)
    nr, nc = P.shape[:2]
    V = P.reshape(-1, 3)
    F, L = [], []
    for i in range(nr - 1):
        for j in range(nc):
            j2 = (j + 1) % nc
            F.append([i * nc + j, i * nc + j2, (i + 1) * nc + j2, (i + 1) * nc + j])
            ua, ub = UV[i, j].copy(), UV[i, j2].copy()
            uc, ud = UV[i + 1, j2].copy(), UV[i + 1, j].copy()
            if j2 == 0:
                ub[0] += 1
                uc[0] += 1
            L.append([ua, ub, uc, ud])
    def cap(ring, center, flip):
        Vlist = [tuple(v) for v in V] if not isinstance(V, list) else V
        return ring, center, flip
    verts = [tuple(map(float, v)) for v in V]
    if closebot:
        verts.append((cx, cy, float(zz[0])))
        ci = len(verts) - 1
        for j in range(N):
            F.append([j, ci, (j + 1) % N] if False else [(j + 1) % N, ci, j])
            L.append([[0.5, 0.0]] * 3)
    if closetop:
        verts.append((cx, cy, float(zz[-1])))
        ci = len(verts) - 1
        base = (nr - 1) * N
        for j in range(N):
            F.append([base + j, base + (j + 1) % N, ci])
            L.append([[0.5, 1.0]] * 3)
    return verts, F, L


def add_ref(name, V, F, col, rough=0.5, metal=0.0, emit=0.0, ecol=None):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(V, [], F)
    mesh.update()
    for p in mesh.polygons:
        p.use_smooth = True
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    b = mat.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = col + (1,)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Emission Strength"].default_value = emit
    b.inputs["Emission Color"].default_value = (ecol or col) + (1,)
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    obj["ref"] = True
    bpy.context.scene.collection.objects.link(obj)
    return obj


def build_seraph(leg_z0=0.0):
    skin = (0.93, 0.71, 0.62)
    ivory = (0.90, 0.91, 0.94)
    gold = (0.96, 0.74, 0.28)
    gem = (0.55, 0.85, 1.0)
    hair = (0.90, 0.76, 0.42)
    TZ = [2.0, 2.25, 2.8, 3.3, 3.65, 3.88, 4.0]
    THX = [0.72, 0.66, 0.74, 0.90, 1.02, 0.90, 0.58]
    THY = [0.40, 0.36, 0.40, 0.46, 0.50, 0.44, 0.32]
    v, f, _ = loft(0, 0, TZ, THX, THY, n=4, N=24, nz=12)
    add_ref("Torso", v, f, skin, 0.5, emit=0.02)
    v, f, _ = loft(0, 0.02, [3.85, 4.15], [0.22, 0.21], [0.20, 0.19], n=2, N=16, nz=3)
    add_ref("Neck", v, f, skin, 0.5)
    AZ = [2.0, 2.03, 2.12, 2.3, 2.6, 3.2, 3.7, 3.88, 3.97, 4.0]
    AH = [0.14, 0.22, 0.26, 0.27, 0.28, 0.29, 0.32, 0.32, 0.26, 0.10]
    for side, nm in ((1, "Right Arm"), (-1, "Left Arm")):
        v, f, _ = loft(1.5 * side, 0, AZ, AH, [h * 0.95 for h in AH], n=2.5, N=14, nz=10)
        add_ref(nm, v, f, skin, 0.5)
    LZ = [0.0, 0.03, 0.1, 0.5, 0.86, 0.9, 1.6, 1.97, 2.0]
    LH = [0.30, 0.40, 0.42, 0.40, 0.40, 0.37, 0.38, 0.38, 0.20]
    if leg_z0 > 0:
        LZ = [z for z in LZ if z >= leg_z0 - 1e-6]
        LH = LH[-len(LZ):]
        if LZ[0] > leg_z0:
            LZ = [leg_z0] + LZ
            LH = [LH[0]] + LH
    for side, nm in ((1, "Right Leg"), (-1, "Left Leg")):
        v, f, _ = loft(0.5 * side, 0.02, LZ, LH, [h * 1.05 for h in LH], n=3.0, N=14, nz=8)
        add_ref(nm, v, f, skin, 0.55)
    # Head, same superellipsoid as v347.
    HC = np.array([0.0, 0.0, 4.78])
    HA, HB, HC3, HE = 0.80, 0.70, 0.74, 0.42
    nth, nph = 28, 16
    th = np.linspace(0, 2 * np.pi, nth, endpoint=False)
    ph = np.linspace(-np.pi / 2, np.pi / 2, nph)
    def sell(th_, ph_):
        cph, sph = np.cos(ph_), np.sin(ph_)
        cth, sth = np.cos(th_), np.sin(th_)
        fc = lambda w: np.sign(w) * np.abs(w) ** HE
        return np.stack(np.broadcast_arrays(HA * fc(cph) * fc(cth), HB * fc(cph) * fc(sth), HC3 * fc(sph)), -1)
    P = HC + sell(th[None, :], ph[:, None])
    hv = [tuple(p) for p in P.reshape(-1, 3)]
    hf = []
    for i in range(nph - 1):
        for j in range(nth):
            j2 = (j + 1) % nth
            hf.append([i * nth + j, i * nth + j2, (i + 1) * nth + j2, (i + 1) * nth + j])
    add_ref("Head", hv, hf, skin, 0.48)
    # Hair cap over the crown and a back fall, so the silhouette is the long-haired princess.
    cap = []
    for i in range(8):
        for j in range(nth):
            ang = th[j]
            elev = lerp(0.15, 1.15, i / 7)
            cap.append(tuple(HC + sell(np.array(ang), np.array(elev)) * np.array([1.08, 1.10, 1.08]) + np.array([0, -0.02, 0.04])))
    cf = []
    for i in range(7):
        for j in range(nth):
            j2 = (j + 1) % nth
            cf.append([i * nth + j, i * nth + j2, (i + 1) * nth + j2, (i + 1) * nth + j])
    add_ref("HairCap", cap, cf, hair, 0.4, metal=0.15)
    fall = []
    cols = 10
    for i in range(6):
        z = lerp(4.3, 2.45, i / 5)
        w = lerp(0.55, 0.85, i / 5)
        y = lerp(-0.55, -0.78, i / 5)
        for j in range(cols):
            x = lerp(-w, w, j / (cols - 1))
            fall.append((x, y - 0.05 * math.sin(j) * 0, z))
    ff = []
    for i in range(5):
        for j in range(cols - 1):
            a = i * cols + j
            ff.append([a, a + 1, a + 1 + cols, a + cols])
    add_ref("HairBack", fall, ff, hair, 0.42, metal=0.1)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.56, minor_radius=0.045, major_segments=32, minor_segments=8, location=(0, -0.02, 6.06), rotation=(math.radians(16), 0, 0))
    halo = bpy.context.active_object
    halo.name = "Halo"
    halo["ref"] = True
    add_color_mat(halo, gold, emit=2.2, ecol=(1.0, 0.62, 0.12), metal=0.4, rough=0.3)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.62, minor_radius=0.035, major_segments=28, minor_segments=6, location=(0, 0.18, 5.35), rotation=(math.radians(70), 0, 0))
    tiara = bpy.context.active_object
    tiara.name = "Tiara"
    tiara["ref"] = True
    add_color_mat(tiara, gold, metal=0.8, rough=0.25)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.07, location=(0, 0.55, 5.42))
    gemo = bpy.context.active_object
    gemo.name = "TiaraGem"
    gemo["ref"] = True
    add_color_mat(gemo, gem, emit=1.4, ecol=gem, rough=0.08)
    # Dress tiers from the v347 profile.
    DZ = np.array([2.82, 2.4, 2.0, 1.5, 1.0, 0.55])
    DX = np.array([0.88, 1.02, 1.16, 1.38, 1.60, 1.80])
    DYF = np.array([0.53, 0.70, 0.86, 1.10, 1.38, 1.62])
    DYB = np.array([0.53, 0.66, 0.80, 0.98, 1.16, 1.36])
    def prof(z):
        z = np.clip(z, DZ[-1], DZ[0])
        return np.interp(-z, -DZ, DX), np.interp(-z, -DZ, DYF), np.interp(-z, -DZ, DYB)
    tiers = ((2.84, 2.02, 0), (2.20, 1.48, 1), (1.68, 0.98, 2), (1.18, 0.52, 3))
    for zt, zh, idx in tiers:
        na, nr = 40, 5
        P = np.zeros((nr, na, 3))
        ths = np.linspace(0, 2 * np.pi, na, endpoint=False)
        for i in range(nr):
            s = i / (nr - 1)
            z = zt + (zh - zt) * s
            rx, ryf, ryb = prof(z)
            ry = np.where(np.sin(ths) > 0, ryf, ryb)
            amp = (0.012 + 0.05 * s ** 1.2) * (1 + 0.12 * idx)
            wav = np.sin(12 * ths)
            fl = 0.08 * s ** 2
            P[i, :, 0] = (rx + fl + amp * wav) * np.cos(ths)
            P[i, :, 1] = (ry + fl + amp * wav) * np.sin(ths)
            P[i, :, 2] = z
        vv = [tuple(p) for p in P.reshape(-1, 3)]
        ff = []
        for i in range(nr - 1):
            for j in range(na):
                j2 = (j + 1) % na
                ff.append([i * na + j2, i * na + j, (i + 1) * na + j, (i + 1) * na + j2])
        ob = add_ref(f"Dress{idx}", vv, ff, ivory, 0.5)
        ob["tier"] = idx
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.08, location=(0, 0.48, 3.35))
    chest = bpy.context.active_object
    chest.name = "ChestGem"
    chest.scale = (1.1, 0.45, 0.9)
    chest["ref"] = True
    add_color_mat(chest, gem, emit=1.2, ecol=gem, rough=0.08)
    # Simple wings at the v347 pivot so the silhouette is a seraph, not a dress mannequin.
    for side in (1, -1):
        feathers = []
        faces = []
        base_i = 0
        for k in range(7):
            f = k / 6
            length = lerp(1.3, 2.3, f)
            lift = lerp(-0.4, 0.9, f)
            for s in range(4):
                t = s / 3
                x = side * (0.55 + length * t)
                y = -0.92 - 0.35 * t - 0.15 * (1 - f)
                z = 3.55 + lift * t
                w = (0.16 * (1 - t) + 0.02) 
                feathers += [(x, y, z + w), (x, y, z - w * 0.3)]
            for s in range(3):
                a = base_i + s * 2
                faces.append([a, a + 1, a + 3, a + 2] if side > 0 else [a, a + 2, a + 3, a + 1])
            base_i += 8
        add_ref(f"Wing{'R' if side > 0 else 'L'}", feathers, faces, (0.97, 0.96, 0.94), 0.45, emit=0.15, ecol=(1, 0.95, 0.8))


def add_color_mat(obj, col, emit=0.0, ecol=None, metal=0.0, rough=0.4):
    mat = bpy.data.materials.new(obj.name + "M")
    mat.use_nodes = True
    b = mat.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = col + (1,)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Emission Strength"].default_value = emit
    b.inputs["Emission Color"].default_value = (ecol or col) + (1,)
    obj.data.materials.append(mat)


def refs():
    return [o for o in bpy.context.scene.objects if o.get("ref")]


def setup_render():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.eevee.taa_render_samples = 16
    scene.eevee.use_bloom = True
    scene.eevee.bloom_threshold = 1.05
    scene.eevee.bloom_intensity = 0.12
    scene.eevee.bloom_radius = 4.5
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0
    scene.render.resolution_x = 1024
    scene.render.resolution_y = 1024
    scene.render.film_transparent = False
    world = bpy.data.worlds.new("Studio")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes["Background"]
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(coord.outputs["Window"], sep.inputs[0])
    nt.links.new(sep.outputs[1], ramp.inputs[0])
    ramp.color_ramp.elements[0].color = (0.40, 0.60, 0.90, 1)
    ramp.color_ramp.elements[1].color = (0.72, 0.84, 0.98, 1)
    nt.links.new(ramp.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = 0.85
    scene.use_nodes = True
    ct = scene.node_tree
    for n in list(ct.nodes):
        ct.nodes.remove(n)
    rl = ct.nodes.new("CompositorNodeRLayers")
    gl = ct.nodes.new("CompositorNodeGlare")
    co = ct.nodes.new("CompositorNodeComposite")
    gl.glare_type = "FOG_GLOW"
    gl.quality = "HIGH"
    gl.threshold = 1.15
    gl.size = 7
    gl.mix = -0.45
    ct.links.new(rl.outputs[0], gl.inputs[0])
    ct.links.new(gl.outputs[0], co.inputs[0])
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    bpy.context.scene.collection.objects.link(sun)
    sun.data.energy = 1.05
    sun.data.color = (1.0, 0.97, 0.92)
    sun.data.angle = math.radians(8)
    sun.rotation_euler = (math.radians(48), 0, math.radians(35))
    fill = bpy.data.objects.new("fill", bpy.data.lights.new("fill", "SUN"))
    bpy.context.scene.collection.objects.link(fill)
    fill.data.energy = 0.5
    fill.data.color = (0.85, 0.9, 1.0)
    fill.data.use_shadow = False
    fill.rotation_euler = (math.radians(70), 0, math.radians(200))
    rim = bpy.data.objects.new("rim", bpy.data.lights.new("rim", "SUN"))
    bpy.context.scene.collection.objects.link(rim)
    rim.data.energy = 1.4
    rim.data.color = (1.0, 0.95, 0.88)
    rim.data.use_shadow = False
    rim.rotation_euler = (math.radians(18), math.radians(-20), math.radians(150))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    bpy.context.scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.lens = 70
    ground = bpy.data.meshes.new("Ground")
    ground.from_pydata([(-8, -8, 0), (8, -8, 0), (8, 8, 0), (-8, 8, 0)], [], [(0, 1, 2, 3)])
    gmat = bpy.data.materials.new("Ground")
    gmat.use_nodes = True
    gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.62, 0.70, 0.80, 1)
    gmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.85
    ground.materials.append(gmat)
    gobj = bpy.data.objects.new("Ground", ground)
    bpy.context.scene.collection.objects.link(gobj)
    return cam


def aim(cam, loc, target):
    cam.location = loc
    direction = mathutils.Vector(target) - mathutils.Vector(loc)
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def frame_obj(cam, obj, view, margin=1.35):
    co = np.array([obj.matrix_world @ v.co for v in obj.data.vertices])
    center = co.mean(0)
    radius = max(np.linalg.norm(co - center, axis=1).max(), 0.2)
    dist = radius * margin / math.tan(math.radians(cam.data.angle_y) * 0.5) * 0.5
    # angle_y may not exist; use lens instead.
    dist = radius * 3.1 * margin / 1.35
    offsets = {
        "front": (0, 1, 0.15),
        "back": (0, -1, 0.15),
        "side": (1, 0, 0.12),
        "three_quarter": (0.72, 1.05, 0.06),
    }
    off = mathutils.Vector(offsets[view]).normalized()
    aim(cam, center + off * dist, center + mathutils.Vector((0, 0, radius * 0.05)))


def render_to(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("WROTE", path)


def checker_on(obj, on):
    for mat in obj.data.materials:
        nt = mat.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        if on:
            if "Checker" not in nt.nodes:
                ch = nt.nodes.new("ShaderNodeTexChecker")
                ch.name = "Checker"
                ch.inputs["Scale"].default_value = 18.0
                ch.inputs["Color1"].default_value = (0.93, 0.93, 0.9, 1)
                ch.inputs["Color2"].default_value = (0.15, 0.45, 0.75, 1)
                tc = nt.nodes.new("ShaderNodeTexCoord")
                tc.name = "UVCoord"
                nt.links.new(tc.outputs["UV"], ch.inputs["Vector"])
            ch = nt.nodes["Checker"]
            # Drop emission so the squares stay readable.
            bsdf.inputs["Emission Strength"].default_value = 0
            bsdf.inputs["Metallic"].default_value = 0
            for link in list(nt.links):
                if link.to_socket == bsdf.inputs["Base Color"]:
                    nt.links.remove(link)
            nt.links.new(ch.outputs["Color"], bsdf.inputs["Base Color"])
        else:
            for link in list(nt.links):
                if link.to_socket == bsdf.inputs["Base Color"]:
                    nt.links.remove(link)


def wire_on(obj, on):
    nt_done = set()
    for mat in obj.data.materials:
        nt = mat.node_tree
        if nt in nt_done:
            continue
        nt_done.add(nt)
        bsdf = nt.nodes["Principled BSDF"]
        out = nt.nodes["Material Output"]
        if on:
            wf = nt.nodes.new("ShaderNodeWireframe")
            wf.name = "WF"
            wf.use_pixel_size = True
            wf.inputs["Size"].default_value = 1.15
            mix = nt.nodes.new("ShaderNodeMixShader")
            mix.name = "WFMix"
            nt.links.new(wf.outputs["Fac"], mix.inputs["Fac"])
            nt.links.new(bsdf.outputs[0], mix.inputs[1])
            hold = nt.nodes.new("ShaderNodeBsdfDiffuse")
            hold.name = "WFDark"
            hold.inputs["Color"].default_value = (0.02, 0.03, 0.05, 1)
            nt.links.new(hold.outputs[0], mix.inputs[2])
            for link in list(nt.links):
                if link.to_node == out:
                    nt.links.remove(link)
            nt.links.new(mix.outputs[0], out.inputs[0])
        else:
            for link in list(nt.links):
                if link.to_node == out:
                    nt.links.remove(link)
            nt.links.new(bsdf.outputs[0], out.inputs[0])


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    V, F, UV, MAT, creases = build_boot_arrays()
    V, F, UV, MAT, creases = mirror_pair(V, F, UV, MAT, creases)
    obj, scale = make_mesh(V, F, UV, MAT, creases)
    for mat in materials():
        obj.data.materials.append(mat)
    print("CAGE scale", round(scale, 4), "faces", len(obj.data.polygons))
    apply_subsurf(obj)
    report = validate(obj)
    if os.environ.get("SKIP_RENDER"):
        print("REPORT", report)
        return
    cam = setup_render()
    # Turnaround of the boots alone.
    bpy.context.scene.render.resolution_x = 1200
    bpy.context.scene.render.resolution_y = 1200
    for view in ("front", "side", "back", "three_quarter"):
        frame_obj(cam, obj, view)
        render_to(os.path.join(ART, f"{view}.png"))
    frame_obj(cam, obj, "three_quarter", margin=1.2)
    checker_on(obj, True)
    render_to(os.path.join(ART, "uv_checker.png"))
    checker_on(obj, False)
    # Restore emission and metal after the checker pass wiped the links only.
    for mat, emit, metal in zip(obj.data.materials, (0, 0, 0, 2.4), (0, 0.85, 0, 0)):
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Emission Strength"].default_value = emit
        bsdf.inputs["Metallic"].default_value = metal
    wire_on(obj, True)
    render_to(os.path.join(ART, "wireframe.png"))
    wire_on(obj, False)
    # Reference avatar, then the same avatar with the boots on her feet.
    build_seraph(0.0)
    for o in refs():
        o.hide_render = False
    obj.hide_render = True
    bpy.context.scene.render.resolution_x = 1200
    bpy.context.scene.render.resolution_y = 1500
    aim(cam, (8.4, 6.2, 2.6), (0.0, 0.05, 2.75))
    cam.data.lens = 40
    render_to("/opt/cursor/artifacts/seraph_ref.png")
    obj.hide_render = False
    for o in refs():
        if o.get("tier") == 3:
            o.hide_render = True
        if o.name in ("Right Leg", "Left Leg"):
            o.hide_render = True
    # Legs rebuilt from the cuff upward so the shaft is not stabbed by the column.
    for o in list(refs()):
        if o.name in ("Right Leg", "Left Leg"):
            bpy.data.objects.remove(o, do_unlink=True)
    # Rebuild short legs.
    LZ = [0.74, 0.86, 0.9, 1.6, 1.97, 2.0]
    LH = [0.39, 0.40, 0.37, 0.38, 0.38, 0.20]
    skin = (0.93, 0.71, 0.62)
    for side, nm in ((1, "Right Leg"), (-1, "Left Leg")):
        v, f, _ = loft(0.5 * side, 0.02, LZ, LH, [h * 1.05 for h in LH], n=3.0, N=14, nz=6)
        add_ref(nm, v, f, skin, 0.55)
    aim(cam, (7.2, 8.0, 2.1), (0.0, 0.25, 2.4))
    cam.data.lens = 36
    render_to(os.path.join(ART, "on_seraph.png"))
    for o in list(refs()):
        bpy.data.objects.remove(o, do_unlink=True)
    ground = bpy.data.objects.get("Ground")
    # Save the boots, lights and camera. Drop the ground so the blend is the prop.
    if ground:
        ground.hide_render = True
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    blend_path = os.path.join(ART, "stomp_boots.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    fbx_path = os.path.join(ART, "stomp_boots.fbx")
    bpy.ops.export_scene.fbx(
        filepath=fbx_path,
        use_selection=True,
        object_types={"MESH"},
        axis_forward="Z",
        axis_up="Y",
        bake_space_transform=True,
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_ALL",
        use_mesh_modifiers=True,
        mesh_smooth_type="OFF",
        add_leaf_bones=False,
        path_mode="STRIP",
        embed_textures=False,
        bake_anim=False,
    )
    print("SAVED", blend_path, fbx_path)
    print("REPORT", report)


if __name__ == "__main__":
    main()
