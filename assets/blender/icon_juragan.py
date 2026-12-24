# The Juragan Desa icon as a procedural 3D village, in real metres.
# Every model is built parametrically in its own space; clothes and face features are generated ON the surfaces
# they belong to; one set of lights; the camera "kamera_icon" only frames. Edit the numbers, run again.
# Run: blender --background --python assets/blender/icon_juragan.py
# Env: ICON_SIZE, SAMPLES, SIDE_VIEW=<path prefix> for four more angles. Rerunning overwrites the .blend.
import bpy, bmesh, math, random, os
import numpy as np
from mathutils import Vector, Matrix
from mathutils.geometry import tessellate_polygon

HERE = os.path.dirname(os.path.abspath(__file__))
random.seed(7)
V = Vector
KEYS = [(-400, 0.0), (2.6, 0.0), (3.9, -0.55), (6.0, -1.15), (9.0, -1.2), (14.0, -1.55), (30.0, -1.9), (50.0, -1.9),
        (70.0, -1.7), (120.0, -1.2), (600.0, -1.0)]

def H(y):
    """Terrain height: the man stands at 0, the paddies step down behind him."""
    return float(np.interp(y, [k[0] for k in KEYS], [k[1] for k in KEYS]))

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
col = None

def group(name):
    global col
    col = bpy.data.collections.get(name)
    if not col:
        col = bpy.data.collections.new(name)
        scene.collection.children.link(col)

def lin(c):
    return tuple(((v / 255) / 12.92 if v / 255 <= 0.04045 else (((v / 255) + 0.055) / 1.055) ** 2.4) for v in c)

# ============================================================ materials and textures
mats = {}
def bsdf(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")

def mat(name, rgb=None, rough=0.65, metal=0.0, image=None, scale=0.25, emit=0.0, uv=None, **inputs):
    """uv=(metres per tile across, along) maps the image with the mesh's own UVs, so cloth patterns follow the cloth."""
    if name in mats:
        return mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = bsdf(m)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    for k, v in inputs.items():
        b.inputs[k.replace("_", " ")].default_value = v
    if rgb:
        b.inputs["Base Color"].default_value = (*lin(rgb), 1)
        if emit:
            b.inputs["Emission Color"].default_value = (*lin(rgb), 1)
            b.inputs["Emission Strength"].default_value = emit
    if image:
        tc, mp, t = (nt.nodes.new(x) for x in ("ShaderNodeTexCoord", "ShaderNodeMapping", "ShaderNodeTexImage"))
        t.image = image
        if uv:
            mp.inputs["Scale"].default_value = (1 / uv[0], 1 / uv[1], 1)
            nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])
        else:
            t.projection, t.projection_blend = "BOX", 0.25
            mp.inputs["Scale"].default_value = (scale, scale, scale)
            nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
        nt.links.new(mp.outputs["Vector"], t.inputs["Vector"])
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    mats[name] = m
    return m

def bump(m, noise_scale, distance, strength=0.6):
    nt = m.node_tree
    tc, no, bu = (nt.nodes.new(x) for x in ("ShaderNodeTexCoord", "ShaderNodeTexNoise", "ShaderNodeBump"))
    no.inputs["Scale"].default_value = noise_scale
    bu.inputs["Strength"].default_value, bu.inputs["Distance"].default_value = strength, distance
    nt.links.new(tc.outputs["Object"], no.inputs["Vector"])
    nt.links.new(no.outputs["Fac"], bu.inputs["Height"])
    nt.links.new(bu.outputs["Normal"], bsdf(m).inputs["Normal"])

def image_from(name, arr):
    n = arr.shape[0]
    img = bpy.data.images.new(name, n, n, alpha=True)
    rgba = np.ones((n, n, 4), np.float32)
    rgba[..., :3] = arr / 255
    img.pixels.foreach_set(rgba.ravel())
    img.pack()
    return img

def noise_tex(name, a, b, n=256):
    r = np.random.default_rng(3).random((n, n, 1)).astype(np.float32)
    return image_from(name, np.array(a, np.float32) * r + np.array(b, np.float32) * (1 - r))

def batik():
    n = 1024
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    a = np.zeros((n, n, 3), np.float32) + (188, 58, 24)
    swirl = np.sin(xx / 17 + 3 * np.sin(yy / 41)) * np.sin(yy / 19 + 3 * np.sin(xx / 37))
    a[swirl > 0.45] = (224, 108, 30)
    a[np.abs(swirl) < 0.035] = (232, 170, 66)
    def stamp(cx, cy, r, petals, colour, rim, rot=0.0):
        dx = (xx - cx + n / 2) % n - n / 2
        dy = (yy - cy + n / 2) % n - n / 2
        d = np.hypot(dx, dy)
        edge = r * (0.55 + 0.45 * np.abs(np.cos(petals / 2 * (np.arctan2(dy, dx) + rot))))
        a[d < edge + 7] = rim
        a[d < edge] = colour
    gold_, pale = (232, 176, 72), (244, 204, 118)
    for i in range(4):
        for j in range(4):
            cx, cy = i * 256 + (j % 2) * 128, j * 256
            for k in range(3):
                ang = k * 2.1 + i + j
                stamp(cx + 108 * math.cos(ang), cy + 108 * math.sin(ang), 42, 2, (142, 88, 34), gold_, -ang)
            stamp(cx, cy, 80, 7, (176, 44, 28), pale, i)
            stamp(cx, cy, 46, 7, (224, 112, 42), gold_, i + 0.45)
            stamp(cx, cy, 17, 12, (100, 52, 30), pale)
    return image_from("batik", a)

def cuff_tex():
    n = 512
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    a = np.zeros((n, n, 3), np.float32) + (226, 142, 44)
    for i in range(4):
        for j in range(4):
            dx = (xx - i * 128 - (j % 2) * 64 + n / 2) % n - n / 2
            dy = (yy - j * 128 + n / 2) % n - n / 2
            d, th = np.hypot(dx, dy), np.arctan2(dy, dx)
            edge = 44 * (0.6 + 0.4 * np.abs(np.cos(3 * th)))
            a[np.abs(d - edge) < 5] = (112, 32, 16)
            a[np.abs(d - edge * 0.55) < 4] = (112, 32, 16)
            a[d < 10] = (236, 180, 76)
    a[(np.abs(yy % 256 - 12) < 7)] = (232, 176, 72)
    return image_from("manset", a)

def plaid():
    n = 512
    bands = [(0, 70, (126, 60, 42)), (70, 84, (238, 214, 172)), (84, 150, (186, 122, 84)),
             (150, 162, (222, 116, 46)), (162, 220, (100, 50, 38)), (220, 256, (214, 182, 148))]
    line = np.zeros((256, 3), np.float32)
    for lo, hi, c in bands:
        line[lo:hi] = c
    line = np.tile(line, (2, 1))
    return image_from("plaid", (line[None, :, :] + line[:, None, :]) / 2)

# ============================================================ geometry
def obj(name, data, material=None):
    o = bpy.data.objects.new(name, data)
    col.objects.link(o)
    if material:
        o.data.materials.append(material)
    return o

def mesh(name, verts, faces, material, smooth=True, uvs=None, face_mats=None, extra=()):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    if uvs:
        layer = me.uv_layers.new()
        li = 0
        for fi, f in enumerate(faces):
            for k in range(len(f)):
                layer.data[li].uv = uvs[fi][k]
                li += 1
    if face_mats:
        me.polygons.foreach_set("material_index", face_mats)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.polygons.foreach_set("use_smooth", [smooth] * len(me.polygons))
    o = obj(name, me, material)
    for m in extra:
        me.materials.append(m)
    return o

def bevel(o, width, segments=4):
    m = o.modifiers.new("Bevel", "BEVEL")
    m.width, m.segments, m.limit_method, m.angle_limit = width, segments, "ANGLE", math.radians(35)
    o.modifiers.new("Normals", "WEIGHTED_NORMAL").keep_sharp = False
    return o

def box(name, c, size, material, round_=0.02, rot=(0, 0, 0)):
    sx, sy, sz = (s / 2 for s in size)
    v = [(x * sx, y * sy, z * sz) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    o = mesh(name, v, f, material, smooth=bool(round_))
    o.location, o.rotation_euler = c, rot
    if round_:
        bevel(o, round_)
    return o

def ball_mesh(name, material, u=24, v=16):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1)
    bm.to_mesh(me)
    bm.free()
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.materials.append(material)
    return me

def ball(name, c, size, material, rot=None):
    o = obj(name, ball_mesh(name, material))
    o.location, o.scale = c, size
    if rot:
        o.rotation_euler = rot
    return o

def tube(name, points, radius, material, radii=None, smooth=True):
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions, cu.bevel_depth, cu.bevel_resolution, cu.use_fill_caps = "3D", radius, 3, True
    cu.resolution_u = 12
    sp = cu.splines.new("BEZIER" if smooth else "POLY")
    pts = sp.bezier_points if smooth else sp.points
    pts.add(len(points) - 1)
    for i, p in enumerate(points):
        if smooth:
            pts[i].co = p
            pts[i].handle_left_type = pts[i].handle_right_type = "AUTO"
        else:
            pts[i].co = (*p, 1)
        pts[i].radius = radii[i] if radii else 1
    return obj(name, cu, material)

def se(a, p):
    """Superellipse point: p=2 is a circle, higher is boxier."""
    c, s = math.cos(a), math.sin(a)
    return math.copysign(abs(c) ** (2 / p), c), math.copysign(abs(s) ** (2 / p), s)

def loft(rings, cap0=True, cap1=True, mats_by_ring=None):
    """Skin a list of closed rings. Returns verts, faces, per-face UVs in metres, per-face material index."""
    n = len(rings[0])
    verts = [p for ring in rings for p in ring]
    around = [0.0]
    mid = rings[len(rings) // 2]
    for i in range(n):
        around.append(around[-1] + (mid[(i + 1) % n] - mid[i]).length)
    along = [0.0]
    for a, b in zip(rings, rings[1:]):
        along.append(along[-1] + sum((q - p).length for p, q in zip(a, b)) / n)
    faces, uvs, fm = [], [], []
    for j in range(len(rings) - 1):
        for i in range(n):
            faces.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
            uvs.append([(around[i], along[j]), (around[i + 1], along[j]), (around[i + 1], along[j + 1]), (around[i], along[j + 1])])
            fm.append(mats_by_ring(j) if mats_by_ring else 0)
    for flag, j in ((cap0, 0), (cap1, len(rings) - 1)):
        if flag:
            faces.append(tuple(j * n + i for i in range(n)))
            uvs.append([(0, 0)] * n)
            fm.append(mats_by_ring(min(j, len(rings) - 2)) if mats_by_ring else 0)
    return verts, faces, uvs, fm

def catmull(pts, t):
    n = len(pts) - 1
    i = min(int(t * n), n - 1)
    u = t * n - i
    p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, n)]
    return 0.5 * (2 * p1 + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (3 * p1 - p0 - 3 * p2 + p3) * u ** 3)

def sweep(path, half_a, half_b, axis, p=2.0, n=32, cap=0.8):
    """Rounded tube along path points; half_a is measured along axis, half_b across it. Rounded ends."""
    tang = [(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized() for i in range(len(path))]
    frames = []
    for c, d, ha, hb in zip(path, tang, half_a, half_b):
        a = (axis - d * axis.dot(d)).normalized()
        frames.append((c, a, d.cross(a), ha, hb))
    def end(i, sign):
        c, a, b, ha, hb = frames[i]
        return [(c + tang[i] * sign * min(ha, hb) * cap * math.sin(f), a, b, ha * math.cos(f) ** 0.6, hb * math.cos(f) ** 0.6)
                for f in (0.4, 0.8, 1.15, 1.45)]
    frames = end(0, -1)[::-1] + frames + end(-1, 1)
    rings = []
    for c, a, b, ha, hb in frames:
        rings.append([c + a * x * ha + b * y * hb for x, y in (se(2 * math.pi * k / n, p) for k in range(n))])
    return loft(rings)

def solid(name, parts, material, voxel, smooth_iter=6):
    """Fuse overlapping parts into one continuous skin."""
    verts, faces = [], []
    for v, f, *_ in parts:
        k = len(verts)
        verts += v
        faces += [tuple(i + k for i in face) for face in f]
    o = mesh(name, verts, faces, material)
    m = o.modifiers.new("Remesh", "REMESH")
    m.mode, m.voxel_size, m.use_smooth_shade = "VOXEL", voxel, True
    s = o.modifiers.new("Halus", "SMOOTH")
    s.factor, s.iterations = 0.6, smooth_iter
    return o

def on_surface(name, outline, surf, offset, material, cuts=14, thick=0.0):
    """A flat (x, z) outline laid onto a front surface y = surf(x, z), lifted by offset."""
    pts = [V((x, z, 0)) for x, z in outline]
    tris = tessellate_polygon([pts])
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in pts]
    for t in tris:
        bm.faces.new([vs[i] for i in t])
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    for v in bm.verts:
        x, z = v.co.x, v.co.y
        v.co = (x, surf(x, z) - offset, z)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.faces and sum((f.normal.y for f in bm.faces), 0.0) > 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    uv = me.uv_layers.new()
    for poly in me.polygons:
        for li in poly.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            uv.data[li].uv = (co.x, co.z)
    o = obj(name, me, material)
    if thick:
        s = o.modifiers.new("Tebal", "SOLIDIFY")
        s.thickness, s.offset = thick, 0
    return o

def stroke(name, ctrl, surf, radius, material, taper=(0.25, 1.0, 0.25), lift=0.6):
    """A rounded line drawn on a surface through (x, z) control points."""
    pts = [V((x, 0, z)) for x, z in ctrl]
    line = [catmull(pts, i / 24) for i in range(25)]
    path = [V((p.x, surf(p.x, p.z) - radius * lift, p.z)) for p in line]
    radii = [float(np.interp(i / 24, [0, 0.5, 1], taper)) for i in range(25)]
    return tube(name, path, radius, material, radii, smooth=False)

# ============================================================ the man: 1.75 m, feet at z=0, faces -y
group("Karakter")
skin = mat("kulit", (232, 176, 138), 0.44, Subsurface_Weight=0.4, Subsurface_Scale=0.03)
lip = mat("lipatan_kulit", (178, 108, 78), 0.55)
hair = mat("rambut", (30, 22, 20), 0.55)
ink = mat("tinta", (26, 16, 12), 0.45)
felt = mat("peci", (3, 3, 3), 0.8, Sheen_Weight=0.45, Sheen_Roughness=0.35)
felt_ = bsdf(felt).inputs["Sheen Tint"]
felt_.default_value = (*lin((170, 134, 108)), 1)
eye_black = mat("mata", (10, 8, 8), 0.6, Specular_IOR_Level=0.15)
shirt = mat("batik", image=batik(), uv=(0.46, 0.46), rough=0.68)
cuff_m = mat("manset", image=cuff_tex(), uv=(0.2, 0.2), rough=0.55)
sarung = mat("sarung", image=plaid(), uv=(0.11, 0.11), rough=0.85)
gold = mat("emas", (250, 190, 64), 0.24, 1.0)
for m_ in (shirt, sarung, cuff_m):
    bump(m_, 160, 0.0035)

# ---- head: rounded box, cheeks and chin as forward volumes
HEAD_Z = [1.06, 1.078, 1.11, 1.17, 1.25, 1.36, 1.46, 1.51, 1.535]
HEAD_A = [0.105, 0.175, 0.224, 0.248, 0.25, 0.234, 0.224, 0.19, 0.12]
HEAD_B = [0.09, 0.148, 0.185, 0.203, 0.206, 0.204, 0.198, 0.17, 0.10]

def head_a(z):
    return float(np.interp(z, HEAD_Z, HEAD_A))

def head_b(z):
    return float(np.interp(z, HEAD_Z, HEAD_B))

def head_p(z):
    return float(np.interp(z, [1.06, 1.13, 1.24, 1.36, 1.54], [2.3, 2.7, 3.3, 3.7, 3.7]))

def bell(x, z, cx, cz, rx, rz):
    return math.exp(-(((x - cx) / rx) ** 2 + ((z - cz) / rz) ** 2))

def bulge(x, z):
    cheeks = bell(x, z, -0.118, 1.228, 0.062, 0.052) + bell(x, z, 0.118, 1.228, 0.062, 0.052)
    return (0.066 * cheeks + 0.024 * bell(x, z, 0, 1.094, 0.105, 0.021) - 0.009 * bell(x, z, 0, 1.124, 0.11, 0.012)
            + 0.008 * bell(x, z, 0, 1.285, 0.022, 0.022))

def face_y(x, z):
    p = head_p(z)
    u = min(abs(x) / head_a(z), 0.985)
    return -head_b(z) * (1 - u ** p) ** (1 / p) - bulge(x, z)

def build_head():
    zs = list(np.linspace(1.06, 1.535, 96))
    rings = []
    for z in zs:
        ring = []
        for k in range(128):
            cx, cy = se(2 * math.pi * k / 128, head_p(z))
            x, y = head_a(z) * cx, head_b(z) * cy
            if cy < 0:
                y -= bulge(x, z) * min(1.0, -cy * 2)
            ring.append(V((x, y, z)))
        rings.append(ring)
    v, f, _, _ = loft(rings)
    o = mesh("kepala", v, f, skin)
    # soft blush and light on the cheeks, painted into the mesh
    hm = skin.copy()
    hm.name = "kulit_kepala"
    mats["kulit_kepala"] = hm
    o.data.materials[0] = hm
    nt = hm.node_tree
    b = bsdf(hm)
    at, mul = nt.nodes.new("ShaderNodeAttribute"), nt.nodes.new("ShaderNodeVectorMath")
    at.attribute_name, mul.operation = "warna", "MULTIPLY"
    mul.inputs[0].default_value = b.inputs["Base Color"].default_value[:3]
    nt.links.new(at.outputs["Color"], mul.inputs[1])
    nt.links.new(mul.outputs[0], b.inputs["Base Color"])
    attr = o.data.color_attributes.new("warna", "FLOAT_COLOR", "POINT")
    for vert, c in zip(o.data.vertices, attr.data):
        x, y, z = vert.co
        front = 1.0 if y < -0.05 else 0.0
        blush = front * (bell(x, z, -0.115, 1.24, 0.06, 0.045) + bell(x, z, 0.115, 1.24, 0.06, 0.045))
        chin = front * bell(x, z, 0, 1.122, 0.11, 0.012)
        c.color = (1 - 0.08 * chin, 1 - 0.1 * blush - 0.16 * chin, 1 - 0.1 * blush - 0.18 * chin, 1)
build_head()

# ---- hair: a shell on the head itself, sideburns stepping down, lower at the back
def build_hair():
    zs = list(np.linspace(1.17, 1.49, 48))
    n = 128
    verts, keep = [], []
    for z in zs:
        lim = -0.85 if z > 1.33 else (-0.6 if z > 1.28 else 0.6)
        for k in range(n):
            cx, cy = se(2 * math.pi * k / n, head_p(z))
            verts.append(V((head_a(z) * cx * 1.075, head_b(z) * cy * 1.05, z)))
            keep.append(cy > lim)
    faces = []
    for j in range(len(zs) - 1):
        for i in range(n):
            f = (j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i)
            if all(keep[i_] for i_ in f):
                faces.append(f)
    o = mesh("rambut", verts, faces, hair)
    s = o.modifiers.new("Tebal", "SOLIDIFY")
    s.thickness, s.offset = 0.012, 0
build_hair()

# ---- peci: a domed velvet crown with the crease in front
def build_peci():
    zs = [1.452, 1.458, 1.50, 1.60, 1.66, 1.70, 1.724, 1.74, 1.75, 1.754]
    a_ = [0.246, 0.254, 0.253, 0.234, 0.22, 0.205, 0.184, 0.15, 0.1, 0.036]
    b_ = [0.22, 0.228, 0.228, 0.218, 0.206, 0.192, 0.17, 0.138, 0.092, 0.035]
    rings = []
    for z, a, b in zip(zs, a_, b_):
        ring = []
        for k in range(96):
            cx, cy = se(2 * math.pi * k / 96, 4.6)
            crease = 0.022 * max(0.0, 1 - abs(cx) / 0.9) if cy < 0 else 0.0
            dip = 0.016 * max(0.0, 1 - abs(cx)) if z < 1.47 and cy < 0 else 0.0
            ring.append(V((a * cx, b * cy - crease, z + dip)))
        rings.append(ring)
    v, f, _, _ = loft(rings)
    mesh("peci", v, f, felt)
build_peci()

# ---- face, all drawn on the head surface
for n_, sx in (("kiri", -1), ("kanan", 1)):
    cx = 0.068 * sx
    outline = [(cx + 0.039 * math.cos(a), 1.352 - 0.043 * math.sin(a)) for a in np.linspace(0, math.pi, 24)]
    on_surface("mata_" + n_, outline, face_y, 0.004, eye_black, cuts=6)
    stroke("kelopak_" + n_, [(cx - 0.05, 1.352), (cx, 1.356), (cx + 0.049, 1.353)], face_y, 0.0072, ink, (0.3, 1, 0.7))
stroke("alis_kiri", [(-0.138, 1.402), (-0.103, 1.428), (-0.07, 1.428), (-0.033, 1.405)], face_y, 0.0165, hair, (0.4, 1.1, 0.45))
stroke("alis_kanan", [(0.033, 1.386), (0.07, 1.405), (0.105, 1.418), (0.145, 1.412)], face_y, 0.0165, hair, (0.5, 1.1, 0.35))
stroke("kerut", [(0.012, 1.412), (0.019, 1.388), (0.031, 1.373)], face_y, 0.0035, lip)
stroke("mulut", [(-0.108, 1.208), (-0.062, 1.186), (0.004, 1.181), (0.07, 1.196), (0.117, 1.228), (0.132, 1.248)],
       face_y, 0.0072, ink, (0.3, 1.1, 0.55))
stroke("sudut_mulut", [(0.116, 1.252), (0.137, 1.244), (0.144, 1.228)], face_y, 0.0048, ink)
stroke("dagu", [(-0.04, 1.155), (0.0, 1.15), (0.04, 1.156)], face_y, 0.004, lip)
for side, sx in (("kiri", -1), ("kanan", 1)):
    a, b_, c = (0.008 * sx, 1.232), (0.058 * sx, 1.236), (0.108 * sx, 1.208)
    stroke("kumis_%s" % side, [a, b_, c], face_y, 0.0055, hair, (0.4, 1.0, 0.15), lift=0.4)
    for i in range(120):
        t = random.random()
        px = (1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b_[0] + t * t * c[0]
        pz = (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b_[1] + t * t * c[1]
        wide = 0.015 * math.sin(math.pi * min(0.95, 0.2 + 0.8 * t))
        x0, z0 = px + random.uniform(-0.004, 0.004), pz + random.uniform(-wide * 0.5, wide)
        stroke("kumis_%s_%d" % (side, i), [(x0, z0), (x0 + sx * random.uniform(0.008, 0.016), z0 - random.uniform(0.005, 0.015))],
               face_y, 0.0013, hair, (1.0, 0.7, 0.2), lift=1.6)

# ---- torso, neck, open collar
TORSO_Z = [0.40, 0.50, 0.75, 0.92, 1.00, 1.045, 1.06]
TORSO_A = [0.265, 0.282, 0.295, 0.305, 0.272, 0.18, 0.12]
TORSO_B = [0.155, 0.172, 0.18, 0.17, 0.148, 0.11, 0.07]
TP = 4.0

def chest_y(x, z):
    a, b = float(np.interp(z, TORSO_Z, TORSO_A)), float(np.interp(z, TORSO_Z, TORSO_B))
    u = min(abs(x) / a, 0.97)
    return -b * (1 - u ** TP) ** (1 / TP)

rings = []
for z in np.linspace(0.40, 1.06, 60):
    a, b = float(np.interp(z, TORSO_Z, TORSO_A)), float(np.interp(z, TORSO_Z, TORSO_B))
    rings.append([V((a * cx, b * cy, z)) for cx, cy in (se(2 * math.pi * k / 96, TP) for k in range(96))])
v, f, uvs, _ = loft(rings)
mesh("torso", v, f, shirt, uvs=uvs)
rings = [[V((0.084 * math.cos(a), 0.084 * math.sin(a), z)) for a in np.linspace(0, 2 * math.pi, 40)[:-1]] for z in (1.0, 1.1)]
v, f, _, _ = loft(rings)
mesh("leher", v, f, skin)
on_surface("dada", [(-0.08, 1.046), (0.08, 1.046), (0.0, 0.885)], chest_y, 0.004, skin)
collar_trim = mat("lis_kerah", (222, 152, 56), 0.55)
for n_, sx in (("kiri", -1), ("kanan", 1)):
    flap = [(sx * 0.09, 1.052), (0.0, 0.885), (sx * 0.068, 0.892), (sx * 0.15, 0.975), (sx * 0.158, 1.03)]
    on_surface("kerah_" + n_, flap, chest_y, 0.017, shirt, thick=0.012)
    stroke("kerah_lis_" + n_, [flap[1], flap[2], flap[3], flap[4]], chest_y, 0.0045, collar_trim, (1, 1, 1), lift=5.0)
on_surface("plaket", [(-0.024, 0.885), (0.024, 0.885), (0.024, 0.42), (-0.024, 0.42)], chest_y, 0.007, shirt, thick=0.006)
for sx in (-1, 1):
    stroke("lipit_%d" % sx, [(sx * 0.024, 0.885), (sx * 0.025, 0.65), (sx * 0.024, 0.45)], chest_y, 0.0045, collar_trim,
           (1, 1, 1), lift=2.6)
button = mat("kancing", (112, 58, 24), 0.25)
for z in (0.855, 0.765):
    ball("kancing_%d" % int(z * 100), V((0, chest_y(0, z) - 0.016, z)), (0.019, 0.01, 0.019), button)

# ---- sarung slung from his left shoulder to his right hip: one cloth wrapped on the body
def build_sash():
    path = [V((x, 0, z)) for x, z in ((0.232, 1.055), (0.175, 0.965), (0.06, 0.835), (-0.08, 0.68), (-0.21, 0.54),
                                      (-0.29, 0.43))]
    nt_, ns = 70, 44
    verts, uvs, faces = [], [], []
    length = 0.0
    last = catmull(path, 0)
    for j in range(nt_ + 1):
        t = j / nt_
        c = catmull(path, t)
        length += (c - last).length
        last = c
        d = (catmull(path, min(1, t + 0.01)) - catmull(path, max(0, t - 0.01))).normalized()
        across = V((-d.z, 0, d.x))
        width = float(np.interp(t, [0, 0.25, 0.7, 1], [0.15, 0.19, 0.2, 0.23]))
        for i in range(ns + 1):
            s = i / ns
            p = c + across * (s - 0.5) * width
            edge = min(1.0, min(s, 1 - s) * 6)
            folds = 0.024 * abs(math.sin(s * math.pi * 3 + 0.6 * math.sin(t * 5))) + 0.005 * math.sin(t * 11 + s * 4)
            x = max(-0.295, min(0.295, p.x))
            z = min(1.062, max(0.405, p.z))
            verts.append(V((p.x, chest_y(x, z) - 0.016 - folds * edge, p.z)))
            uvs.append((s * width, length))
    faces = [(j * (ns + 1) + i, j * (ns + 1) + i + 1, (j + 1) * (ns + 1) + i + 1, (j + 1) * (ns + 1) + i)
             for j in range(nt_) for i in range(ns)]
    o = mesh("sarung", verts, faces, sarung, uvs=[[uvs[i] for i in f] for f in faces])
    s = o.modifiers.new("Tebal", "SOLIDIFY")
    s.thickness, s.offset = 0.012, 0
    # over the shoulder and down the back
    rings = []
    for y, z in ((-0.14, 1.02), (-0.09, 1.07), (0.0, 1.085), (0.09, 1.065), (0.16, 0.99), (0.19, 0.86)):
        rings.append([V((0.205 + 0.078 * cx, y + 0.012 * cy, z - 0.012 + 0.018 * cy)) for cx, cy in
                      (se(a, 2.5) for a in np.linspace(0, 2 * math.pi, 33)[:-1])])
    v, f, uv, _ = loft(rings)
    mesh("sarung_bahu", v, f, sarung, uvs=uv)
build_sash()
rings = [[V((a * cx, b * cy, z)) for cx, cy in (se(2 * math.pi * k / 96, TP) for k in range(96))]
         for z, a, b in ((0.36, 0.27, 0.17), (0.38, 0.29, 0.19), (0.46, 0.292, 0.192), (0.48, 0.275, 0.176))]
v, f, uvs, _ = loft(rings)
mesh("sarung_pinggang", v, f, sarung, uvs=uvs)

# ---- legs
trousers = mat("celana", (48, 36, 32), 0.85)
sandal = mat("sandal", (110, 70, 38), 0.6)
for side, x in (("kiri", -0.125), ("kanan", 0.125)):
    box("paha_" + side, V((x, 0, 0.22)), (0.22, 0.2, 0.36), trousers, 0.05)
    box("kaki_sandal_" + side, V((x, -0.025, 0.028)), (0.23, 0.29, 0.056), sandal, 0.018)

# ---- arms: one sleeve from shoulder to wrist; the last part of the same sleeve is the embroidered cuff
ARM = {"kiri": (V((-0.30, 0.0, 0.945)), V((-0.545, -0.05, 0.615)), V((-0.258, -0.24, 0.698))),
       "kanan": (V((0.30, 0.0, 0.945)), V((0.56, -0.05, 0.59)), V((0.29, -0.245, 0.54)))}
for side, (sh, el, wr) in ARM.items():
    ctrl = [sh, sh.lerp(el, 0.5) + V((0.022 if side == "kanan" else -0.022, 0, 0)), el, el.lerp(wr, 0.5), wr]
    rings, count = [], 90
    for j in range(count + 1):
        t = j / count
        c = catmull(ctrl, t)
        d = (catmull(ctrl, min(1, t + 0.01)) - catmull(ctrl, max(0, t - 0.01))).normalized()
        a = d.cross(V((0, 1, 0))).normalized()
        b = d.cross(a)
        rad = float(np.interp(t, [0, 0.2, 0.5, 0.64, 0.68, 1], [0.116, 0.12, 0.108, 0.096, 0.108, 0.1]))
        ring = []
        for k in range(48):
            ang = 2 * math.pi * k / 48
            fold = 0.009 * math.sin(t * 95 + 2 * math.sin(ang)) * math.exp(-((t - 0.5) / 0.11) ** 2)
            fold += 0.006 * math.sin(t * 60 + ang) * math.exp(-((t - 0.16) / 0.09) ** 2)
            ring.append(c + (a * math.cos(ang) + b * math.sin(ang)) * (rad + fold))
        rings.append(ring)
    first, d0 = rings[0], (catmull(ctrl, 0.01) - sh).normalized()
    cap = [[sh - d0 * 0.11 * math.sin(ph) + (p_ - sh) * math.cos(ph) for p_ in first] for ph in (1.45, 1.1, 0.7, 0.35)]
    rings = cap + rings
    v, f, uvs, fm = loft(rings, mats_by_ring=lambda j: 1 if j >= count * 0.66 + 4 else 0)
    mesh("lengan_" + side, v, f, shirt, uvs=uvs, face_mats=fm, extra=(cuff_m,))

# ============================================================ the rice bundle and the hands that hold it
GRIP_UP, GRIP_LOW = V((-0.105, -0.28, 0.738)), V((0.125, -0.29, 0.55))
AXIS = (GRIP_LOW - GRIP_UP).normalized()
SIDE = V((-AXIS.z, 0, AXIS.x))
RF, RY = 0.084, 0.094                     # how far the fingers curl round the stems

def grip_frame(grip, angle):
    a = math.radians(angle)
    f = V((math.cos(a), 0, math.sin(a)))
    t = V((math.sin(a), 0, -math.cos(a)))
    def point(deg, v):
        th = math.radians(deg)
        si = math.copysign(abs(math.sin(th)) ** 0.85, math.sin(th))
        return grip + t * v + f * RF * si + V((0, -RY * math.cos(th), 0))
    return f, t, point

def hand(tag, grip, angle, wrist, fingers, palm_w, palm_t):
    f, t, point = grip_frame(grip, angle)
    parts = []
    for v_, last, half_a, half_b in fingers:
        degs = [-62 + (last + 62) * i / 14 for i in range(15)]
        path = [point(d, v_) for d in degs]
        wide = [half_a * float(np.interp(i / 14, [0, 0.3, 0.75, 1], [1.0, 1.0, 0.95, 0.88])) for i in range(15)]
        thick = [half_b * float(np.interp(i / 14, [0, 0.18, 0.45, 0.75, 1], [1.0, 1.1, 0.9, 0.86, 0.76])) for i in range(15)]
        parts.append(sweep(path, wide, thick, t, 3.2, 28))
    knuckle = grip - f * 0.075 + V((0, -0.058, 0))
    back = [wrist, wrist.lerp(knuckle, 0.35) + V((0, -0.014, 0)), wrist.lerp(knuckle, 0.7) + V((0, -0.016, 0)), knuckle,
            grip - f * 0.045 + V((0, -0.075, 0))]
    parts.append(sweep(back, palm_w, palm_t, t, 3.2, 36, cap=0.5))
    solid("tangan_%s" % tag, parts, skin, 0.0026, 5)

group("Tangan")
hand("kiri", GRIP_UP, 27, ARM["kiri"][2],
     ((-0.093, 118, 0.0298, 0.035), (-0.031, 132, 0.0302, 0.037), (0.031, 126, 0.0302, 0.037), (0.093, 108, 0.028, 0.034)),
     [0.072, 0.094, 0.118, 0.126, 0.118], [0.066, 0.068, 0.058, 0.043, 0.028])
hand("kanan", GRIP_LOW, 212, ARM["kanan"][2],
     ((-0.08, 92, 0.037, 0.044), (0.0, 104, 0.038, 0.046), (0.08, 86, 0.036, 0.043)),
     [0.076, 0.104, 0.128, 0.132, 0.124], [0.072, 0.078, 0.07, 0.052, 0.032])

# ---- ring on the ring finger: a gold band and a brilliant
_f, _t, _point = grip_frame(GRIP_UP, 27)
ring_c = _point(4, 0.031)
ring_n = V((0.0, -1.0, 0.0))
tube("cincin", [ring_c + _t * math.copysign(abs(math.cos(x)) ** 0.75, math.cos(x)) * 0.037
                + ring_n * math.copysign(abs(math.sin(x)) ** 0.75, math.sin(x)) * 0.0405
                for x in np.linspace(0, 2 * math.pi, 41)], 0.0085, gold, smooth=False)
def brilliant(centre, r_):
    n = 16
    def circ(rr, dy, off=0.0):
        return [centre + V((rr * math.cos(2 * math.pi * (i + off) / n), dy, rr * math.sin(2 * math.pi * (i + off) / n)))
                for i in range(n)]
    v = circ(r_, 0.0) + circ(r_ * 0.72, -r_ * 0.45, 0.5) + circ(r_ * 0.4, -r_ * 0.66) + [centre + V((0, r_ * 0.5, 0))]
    f = [tuple(range(2 * n, 3 * n))]
    for ring in (0, 1):
        for i in range(n):
            j, a = (i + 1) % n, ring * n
            f += [(a + i, a + j, a + n + i), (a + j, a + n + j, a + n + i)]
    f += [((i + 1) % n, i, 3 * n) for i in range(n)]
    o = mesh("berlian", v, f, mat("facet_putih", (255, 255, 255), 0.03, 1.0, emit=0.9), smooth=False)
    for k, (rgb, e) in enumerate((((244, 244, 250), 0.2), ((110, 112, 124), 0.0), ((226, 234, 250), 0.55))):
        o.data.materials.append(mat("facet_%d" % k, rgb, 0.03, 1.0, emit=e))
    for poly in o.data.polygons:
        poly.material_index = (0, 2, 3, 1, 0, 2, 1)[poly.index % 7]
    tube("bezel", circ(r_ * 1.13, 0.004) + circ(r_ * 1.13, 0.004)[:1], r_ * 0.2, gold, smooth=False)
brilliant(ring_c + ring_n * 0.052, 0.026)

# ---- the bundle
group("Padi")
grain_cols = [mat("gabah", (226, 176, 72), 0.45), mat("gabah_tua", (176, 126, 48), 0.55),
              mat("gabah_muda", (248, 214, 126), 0.42)]
straw = mat("jerami", (216, 180, 88), 0.55)
leafy = mat("daun_kering", (198, 168, 64), 0.55)
grains = [ball_mesh("butir_%d" % i, m, 10, 8) for i, m in enumerate(grain_cols)]

def stem_point(s, r_, a):
    return GRIP_UP + AXIS * s + (SIDE * math.cos(a) + V((0, 1, 0)) * math.sin(a)) * r_

for i in range(110):
    a, r_ = random.uniform(0, 6.283), 0.05 * math.sqrt(random.random())
    tube("batang_%d" % i, [stem_point(-0.07, r_ * 1.2, a), stem_point(0.18, r_ * 0.75, a), stem_point(0.36, r_, a),
                           stem_point(0.60 + random.uniform(-0.03, 0.03), r_ * 2.1, a)], 0.0042, straw)

def panicle(i, phi, length, y):
    d = V((math.cos(phi), 0, math.sin(phi)))
    start = stem_point(-0.04, random.uniform(0, 0.045), random.uniform(0, 6.283))
    neck = GRIP_UP + d * length * 0.55 + V((0, y, 0.085))
    tip = GRIP_UP + d * length + V((0, y, 0.0))
    tip.z -= random.uniform(0.0, 0.07)
    top = neck.lerp(tip, 0.45) + V((0, 0, 0.075))
    tube("tangkai_%d" % i, [start, start.lerp(neck, 0.5) + V((0, y * 0.4, 0.03)), neck], 0.0036, straw)
    q = lambda s: neck * (1 - s) ** 2 + top * 2 * s * (1 - s) + tip * s * s
    tube("malai_%d" % i, [q(k / 8) for k in range(9)], 0.0022, straw)
    for k in range(26):
        s = 0.04 + 0.96 * k / 25
        t_ = (q(min(s + 0.02, 1)) - q(max(s - 0.02, 0))).normalized()
        side = t_.cross(V((0, 1, 0))).normalized() * (1 if k % 2 else -1)
        axis = (t_ + side * 0.42).normalized()
        o = obj("butir_%d_%d" % (i, k), grains[1 if y > 0.02 else (0, 2, 0, 1)[(i + k // 2) % 4]])
        o.location = q(s) + side * 0.0095 + V((0, random.uniform(-0.011, 0.011), 0))
        o.rotation_mode, o.rotation_quaternion = "QUATERNION", axis.to_track_quat("Z", "Y")
        o.scale = (0.0088, 0.0074, 0.02)
        if k % 2 == 0:
            tube("bulu_%d_%d" % (i, k), [o.location + axis * 0.016, o.location + axis * 0.042 + side * 0.005,
                                        o.location + axis * 0.068 + side * 0.014], 0.00075, leafy, [1, 0.7, 0.2], smooth=False)

for i in range(52):
    phi = math.radians(random.uniform(102, 178))
    length = float(np.interp(math.degrees(phi), [102, 135, 160, 178], [0.54, 0.63, 0.62, 0.52])) * random.uniform(0.62, 1.05)
    panicle(i, phi, length, random.uniform(-0.085, 0.07))

def blade(name, base, mid, tip, width, material):
    pts = [base * (1 - t) ** 2 + mid * 2 * t * (1 - t) + tip * t * t for t in (i / 10 for i in range(11))]
    verts, faces = [], []
    for i, p in enumerate(pts):
        d = pts[min(i + 1, 10)] - pts[max(i - 1, 0)]
        side = d.cross(V((0, 1, 0))).normalized() * width * math.sin(math.pi * (0.1 + 0.9 * i / 10)) / 2
        verts += [p - side, p + V((0, -width * 0.18, 0)), p + side]
    for i in range(10):
        a = i * 3
        faces += [(a, a + 1, a + 4, a + 3), (a + 1, a + 2, a + 5, a + 4)]
    return mesh(name, verts, faces, material)

for i in range(16):
    phi, length = math.radians(random.uniform(105, 205)), random.uniform(0.25, 0.62)
    tip = GRIP_UP + V((math.cos(phi) * length, random.uniform(-0.09, 0.05), math.sin(phi) * length))
    mid = GRIP_UP.lerp(tip, 0.45) + V((0, 0, 0.11))
    blade("daun_%d" % i, stem_point(-0.02, 0.03, random.uniform(0, 6.3)), mid, tip, random.uniform(0.018, 0.03), leafy)

twine = mat("tali", (190, 148, 76), 0.9)
twine_d = mat("tali_tua", (134, 96, 46), 0.9)
for k in range(22):
    c = GRIP_UP + AXIS * (0.18 + random.uniform(-0.038, 0.038))
    lean = (AXIS + V((random.uniform(-0.35, 0.35), random.uniform(-0.25, 0.25), random.uniform(-0.35, 0.35)))).normalized()
    a_ = lean.cross(V((0, 1, 0))).normalized()
    b_ = lean.cross(a_)
    rad = random.uniform(0.056, 0.063)
    tube("tali_%d" % k, [c + (a_ * math.cos(x) + b_ * math.sin(x)) * rad for x in np.linspace(0, 2 * math.pi, 25)],
         random.uniform(0.0022, 0.0036), twine if k % 3 else twine_d, smooth=False)

# ============================================================ the water buffalo, built facing -y, feet at z=0
group("Kerbau")
hide = mat("kerbau", (108, 98, 94), 0.56)
bump(hide, 55, 0.012, 0.5)
nose = mat("kerbau_moncong", (74, 60, 60), 0.16, Coat_Weight=0.5)
horn = mat("tanduk", (104, 94, 84), 0.45)
inner = mat("kuping_dalam", (140, 100, 98), 0.7)
white = mat("sklera", (240, 236, 224), 0.3)
hoof = mat("kuku", (52, 44, 40), 0.5)

def ellip(cx, cz, y, a, b, p=2.4, n=48):
    return [V((cx + a * u, y, cz + b * w)) for u, w in (se(2 * math.pi * k / n, p) for k in range(n))]

parts = []
body = [(-0.36, 0.95, 0.17, 0.2), (-0.24, 0.98, 0.3, 0.34), (0.05, 1.02, 0.39, 0.43), (0.35, 0.96, 0.42, 0.4),
        (0.75, 0.93, 0.43, 0.39), (1.1, 0.99, 0.39, 0.38), (1.34, 0.98, 0.29, 0.31), (1.46, 0.95, 0.12, 0.15)]
parts.append(loft([ellip(0, z, y, a, b) for y, z, a, b in body]))
parts.append(sweep([V((0, -0.16, 1.06)), V((0, -0.36, 1.16)), V((0, -0.52, 1.24))], [0.25, 0.2, 0.17], [0.3, 0.24, 0.18],
                   V((1, 0, 0)), 2.4, 40))
for sx in (-1, 1):
    for y0, knee in ((0.02, -0.02), (1.16, 0.1)):
        path = [V((sx * 0.25, y0, 0.88)), V((sx * 0.27, y0 + knee * 0.3, 0.62)), V((sx * 0.25, y0 + knee, 0.42)),
                V((sx * 0.26, y0 - 0.01, 0.2)), V((sx * 0.26, y0 - 0.02, 0.09))]
        r_ = [0.17, 0.108, 0.086, 0.062, 0.078]
        parts.append(sweep(path, r_, r_, V((1, 0, 0)), 2.3, 32, cap=0.4))
HEAD_TOP, HEAD_END = V((0, -0.50, 1.36)), V((0, -0.83, 1.0))
HAX = (HEAD_END - HEAD_TOP).normalized()
HNR = V((0, HAX.z, -HAX.y))                                   # the face normal: forward and up
S_ = [0, 0.14, 0.35, 0.6, 0.82, 1.0]
HW = [0.13, 0.19, 0.185, 0.14, 0.135, 0.13]
HT = [0.11, 0.145, 0.14, 0.11, 0.11, 0.09]
parts.append(sweep([HEAD_TOP.lerp(HEAD_END, s) for s in S_], HW, HT, V((1, 0, 0)), 3.2, 48, cap=0.6))
solid("kerbau_badan", parts, hide, 0.012, 8)

def kface(x, s, lift=0.0):
    """A point on the face of the buffalo: x across, s from forehead (0) to nose (1)."""
    a, b = float(np.interp(s, S_, HW)), float(np.interp(s, S_, HT))
    u = min(abs(x) / a, 0.95)
    return HEAD_TOP.lerp(HEAD_END, s) + HNR * (b * (1 - u ** 3.2) ** (1 / 3.2) + lift) + V((x, 0, 0))

v, f, _, _ = sweep([HEAD_TOP.lerp(HEAD_END, s) + HNR * 0.008 for s in (0.76, 0.9, 1.04)], [0.142, 0.158, 0.135],
                   [0.114, 0.122, 0.1], V((1, 0, 0)), 3.0, 48, cap=0.55)
mesh("kerbau_moncong", v, f, nose)
face_rot = HNR.to_track_quat("Z", "Y").to_euler()
for sx in (-1, 1):
    ball("lubang_%d" % sx, HEAD_END + HNR * 0.095 + V((sx * 0.072, -0.02, 0.012)), (0.032, 0.022, 0.018), ink, face_rot)
    e = kface(sx * 0.098, 0.3)
    ball("sklera_%d" % sx, e, (0.05, 0.038, 0.022), white, face_rot)
    ball("pupil_%d" % sx, e + HNR * 0.021 + HAX * 0.012, (0.019, 0.019, 0.007), eye_black, face_rot)
    tube("kelopak_%d" % sx, [kface(sx * 0.158, 0.285, 0.016), kface(sx * 0.098, 0.28, 0.028), kface(sx * 0.038, 0.285, 0.016)],
         0.023, hide)
    tube("alis_%d" % sx, [kface(sx * 0.165, 0.19, 0.008), kface(sx * 0.1, 0.215, 0.024), kface(sx * 0.035, 0.25, 0.008)],
         0.012, ink, [0.3, 1, 0.5])
    path = [V((sx * 0.15, -0.54, 1.31)), V((sx * 0.25, -0.55, 1.29)), V((sx * 0.34, -0.56, 1.27)), V((sx * 0.42, -0.57, 1.25))]
    v, f, _, _ = sweep(path, [0.05, 0.075, 0.062, 0.012], [0.028, 0.022, 0.018, 0.008], V((0, 0, 1)), 2.0, 32)
    mesh("kuping_%d" % sx, v, f, hide)
    v, f, _, _ = sweep([p + V((0, -0.024, 0)) for p in path[1:]], [0.046, 0.036, 0.006], [0.008, 0.008, 0.004],
                       V((0, 0, 1)), 2.0, 24)
    mesh("kuping_dalam_%d" % sx, v, f, inner)
    pts = [V((sx * 0.11, -0.47, 1.43)), V((sx * 0.30, -0.45, 1.47)), V((sx * 0.45, -0.43, 1.49)), V((sx * 0.53, -0.43, 1.60)),
           V((sx * 0.49, -0.44, 1.72))]
    tube("tanduk_%d" % sx, pts, 0.062, horn, [1, 0.9, 0.7, 0.42, 0.04])
    for k in range(1, 9):
        c, c2 = catmull(pts, k / 22), catmull(pts, k / 22 + 0.006)
        rr = 0.062 * float(np.interp(k / 22, [0, 0.25, 0.5], [1.0, 0.9, 0.7])) * 1.04
        tube("cincin_tanduk_%d_%d" % (sx, k), [c, c2], rr, horn, smooth=False)
    for y0 in (0.02, 1.16):
        box("kuku_%d_%d" % (sx, int(y0 * 10)), V((sx * 0.26, y0 - 0.035, 0.05)), (0.15, 0.18, 0.1), hoof, 0.03)
tube("mulut_kerbau", [HEAD_END + V((x, -0.075 + 0.6 * x * x, -0.052 + 0.5 * x * x)) for x in np.linspace(-0.11, 0.11, 9)],
     0.007, ink)
tube("ekor", [V((0, 1.43, 1.12)), V((0.02, 1.56, 0.8)), V((0.0, 1.54, 0.48))], 0.028, hide)
ball("ekor_ujung", V((0, 1.54, 0.42)), (0.05, 0.05, 0.1), hair)
chew = [HEAD_END + V((-0.2, -0.07, -0.01)), HEAD_END + V((-0.03, -0.1, -0.052)), HEAD_END + V((0.11, -0.1, -0.075)),
        HEAD_END + V((0.23, -0.09, -0.17))]
tube("jerami_mulut", chew, 0.007, straw)
for k in range(18):
    t = k / 17
    p = chew[2].lerp(chew[3], t) + V(((0.012 if k % 2 else -0.012), 0, (-0.008 if k % 2 else 0.01)))
    ball("butir_kerbau_%d" % k, p, (0.009, 0.009, 0.024), grain_cols[k % 3], (0, math.radians(135 + (30 if k % 2 else -30)), 0))
bpy.context.view_layer.update()
kerbau_root = obj("GESER_Kerbau", None)
for o in list(bpy.data.collections["Kerbau"].objects):
    if o is not kerbau_root:
        o.parent = kerbau_root
kerbau_root.scale = (1.08, 1.08, 1.08)
kerbau_root.location, kerbau_root.rotation_euler = V((1.83, 7.9, H(7.9) - 0.02)), (0, 0, math.radians(-6))

# ============================================================ the village
group("Latar")
# A real village in metres: every object has its true size and stands on one terrain.
# Only the camera composes the icon.
CAM_D, CAM_H, FOV = 60.0 * 1.75 / 26.7, 1.5, 0.4265          # distance to the man, eye height, frame width per metre

def ground_z(x, y):
    return H(y)

def wm(u, v, d):
    """World point that the icon camera sees at pixel (u, v), d metres away."""
    return Vector(((u - 965) / 1932 * FOV * d, d - CAM_D, CAM_H - (v - 470) / 1932 * FOV * d))

class Build:
    """Collects many small parts into one mesh, so that it can be instanced thousands of times."""
    def __init__(self):
        self.v, self.f, self.m = [], [], []
    def add(self, verts, faces, mi):
        n = len(self.v)
        self.v += verts
        self.f += [tuple(i + n for i in f) for f in faces]
        self.m += [mi] * len(faces)
    def blade(self, base, mid, tip, width, mi, seg=5):
        verts = []
        for i in range(seg + 1):
            t = i / seg
            p = base * (1 - t) ** 2 + mid * 2 * t * (1 - t) + tip * t * t
            d = (mid - base) * (1 - t) + (tip - mid) * t
            side = d.cross(Vector((0, 0, 1)))
            if side.length < 1e-6:
                side = Vector((1, 0, 0))
            side = side.normalized() * width * (1 - t * 0.92) / 2
            verts += [p - side, p + side]
        self.add(verts, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(seg)], mi)
    def ball(self, c, size, mi, axis=None, lon=6, lat=3):
        rot = axis.normalized().to_track_quat("Z", "Y") if axis else None
        verts = [Vector((0, 0, -1))]
        for j in range(1, lat + 1):
            a = -math.pi / 2 + math.pi * j / (lat + 1)
            verts += [Vector((math.cos(a) * math.cos(2 * math.pi * i / lon), math.cos(a) * math.sin(2 * math.pi * i / lon),
                              math.sin(a))) for i in range(lon)]
        verts.append(Vector((0, 0, 1)))
        faces = [(0, 1 + (i + 1) % lon, 1 + i) for i in range(lon)]
        for j in range(lat - 1):
            a0 = 1 + j * lon
            faces += [(a0 + i, a0 + (i + 1) % lon, a0 + lon + (i + 1) % lon, a0 + lon + i) for i in range(lon)]
        top = len(verts) - 1
        faces += [(top - lon + i, top - lon + (i + 1) % lon, top) for i in range(lon)]
        out = []
        for v in verts:
            p = Vector((v.x * size[0], v.y * size[1], v.z * size[2]))
            out.append(c + (rot @ p if rot else p))
        self.add(out, faces, mi)
    def pipe(self, pts, radii, mi, n=8):
        verts = []
        for k, (p, r_) in enumerate(zip(pts, radii)):
            d = (pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]).normalized()
            a = d.cross(Vector((0, 1, 0))).normalized()
            b = d.cross(a)
            verts += [p + (a * math.cos(2 * math.pi * i / n) + b * math.sin(2 * math.pi * i / n)) * r_ for i in range(n)]
        faces = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i)
                 for k in range(len(pts) - 1) for i in range(n)]
        self.add(verts, faces, mi)
    def make(self, name, materials, smooth=True):
        me = bpy.data.meshes.new(name)
        me.from_pydata([tuple(v) for v in self.v], [], self.f)
        for m in materials:
            me.materials.append(m)
        me.polygons.foreach_set("material_index", self.m)
        me.polygons.foreach_set("use_smooth", [smooth] * len(self.f))
        me.update()
        return me

def put(name, me, pos, scale=1.0, rot=0.0):
    o = obj(name, me)
    o.location, o.scale, o.rotation_euler = pos, (scale,) * 3, (0, 0, rot)
    return o

def rnd(a, b):
    return random.uniform(a, b)

# ---- ground
grass_m = mat("tanah_sawah", image=noise_tex("lumpur", (156, 166, 60), (110, 132, 46)), scale=1.1, rough=0.95)
def terrain():
    def axis(lo, hi):
        out, v = [], lo
        while v < hi:
            out.append(v)
            v += 0.5 if -20 < v < 40 else 6.0
        return out + [hi]
    xs, ys = axis(-450, 450), axis(-300, 500)
    verts = [(x, y, ground_z(x, y) - 0.01) for y in ys for x in xs]
    n = len(xs)
    faces = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i)
             for j in range(len(ys) - 1) for i in range(n - 1)]
    mesh("medan", verts, faces, grass_m)
terrain()

# ---- rice plants, built one metre tall and scaled to their real height
leaf_a = mat("sawah_daun", (128, 164, 46), 0.7)
leaf_b = mat("sawah_daun2", (166, 180, 56), 0.7)
leaf_c = mat("sawah_daun3", (100, 140, 40), 0.7)
head_a = mat("sawah_gabah", (232, 184, 78), 0.5)
head_b = mat("sawah_gabah2", (204, 152, 58), 0.55)
RICE = [leaf_a, leaf_b, leaf_c, head_a, head_b]

def rice_proto(name, blades, width, spread, heads):
    B = Build()
    for k in range(blades):
        a, out, h = rnd(0, 6.283), rnd(0.35, 1.0) * spread, rnd(0.55, 1.0)
        base = Vector((math.cos(a) * rnd(0, 0.07), math.sin(a) * rnd(0, 0.07), 0))
        d = Vector((math.cos(a), math.sin(a), 0))
        B.blade(base, base + d * out * 0.2 + Vector((0, 0, h * 1.08)), base + d * out + Vector((0, 0, h * rnd(0.6, 0.95))),
                width * rnd(0.7, 1.3), k % 3)
    for k in range(heads):
        a, h = rnd(0, 6.283), rnd(0.74, 0.98)
        d = Vector((math.cos(a), math.sin(a), 0))
        p0, p1 = Vector((0, 0, 0)), d * 0.05 + Vector((0, 0, h * 1.12))
        p2 = d * rnd(0.2, 0.36) + Vector((0, 0, h * rnd(0.7, 0.84)))
        f = lambda t: p0 * (1 - t) ** 2 + p1 * 2 * t * (1 - t) + p2 * t * t
        B.pipe([f(i / 8) for i in range(9)], [width * 0.16] * 9, 1, 4)
        for i in range(22):
            t = 0.6 + 0.4 * i / 21
            axis_ = f(min(1, t + 0.02)) - f(t - 0.02)
            side = axis_.cross(Vector((0, 0, 1))).normalized() * (0.01 if i % 2 else -0.01)
            B.ball(f(t) + side, (0.0075, 0.0075, 0.02), 3 + (i + k) % 2, axis_ + side * 3, 5, 2)
    return B.make(name, RICE)

tall = [rice_proto("padi_tinggi_%d" % i, 56, 0.016, 0.34, 4 if i < 4 else 1) for i in range(6)]
low = [rice_proto("padi_rendah_%d" % i, 18, 0.042, 0.42, 3 if i < 2 else 0) for i in range(5)]

# ---- paddy parcels with dikes, planted all round
DIKE_X, DIKE_Y = (-17.0, -7.5, 12.5, 24.0), (3.3, 11.5, 24.0, 47.0, 68.0, 95.0)
TERRACE = (-10.5, 58.0, 8.5, 9.0)
TOP_Z = 0.55

def in_terrace(x, y, grow=1.0):
    cx, cy, rx, ry = TERRACE
    return ((x - cx) / (rx * grow)) ** 2 + ((y - cy) / (ry * grow)) ** 2 < 1

def blocked(x, y, gap):
    if in_terrace(x, y) or math.hypot(x - 6.0, y - 35.5) < 5.2 or math.hypot(x + 27, y - 20) < 5 or math.hypot(x - 29, y - 13) < 5:
        return True
    if abs(x) < 0.34 and -0.16 < y < 0.3:
        return True
    return any(abs(x - d) < gap for d in DIKE_X) or any(abs(y - d) < gap for d in DIKE_Y)

def near_height(x):
    side = min(1.0, max(0.0, (abs(x) - 0.22) / 0.42))
    return 0.3 + 0.52 * side ** 1.4

count = 0
def field(x0, x1, y0, y1, step, skip=None):
    global count
    for i in range(int((x1 - x0) / step)):
        for j in range(int((y1 - y0) / step)):
            x, y = x0 + i * step + rnd(-0.3, 0.3) * step, y0 + j * step + rnd(-0.3, 0.3) * step
            if skip and skip[0] <= x <= skip[1] and skip[2] <= y <= skip[3]:
                continue
            if blocked(x, y, 0.28):
                continue
            if y < 0.35 and abs(x) < 4.5:
                h, me = near_height(x) + rnd(-0.09, 0.06), random.choice(tall)
            elif 0.55 < x < 4.8 and y < 9.5:
                h, me = rnd(0.2, 0.34), random.choice(low)
            elif y < 3.0 and abs(x) < 4.5:
                h, me = rnd(0.4, 0.55), random.choice(tall)
            else:
                h, me = rnd(0.45, 0.75), random.choice(low if y > 9 else tall)
            put("padi_%d" % count, me, Vector((x, y, ground_z(x, y) - 0.02)), h if step < 1 else h * 1.35, rnd(0, 6.283))
            count += 1
field(-4.5, 4.5, -3.3, 3.0, 0.17)
field(-18, 18, -12, 34, 0.42, (-4.5, 4.5, -3.3, 3.0))
field(-60, 60, -45, 105, 1.35, (-18, 18, -12, 34))
for i in range(170):
    x, y = rnd(-1.7, 1.7), rnd(-1.9, -0.35)
    put("padi_kaki_%d" % i, random.choice(tall), Vector((x, y, ground_z(x, y))), near_height(x) + rnd(-0.08, 0.07),
        rnd(0, 6.283))

soil = mat("pematang", image=noise_tex("tanah_pematang", (142, 108, 68), (100, 76, 46)), scale=2.5, rough=0.95)
def dike(name, a, b):
    n = int((Vector(b) - Vector(a)).length / 0.8) + 2
    pts = []
    for k in range(n):
        x, y = a[0] + (b[0] - a[0]) * k / (n - 1), a[1] + (b[1] - a[1]) * k / (n - 1)
        if not in_terrace(x, y) and math.hypot(x - 6, y - 35.5) > 5:
            pts.append(Vector((x, y, ground_z(x, y) + 0.04)))
    if len(pts) > 1:
        tube(name, pts, 0.16, soil, smooth=False)
for i, x in enumerate(DIKE_X):
    dike("pematang_x%d" % i, (x, -40), (x, 100))
for i, y in enumerate(DIKE_Y):
    dike("pematang_y%d" % i, (-55, y), (55, y))

# ---- terraced hill, terraced all the way round, with a hut on top
paddy_t = mat("teras_atas", image=noise_tex("teras_hijau", (224, 234, 86), (162, 196, 54)), scale=2.0, rough=0.9)
paddy_y = mat("teras_kuning", image=noise_tex("teras_emas", (204, 182, 74), (146, 150, 50)), scale=2.0, rough=0.9)
bank = mat("teras_tebing", image=noise_tex("tebing", (150, 124, 66), (112, 100, 48)), scale=3.0, rough=0.95)
def terraces():
    cx, cy, rx, ry = TERRACE
    base, levels, n = -1.95, 6, 64
    step = (TOP_Z - base) / levels
    for k in range(levels):
        f = 1 - 0.12 * k
        ph = rnd(0, 6.28)
        ring_ = []
        for i in range(n):
            a = 2 * math.pi * i / n
            w = f * (1 + 0.06 * math.sin(3 * a + ph) + 0.035 * math.sin(7 * a + 2 * ph))
            ring_.append((cx + rx * w * math.cos(a), cy + ry * w * math.sin(a)))
        z0, z1 = base + k * step - (0.6 if k == 0 else 0.02), base + (k + 1) * step
        B = Build()
        verts = [Vector((x, y, z0)) for x, y in ring_] + [Vector((x, y, z1)) for x, y in ring_]
        B.add(verts, [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)], 0)
        B.add([Vector((x, y, z1)) for x, y in ring_], [tuple(range(n))], 1)
        obj("teras_%d" % k, B.make("teras_%d" % k, [bank, paddy_y if k % 2 else paddy_t], smooth=False))
        tube("bibir_%d" % k, [Vector((x, y, z1)) for x, y in ring_ + ring_[:1]], 0.05, bank, smooth=False)
        for i in range(n * 11):
            x, y = ring_[(i // 11) % n]
            x2, y2 = ring_[(i // 11 + 1) % n]
            t, inset = (i % 11) / 11, rnd(0.84, 1.01)
            px_, py_ = x + (x2 - x) * t, y + (y2 - y) * t
            put("padi_teras_%d_%d" % (k, i), random.choice(low), Vector((cx + (px_ - cx) * inset, cy + (py_ - cy) * inset, z1)),
                rnd(0.24, 0.44), rnd(0, 6.283))
terraces()

# ---- trees: palms and bananas with leaves all round
bark = mat("batang_kelapa", (132, 102, 68), 0.9)
ruas = mat("ruas", (96, 74, 48), 0.95)
leaf = mat("daun", (50, 100, 30), 0.6)
leaf2 = mat("daun_muda", (92, 130, 38), 0.6)
nut = mat("kelapa", (126, 112, 36), 0.6)
pisang_m = mat("daun_pisang", (104, 150, 46), 0.55)
PALM = [bark, ruas, leaf, leaf2, nut]

def palm_proto(name):
    B = Build()
    top = Vector((1.5, 0, 14))
    f = lambda u: Vector((0, 0, -1.0)) * (1 - u) ** 2 + Vector((-0.2, 0, 7.5)) * 2 * u * (1 - u) + top * u * u
    B.pipe([f(k / 14) for k in range(15)], [0.46 - 0.2 * k / 14 for k in range(15)], 0, 10)
    for k in range(1, 26):
        u = k / 26
        B.pipe([f(u), f(u + 0.008)], [(0.48 - 0.2 * u) * 1.13] * 2, 1, 10)
    for k in range(17):
        a = k * 2.4 + rnd(-0.2, 0.2)
        lift = rnd(-0.1, 1.0) if k < 12 else rnd(0.9, 1.5)
        L = rnd(5.2, 6.8)
        d = Vector((math.cos(a), math.sin(a), 0))
        mid = top + d * L * 0.55 + Vector((0, 0, L * 0.55 * lift + 0.6))
        tip = top + d * L + Vector((0, 0, L * (lift * 0.45 - 0.5)))
        g = lambda u: top * (1 - u) ** 2 + mid * 2 * u * (1 - u) + tip * u * u
        B.pipe([g(i / 10) for i in range(11)], [0.075 - 0.006 * i for i in range(11)], 3, 4)
        side = d.cross(Vector((0, 0, 1)))
        for i in range(2, 30):
            u = i / 30
            along = (g(u + 0.02) - g(u - 0.02)).normalized()
            span = 2.0 * math.sin(math.pi * (u * 0.82 + 0.12))
            for sgn in (-1, 1):
                end = g(u) + side * sgn * span * 0.75 + along * span * 0.6 + Vector((0, 0, -span * rnd(0.35, 0.6)))
                B.blade(g(u), g(u).lerp(end, 0.45) + Vector((0, 0, span * 0.22)), end, 0.2, 2 if (i + k) % 3 else 3, 4)
    for k in range(6):
        a = k * 1.05
        B.ball(top + Vector((0.55 * math.cos(a), 0.55 * math.sin(a), -0.75 - 0.2 * (k % 2))), (0.42, 0.42, 0.5), 4, None, 10, 6)
    return B.make(name, PALM)

def banana_proto(name):
    B = Build()
    B.pipe([Vector((0, 0, -0.2)), Vector((0.1, 0, 1.6)), Vector((0.15, 0, 3.2))], [0.32, 0.26, 0.15], 0, 8)
    for k in range(11):
        a = k * 2.4
        d, L = Vector((math.cos(a), math.sin(a), 0)), rnd(2.6, 3.8)
        base = Vector((0.15, 0, rnd(2.4, 3.3)))
        mid, tip = base + d * L * 0.45 + Vector((0, 0, L * 0.75)), base + d * L + Vector((0, 0, L * rnd(-0.1, 0.45)))
        g = lambda u: base * (1 - u) ** 2 + mid * 2 * u * (1 - u) + tip * u * u
        side = d.cross(Vector((0, 0, 1)))
        verts = []
        for i in range(13):
            u = i / 12
            w = 0.62 * math.sin(math.pi * min(0.97, u * 0.9 + 0.06)) if i > 1 else 0.05
            sag = Vector((0, 0, -w * 0.35))
            verts += [g(u) + side * w + sag, g(u), g(u) - side * w + sag]
        faces = []
        for i in range(12):
            j = i * 3
            faces += [(j, j + 1, j + 4, j + 3), (j + 1, j + 2, j + 5, j + 4)]
        B.add(verts, faces, 1)
    return B.make(name, [bark, pisang_m])

palms = [palm_proto("kelapa_%d" % i) for i in range(3)]
bananas = [banana_proto("pisang_%d" % i) for i in range(3)]

def palm_to(tag, x, y, crown_z, rot):
    k = max(0.25, (crown_z - ground_z(x, y)) / 14)
    put("pohon_kelapa_" + tag, random.choice(palms),
        Vector((x - 1.5 * k * math.cos(rot), y - 1.5 * k * math.sin(rot), ground_z(x, y))), k, rot)

# the palms that show in the icon
for i, (u, v, d) in enumerate(((140, 290, 72), (60, 470, 105), (1440, 390, 60),
                               (1660, 200, 56), (1905, 300, 50), (1300, 560, 98))):
    p = wm(u, v, d)
    palm_to(str(i), p.x, p.y, p.z, rnd(0, 6.283))
for i, (x, y, k) in enumerate(((2.3, 37.5, 0.62), (1.6, 33.0, 0.42), (10.2, 34.0, 0.62), (9.6, 39.5, 0.5),
                               (3.0, 40.5, 0.55))):
    put("pisang_rumah_%d" % i, random.choice(bananas), Vector((x, y, ground_z(x, y))), k, rnd(0, 6.283))

def in_view(x, y):
    return y < 105 and abs(x) < max(0.0, y + 4) * 0.3 + 7

placed = 0
while placed < 110:
    a, rad = rnd(0, 6.283), rnd(30, 170)
    x, y = rad * math.cos(a), 20 + rad * math.sin(a)
    if in_view(x, y) or in_terrace(x, y, 1.3) or (y > 0 and -0.14 < x / (y + 4) < 0.11):
        continue
    palm_to("acak_%d" % placed, x, y, ground_z(x, y) + rnd(6, 13), rnd(0, 6.283))
    if placed % 3 == 0:
        put("pisang_acak_%d" % placed, random.choice(bananas), Vector((x + 2, y - 1, ground_z(x + 2, y - 1))), rnd(0.5, 0.8),
            rnd(0, 6.283))
    placed += 1

# ---- forest and mountains all the way round
tree_m = mat("rimbun", (66, 110, 46), 0.9)
tree_l = mat("rimbun_muda", (98, 134, 52), 0.9)
def tree_proto(name):
    B = Build()
    B.ball(Vector((0, 0, 0.5)), (0.8, 0.8, 0.65), 0, None, 10, 6)
    for k in range(70):
        a, b = rnd(0, 6.283), rnd(-0.3, 1.45)
        p = Vector((math.cos(a) * math.cos(b) * 0.85, math.sin(a) * math.cos(b) * 0.85, 0.55 + math.sin(b) * 0.68))
        B.ball(p, (0.24, 0.24, 0.19), 0 if k % 3 else 1, None, 6, 3)
    return B.make(name, [tree_m, tree_l])
trees = [tree_proto("pohon_%d" % i) for i in range(4)]
placed = 0
while placed < 1300:
    a, rad = rnd(0, 6.283), rnd(80, 280)
    x, y = rad * math.cos(a), 20 + rad * math.sin(a)
    if (in_view(x, y)) or in_terrace(x, y, 1.6):
        continue
    put("pohon_%d" % placed, random.choice(trees), Vector((x, y, ground_z(x, y) - 0.2)), rnd(1.6, 3.8), rnd(0, 6.283))
    placed += 1
hill_m = mat("bukit", (96, 134, 100), 1.0)
for i in range(20):
    a = 2 * math.pi * i / 20 + rnd(-0.1, 0.1)
    x, y = 340 * math.cos(a), 20 + 340 * math.sin(a)
    rx, rz = rnd(60, 100), rnd(9, 24)
    base = ground_z(x, y) - 2
    ball("bukit_%d" % i, Vector((x, y, base)), (rx, rx * 0.7, rz), hill_m)
    for k in range(120):
        b, c = rnd(0, 6.283), math.asin(rnd(0.12, 0.99))
        put("hutan_%d_%d" % (i, k), random.choice(trees),
            Vector((x + rx * math.cos(b) * math.cos(c), y + rx * 0.7 * math.sin(b) * math.cos(c), base + rz * math.sin(c) - 1)),
            rnd(3.0, 6.0), rnd(0, 6.283))

# ---- houses, complete on every side
def weave_tex():
    n = 256
    yy, xx = np.mgrid[0:n, 0:n]
    block = ((xx // 32) + (yy // 32)) % 2
    strip = np.where(block == 0, yy % 11, xx % 11)
    shade = 0.55 + 0.45 * np.sin(np.pi * (strip + 0.5) / 11)
    base_ = np.where(block[..., None] == 0, np.array((214, 180, 118)), np.array((180, 144, 90)))
    return image_from("gedek", (base_ * shade[..., None]).astype(np.float32))
wall = mat("anyaman", image=weave_tex(), scale=0.62, rough=0.85)
wood = mat("kayu", (104, 70, 42), 0.8)
wood_d = mat("kayu_tua", (66, 44, 28), 0.85)
tile = mat("genteng", (172, 94, 60), 0.85)
tile_d = mat("genteng_tua", (100, 56, 40), 0.9)
bambu = mat("pagar_bambu", (178, 146, 86), 0.7)

group("Rumah")

def house(tag, pos, yaw, k):
    """Stilt house: floor, four walls, both gables, two roof slopes, porch, stairs. Front faces -y."""
    root = obj("GESER_" + tag, None)
    root.location, root.rotation_euler, root.scale = pos, (0, 0, yaw), (k, k, k)
    before = set(col.objects)
    def bx(name, c, size, m, rot=(0, 0, 0), round_=0.08):
        return box("%s_%s" % (tag, name), Vector(c), size, m, round_, rot)
    def pole(name, a, b, r_, m):
        return tube("%s_%s" % (tag, name), [Vector(a), Vector(b)], r_, m, smooth=False)
    W, D, F, T, R = 4.0, 5.0, 2.0, 6.6, 10.4
    for i, x in enumerate((-3.8, 0, 3.8)):
        for j, y in enumerate((-7.3, -5.0, 0.0, 4.8)):
            pole("tiang_%d_%d" % (i, j), (x, y, -0.6), (x, y, F), 0.22, wood_d)
            bx("umpak_%d_%d" % (i, j), (x, y, 0.1), (0.8, 0.8, 0.5), mat("batu", (132, 124, 112), 0.95))
    bx("lantai", (0, -1.2, F), (2 * W + 0.6, 2 * D + 3.0, 0.35), wood)
    for i in range(17):
        bx("papan_%d" % i, (-4.0 + i * 0.5, -6.35, F + 0.2), (0.44, 2.4, 0.08), wood_d if i % 3 == 0 else wood)
    mid = (F + T) / 2
    bx("dinding_depan", (0, -D, mid), (2 * W, 0.25, T - F), wall)
    bx("dinding_belakang", (0, D, mid), (2 * W, 0.25, T - F), wall)
    for s_ in (-1, 1):
        bx("dinding_sisi%d" % s_, (s_ * W, 0, mid), (0.25, 2 * D, T - F), wall)
        for y in (-D, 0, D):
            pole("rangka_%d_%d" % (s_, y), (s_ * (W + 0.1), y, F), (s_ * (W + 0.1), y, T), 0.17, wood)
        for z in (F + 0.3, T - 0.1):
            pole("balok_sisi_%d_%d" % (s_, int(z)), (s_ * (W + 0.14), -D, z), (s_ * (W + 0.14), D, z), 0.13, wood)
    for y in (-D - 0.14, D + 0.14):
        for z in (F + 0.3, T - 0.1):
            pole("balok_muka_%d_%d" % (int(y), int(z)), (-W, y, z), (W, y, z), 0.13, wood)
    bx("pintu", (-1.0, -D - 0.16, F + 1.9), (1.7, 0.14, 3.7), wood_d)
    bx("kusen", (-1.0, -D - 0.12, F + 2.0), (2.1, 0.12, 4.1), wood)
    for n_, (x, y, turn) in enumerate(((2.0, -D - 0.16, 0), (-2.0, D + 0.16, 0), (2.0, D + 0.16, 0), (W + 0.16, -1.8, 1),
                                       (W + 0.16, 2.4, 1), (-W - 0.16, 0.4, 1))):
        size = (0.14, 1.45, 1.5) if turn else (1.45, 0.14, 1.5)
        bx("jendela_%d" % n_, (x, y, F + 2.5), size, wood_d)
        frame = (0.1, 1.85, 1.9) if turn else (1.85, 0.1, 1.9)
        bx("bingkai_%d" % n_, (x - (0.05 * np.sign(x) if turn else 0), y - (0 if turn else 0.05 * np.sign(y)), F + 2.5), frame,
           wood)
        if turn and x > 0:
            bx("daun_jendela_%d" % n_, (x + 0.55, y, F + 2.9), (0.12, 1.75, 1.8), wood, (0, -0.7, 0))
        out_x, out_y = (np.sign(x) * 0.1, 0) if turn else (0, np.sign(y) * 0.1)
        for k_ in (-0.45, 0, 0.45):
            a_ = (x + out_x + (0 if turn else k_), y + out_y + (k_ if turn else 0))
            pole("jeruji_jendela_%d_%d" % (n_, int(k_ * 10)), (*a_, F + 1.75), (*a_, F + 3.25), 0.055, wood)
        e_ = (0, 0.95) if turn else (0.95, 0)
        for dz in (1.5, 3.5):
            pole("ambang_%d_%d" % (n_, int(dz)), (x + out_x - e_[0], y + out_y - e_[1], F + dz),
                 (x + out_x + e_[0], y + out_y + e_[1], F + dz), 0.11, wood_d)
    for s_ in (-1, 1):
        for i_, y in enumerate((-3.4, -0.2, 1.1, 3.9)):
            pole("bilah_sisi_%d_%d" % (s_, i_), (s_ * (W + 0.17), y, F), (s_ * (W + 0.17), y, T), 0.075, wood)
        for z in (F + 1.35, F + 3.75):
            pole("palang_sisi_%d_%d" % (s_, int(z)), (s_ * (W + 0.16), -D, z), (s_ * (W + 0.16), D, z), 0.07, wood)
        for y in (-D - 0.17, D + 0.17):
            pole("bilah_muka_%d_%d" % (s_, int(y)), (s_ * 3.3, y, F), (s_ * 3.3, y, T), 0.075, wood)
    for y in (-D, D):
        verts = [Vector((-W, y - 0.1, T)), Vector((W, y - 0.1, T)), Vector((0, y - 0.1, R - 0.35))]
        verts += [v + Vector((0, 0.2, 0)) for v in verts]
        mesh("%s_gevel_%d" % (tag, int(y)), verts, [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)],
             wall, smooth=False)
    E, ZE, Y0, Y1 = 5.3, 6.25, -D - 1.1, D + 1.1
    for s_ in (-1, 1):
        ridge_a, ridge_b = Vector((0, Y0, R)), Vector((0, Y1, R))
        eave_a, eave_b = Vector((s_ * E, Y0, ZE)), Vector((s_ * E, Y1, ZE))
        mesh("%s_atap_%d" % (tag, s_), [ridge_a, ridge_b, eave_b, eave_a], [(0, 1, 2, 3)], tile_d, smooth=False)
        cols, rows = 26, 9
        for c in range(cols + 1):
            y = Y0 + (Y1 - Y0) * c / cols
            top_, bot = Vector((0, y, R)), Vector((s_ * E, y, ZE))
            for r_ in range(rows):
                p0, p1 = top_.lerp(bot, r_ / rows), top_.lerp(bot, (r_ + 1.15) / rows)
                pole("gtg_%d_%d_%d" % (s_, c, r_), tuple(p0 + Vector((0, 0, 0.08))), tuple(p1 + Vector((0, 0, 0.24))), 0.19, tile)
        for y in (Y0 - 0.05, Y1 + 0.05):
            pole("lis_%d_%d" % (s_, int(y)), (0, y, R + 0.15), (s_ * (E + 0.15), y, ZE), 0.2, wood_d)
    pole("bubungan", (0, Y0 - 0.2, R + 0.3), (0, Y1 + 0.2, R + 0.3), 0.33, tile_d)
    pa, pb, pc, pd = Vector((-5.0, -D, 6.35)), Vector((5.0, -D, 6.35)), Vector((5.0, -8.3, 5.0)), Vector((-5.0, -8.3, 5.0))
    mesh(tag + "_atap_teras", [pa, pb, pc, pd], [(0, 1, 2, 3)], tile_d, smooth=False)
    for c in range(24):
        t = c / 23
        for r_ in range(4):
            p0 = pa.lerp(pb, t).lerp(pd.lerp(pc, t), r_ / 4)
            p1 = pa.lerp(pb, t).lerp(pd.lerp(pc, t), (r_ + 1.12) / 4)
            pole("gtt_%d_%d" % (c, r_), tuple(p0 + Vector((0, 0, 0.07))), tuple(p1 + Vector((0, 0, 0.22))), 0.19, tile)
    for x in (-3.8, 3.8):
        pole("tiang_teras_%d" % x, (x, -7.3, F), (x, -7.3, 5.4), 0.18, wood)
    for x0, x1, y0, y1 in ((-4.2, -2.4, -7.5, -7.5), (0.4, 4.2, -7.5, -7.5), (-4.2, -4.2, -7.5, -5.1), (4.2, 4.2, -7.5, -5.1)):
        pole("pegangan_%d_%d" % (int(x0 * 10), int(x1 * 10)), (x0, y0, F + 1.5), (x1, y1, F + 1.5), 0.13, wood)
        n_ = int(max(abs(x1 - x0), abs(y1 - y0)) / 0.42) + 1
        for i in range(n_ + 1):
            x, y = x0 + (x1 - x0) * i / n_, y0 + (y1 - y0) * i / n_
            pole("jeruji_%d_%d_%d" % (int(x0 * 10), int(x1 * 10), i), (x, y, F), (x, y, F + 1.5), 0.07, wood)
    for i in range(6):
        bx("tangga_%d" % i, (-1.0, -7.7 - i * 0.5, F - 0.1 - i * 0.38), (2.4, 0.55, 0.18), wood)
    for x in (-2.25, 0.25):
        pole("tangga_sisi_%d" % int(x * 4), (x, -7.5, F), (x, -10.4, -0.2), 0.14, wood_d)
    bpy.context.view_layer.update()
    for o in set(col.objects) - before:
        o.parent = root

house("Rumah", Vector((6.1, 36.0, ground_z(6.1, 36.0))), math.radians(-32), 0.46)
house("RumahKiri", Vector((-27.0, 20.0, ground_z(-27.0, 20.0))), math.radians(70), 0.42)
house("RumahKanan", Vector((29.0, 13.0, ground_z(29.0, 13.0))), math.radians(-105), 0.42)
house("Gubuk", Vector((-10.2, 57.0, TOP_Z)), math.radians(18), 0.19)

group("Latar_Desa")
def fence(name, pts):
    for s_, (a, b) in enumerate(zip(pts, pts[1:])):
        a, b = Vector((*a, 0)), Vector((*b, 0))
        n_ = int((b - a).length / 0.3) + 1
        line = [a.lerp(b, i / n_) for i in range(n_ + 1)]
        line = [Vector((p.x, p.y, ground_z(p.x, p.y))) for p in line]
        for i, p in enumerate(line):
            tube("%s_t_%d_%d" % (name, s_, i), [p, p + Vector((rnd(-0.03, 0.03), 0, rnd(0.75, 0.9)))], 0.04, bambu, smooth=False)
        for h_ in (0.35, 0.65):
            tube("%s_b_%d_%d" % (name, s_, int(h_ * 10)), [p + Vector((0, -0.04, h_)) for p in line], 0.033, bambu, smooth=False)
fence("pagar", [(2.4, 40), (1.9, 33), (3.6, 31.0), (5.0, 30.6)])
fence("pagar_kanan", [(8.2, 30.6), (10.6, 32), (10.9, 40)])
yard = mat("halaman", image=noise_tex("tanah_halaman", (170, 132, 82), (136, 104, 62)), scale=2.5, rough=0.95)
def patch_ground(name, pts, width):
    verts, faces = [], []
    for k, (x, y) in enumerate(pts):
        for s_ in (-1, 1):
            verts.append(Vector((x + s_ * width, y, ground_z(x + s_ * width, y) + 0.04)))
        if k:
            faces.append((2 * k - 2, 2 * k - 1, 2 * k + 1, 2 * k))
    mesh(name, verts, faces, yard)
patch_ground("halaman", [(6.0, 31.5 + k) for k in range(0, 9)], 3.0)
patch_ground("jalan", [(6.6 - 0.3 * k, 31.5 - k) for k in range(0, 6)], 0.5)


# ============================================================ rig: parts follow bones
bpy.context.view_layer.update()
group("Rig")
arm = obj("rig_orang", bpy.data.armatures.new("rig_orang"))
arm.show_in_front = True
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
def bone(name, a, b, parent=None):
    e = arm.data.edit_bones.new(name)
    e.head, e.tail = a, b
    if parent:
        e.parent = arm.data.edit_bones[parent]
bone("badan", V((0, 0, 0.45)), V((0, 0, 1.04)))
bone("kepala", V((0, 0, 1.05)), V((0, 0, 1.55)), "badan")
for side, x in (("kiri", -0.125), ("kanan", 0.125)):
    sh, el, wr = ARM[side]
    bone("lengan_atas_" + side, sh, el, "badan")
    bone("lengan_bawah_" + side, el, wr, "lengan_atas_" + side)
    bone("tangan_" + side, wr, wr + (wr - el).normalized() * 0.14, "lengan_bawah_" + side)
    bone("kaki_" + side, V((x, 0, 0.42)), V((x, 0, 0.05)), "badan")
bpy.ops.object.mode_set(mode="OBJECT")
bpy.context.view_layer.update()

def follow(o, name):
    world_m = o.matrix_world.copy()
    pb = arm.pose.bones[name]
    o.parent, o.parent_type, o.parent_bone = arm, "BONE", name
    o.matrix_parent_inverse = (pb.matrix @ Matrix.Translation((0, pb.length, 0))).inverted()
    o.matrix_world = world_m

HEAD_PARTS = ("kepala", "rambut", "peci", "mata", "kelopak_k", "alis_k", "kerut", "mulut", "sudut", "dagu", "kumis")
for o in list(bpy.data.collections["Karakter"].objects):
    n = o.name
    if n.startswith("lengan_"):
        side = n.split("_")[1].split(".")[0]
        sh, el, wr = ARM[side]
        up, low = o.vertex_groups.new(name="lengan_atas_" + side), o.vertex_groups.new(name="lengan_bawah_" + side)
        for v in o.data.vertices:
            t = min(1.0, max(0.0, 0.5 + ((v.co - (sh + el) / 2).length - (v.co - (el + wr) / 2).length) / 0.16))
            up.add([v.index], 1 - t, "REPLACE")
            low.add([v.index], t, "REPLACE")
        o.modifiers.new("Tulang", "ARMATURE").object = arm
        o.parent = arm
    elif n.startswith(("paha", "kaki_sandal")):
        follow(o, "kaki_" + ("kanan" if "kanan" in n else "kiri"))
    else:
        follow(o, "kepala" if n.startswith(HEAD_PARTS) else "badan")
for o in list(bpy.data.collections["Tangan"].objects):
    follow(o, "tangan_kanan" if o.name.startswith("tangan_kanan") else "tangan_kiri")
bundle = obj("GESER_Padi", None)
bundle.location, bundle.empty_display_size = GRIP_UP, 0.1
bpy.context.view_layer.update()
for o in list(bpy.data.collections["Padi"].objects):
    o.parent = bundle
    o.matrix_parent_inverse = bundle.matrix_world.inverted()
follow(bundle, "tangan_kiri")

# ============================================================ distance haze on the landscape
SUN_DIR = V((-12.0, 60.0, 6.8)).normalized()                      # where the glow sits in the sky
def add_mist(m, near, far_, amount):
    nt = m.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    cd, mr, em, mix, geo, dot_, pw_, col_, boost, fac = (nt.nodes.new(t) for t in (
        "ShaderNodeCameraData", "ShaderNodeMapRange", "ShaderNodeEmission", "ShaderNodeMixShader", "ShaderNodeNewGeometry",
        "ShaderNodeVectorMath", "ShaderNodeMath", "ShaderNodeMix", "ShaderNodeMath", "ShaderNodeMath"))
    mr.inputs["From Min"].default_value, mr.inputs["From Max"].default_value = near, far_
    mr.inputs["To Min"].default_value, mr.inputs["To Max"].default_value = 0.0, amount
    dot_.operation, pw_.operation, boost.operation, fac.operation = "DOT_PRODUCT", "POWER", "MULTIPLY_ADD", "MULTIPLY"
    dot_.inputs[1].default_value = -SUN_DIR
    pw_.inputs[1].default_value, pw_.use_clamp = 30, True
    boost.inputs[1].default_value, boost.inputs[2].default_value = 0.6, 1.0
    fac.use_clamp, col_.data_type = True, "RGBA"
    col_.inputs[6].default_value = (*lin((172, 204, 218)), 1)
    col_.inputs[7].default_value = (*lin((246, 226, 176)), 1)
    nt.links.new(geo.outputs["Incoming"], dot_.inputs[0])
    nt.links.new(dot_.outputs["Value"], pw_.inputs[0])
    nt.links.new(pw_.outputs[0], col_.inputs[0])
    nt.links.new(col_.outputs[2], em.inputs["Color"])
    nt.links.new(pw_.outputs[0], boost.inputs[0])
    nt.links.new(cd.outputs["View Distance"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], fac.inputs[0])
    nt.links.new(boost.outputs[0], fac.inputs[1])
    nt.links.new(fac.outputs[0], mix.inputs["Fac"])
    nt.links.new(bsdf(m).outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
for _name in ("tanah_sawah", "sawah_daun", "sawah_daun2", "sawah_daun3", "sawah_gabah", "sawah_gabah2", "teras_atas",
              "teras_kuning", "teras_tebing", "batang_kelapa", "ruas", "daun", "daun_muda", "kelapa", "daun_pisang",
              "rimbun", "rimbun_muda", "bukit", "anyaman", "kayu", "kayu_tua", "genteng", "genteng_tua", "pagar_bambu",
              "halaman", "batu", "pematang"):
    add_mist(mats[_name], 28.0, 260.0, 0.6)

# ============================================================ sky: gradient, soft clouds, sun glow
world = bpy.data.worlds.new("langit")
scene.world = world
world.use_nodes = True
nt = world.node_tree
bg = next(n for n in nt.nodes if n.type == "BACKGROUND")
tc, sep, ramp, mp, noise, cr, mx, dot_, pw_, sc_, add_ = (nt.nodes.new(t) for t in (
    "ShaderNodeTexCoord", "ShaderNodeSeparateXYZ", "ShaderNodeValToRGB", "ShaderNodeMapping", "ShaderNodeTexNoise",
    "ShaderNodeValToRGB", "ShaderNodeMix", "ShaderNodeVectorMath", "ShaderNodeMath", "ShaderNodeVectorMath",
    "ShaderNodeVectorMath"))
nt.links.new(tc.outputs["Generated"], sep.inputs[0])
nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
els = ramp.color_ramp.elements
els[0].position, els[0].color = 0.0, (*lin((178, 214, 244)), 1)
els[1].position, els[1].color = 0.05, (*lin((124, 186, 240)), 1)
e = els.new(0.14)
e.color = (*lin((88, 148, 226)), 1)
mx.data_type = "RGBA"
mp.inputs["Scale"].default_value = (5, 5, 16)
noise.inputs["Scale"].default_value, noise.inputs["Detail"].default_value, noise.inputs["Roughness"].default_value = 1.0, 9, 0.68
cr.color_ramp.elements[0].position, cr.color_ramp.elements[1].position = 0.54, 0.88
nt.links.new(tc.outputs["Generated"], mp.inputs["Vector"])
nt.links.new(mp.outputs["Vector"], noise.inputs["Vector"])
nt.links.new(noise.outputs["Fac"], cr.inputs["Fac"])
nt.links.new(cr.outputs["Color"], mx.inputs[0])
nt.links.new(ramp.outputs["Color"], mx.inputs[6])
mx.inputs[7].default_value = (*lin((252, 250, 246)), 1)
dot_.operation, pw_.operation, sc_.operation, add_.operation = "DOT_PRODUCT", "POWER", "SCALE", "ADD"
dot_.inputs[1].default_value = SUN_DIR
pw_.inputs[1].default_value, pw_.use_clamp = 34, True
sc_.inputs[0].default_value = (1.15, 0.9, 0.52)
nt.links.new(tc.outputs["Generated"], dot_.inputs[0])
nt.links.new(dot_.outputs["Value"], pw_.inputs[0])
nt.links.new(pw_.outputs[0], sc_.inputs["Scale"])
nt.links.new(mx.outputs[2], add_.inputs[0])
nt.links.new(sc_.outputs[0], add_.inputs[1])
nt.links.new(add_.outputs[0], bg.inputs["Color"])
bg.inputs["Strength"].default_value = 0.72

# ============================================================ one set of lights
group("Kamera_Lampu")
def sun(name, direction, energy, colour, angle):
    l = bpy.data.lights.new(name, "SUN")
    l.energy, l.color, l.angle = energy, colour, math.radians(angle)
    o = obj(name, l)
    o.rotation_euler = V(direction).to_track_quat("Z", "Y").to_euler()
sun("matahari", (-0.78, -0.44, 0.45), 3.5, (1.0, 0.85, 0.64), 14)      # warm key, high front left
sun("tepi", (-0.55, 0.62, 0.56), 3.6, (1.0, 0.76, 0.42), 5)          # golden rim, high back left
sun("isi", (0.55, -0.8, 0.22), 1.05, (0.85, 0.9, 1.0), 60)            # soft sky fill from the right

# ============================================================ camera: the only thing that composes the icon
CAM_D, CAM_H = 60.0 * 1.75 / 26.7, 1.5
cam = bpy.data.cameras.new("kamera_icon")
cam.sensor_width = 36
cam.lens = 36 * CAM_D / (0.4265 * CAM_D)
cam.shift_y = -(966 - 470) / 1932
cam.clip_end = 2000
cam.dof.use_dof = True
cam.dof.focus_distance = CAM_D - 0.22
cam.dof.aperture_fstop = 22.0
co = obj("kamera_icon", cam)
co.location, co.rotation_euler = (0, -CAM_D, CAM_H), (math.radians(90), 0, 0)
scene.camera = co

# ============================================================ render
scene.render.engine = "CYCLES"
scene.cycles.samples = int(os.environ.get("SAMPLES", "128"))
scene.cycles.use_denoising = True
prefs = bpy.context.preferences.addons["cycles"].preferences
for kind in ("OPTIX", "CUDA", "HIP", "ONEAPI"):
    try:
        prefs.compute_device_type = kind
    except TypeError:
        continue
    prefs.get_devices()
    if any(d.type == kind for d in prefs.devices):
        for d in prefs.devices:
            d.use = d.type == kind
        scene.cycles.device = "GPU"
        break
scene.view_settings.view_transform = "Standard"
try:
    scene.view_settings.look = "Medium High Contrast"
except TypeError:
    pass
scene.view_settings.exposure = 0.34
size = int(os.environ.get("ICON_SIZE", "1024"))
scene.render.resolution_x = scene.render.resolution_y = size
scene.render.filepath = os.path.join(HERE, "icon_juragan_render.png")
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "icon_juragan.blend"), compress=True)
bpy.ops.render.render(write_still=True)

def bloom(path):
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size
    a = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(a)
    a = a.reshape(h, w, 4)
    glow = np.clip(a[..., :3] - 0.82, 0, None) * np.array((1.0, 0.86, 0.6), np.float32)
    k = max(3, w // 60)
    for _ in range(3):
        for ax in (0, 1):
            pad = [(k + 1, k) if i == ax else (0, 0) for i in range(3)]
            c = np.cumsum(np.pad(glow, pad, mode="edge"), axis=ax, dtype=np.float64)
            n = glow.shape[ax]
            glow = ((np.take(c, range(2 * k + 1, 2 * k + 1 + n), ax) - np.take(c, range(n), ax)) / (2 * k + 1)).astype(np.float32)
    a[..., :3] = 1 - (1 - a[..., :3]) * (1 - np.clip(glow * 1.5, 0, 0.9))
    img.pixels.foreach_set(a.ravel())
    img.filepath_raw, img.file_format = path, "PNG"
    img.save()
bloom(scene.render.filepath)

side = os.environ.get("SIDE_VIEW")
if side:
    cam.lens, cam.shift_y, cam.dof.use_dof = 33, 0, False
    scene.cycles.samples = 32
    scene.render.resolution_x = scene.render.resolution_y = 800
    for tag, eye, target in (("depan", (-1.6, -2.6, 1.75), (0, 0, 0.9)), ("samping", (3.1, -0.3, 1.5), (0, 0, 0.9)),
                             ("kerbau", (-1.2, 3.6, 0.9), (1.8, 7.6, -0.3)), ("atas", (-3, -10, 17), (0, 17, -1))):
        eye, target = V(eye), V(target)
        cam.lens = 50 if tag != "atas" else 33
        co.location, co.rotation_euler = eye, (eye - target).to_track_quat("Z", "Y").to_euler()
        scene.render.filepath = side + "_" + tag + ".png"
        bpy.ops.render.render(write_still=True)
print("DONE", len(scene.objects), "objek")
