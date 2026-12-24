# The Juragan Desa icon as a 3D village in real metres (man 1.75 m, adult buffalo, stilt house), built from scratch.
# Only the camera "kamera_icon" composes the icon; the world holds up from any other angle.
# Run: blender --background --python assets/blender/icon_juragan.py
# Env: ICON_SIZE, SAMPLES, SIDE_VIEW=<path prefix> to also render four other angles. Rerunning overwrites the .blend.
import bpy, bmesh, math, random, os
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
random.seed(7)
D, HORIZON_PY = 60.0, 560.0
HZ = (966 - HORIZON_PY) / 100

ZG = 0.0
KEYS = [(-400, 0.0), (2.6, 0.0), (3.9, -0.55), (6.0, -1.15), (9.0, -1.2), (14.0, -1.55), (30.0, -1.9), (50.0, -1.9),
        (70.0, -1.7), (120.0, -1.2), (600.0, -1.0)]
def H(y):
    return float(np.interp(y, [k[0] for k in KEYS], [k[1] for k in KEYS]))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def P(px, py, y=0.0):
    """World point at depth y that the camera sees at pixel (px, py)."""
    k = (D + y) / D
    return Vector(((px - 966) / 100 * k, y, HZ + (HORIZON_PY - py) / 100 * k))

def S(pixels, y=0.0):
    return pixels / 100 * (D + y) / D

def q(u, v, y):
    """World point for a pixel of the final framing (the first, wider icon)."""
    return P(968 + (u - 965) / 0.755, 706 + (v - 645) / 0.755, y)

def qs(pixels, y):
    return S(pixels / 0.755, y)

col = None
def group(name):
    global col
    col = bpy.data.collections.new(name)
    scene.collection.children.link(col)

def lin(c):
    return tuple(((v / 255) / 12.92 if v / 255 <= 0.04045 else (((v / 255) + 0.055) / 1.055) ** 2.4) for v in c)

mats = {}
def mat(name, rgb=None, rough=0.65, metal=0.0, image=None, scale=0.25, emit=0.0):
    if name in mats:
        return mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if rgb:
        b.inputs["Base Color"].default_value = (*lin(rgb), 1)
        if emit:
            b.inputs["Emission Color"].default_value = (*lin(rgb), 1)
            b.inputs["Emission Strength"].default_value = emit
    if image:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        mp = nt.nodes.new("ShaderNodeMapping")
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = image
        t.projection = "BOX"
        t.projection_blend = 0.25
        mp.inputs["Scale"].default_value = (scale, scale, scale)
        nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
        nt.links.new(mp.outputs["Vector"], t.inputs["Vector"])
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    mats[name] = m
    return m

def image_from(name, arr):
    n = arr.shape[0]
    img = bpy.data.images.new(name, n, n, alpha=True)
    rgba = np.ones((n, n, 4), np.float32)
    rgba[..., :3] = arr / 255
    img.pixels.foreach_set(rgba.ravel())
    img.pack()
    return img

def batik():
    n = 1024
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    a = np.zeros((n, n, 3), np.float32) + (190, 60, 24)
    swirl = np.sin(xx / 17 + 3 * np.sin(yy / 41)) * np.sin(yy / 19 + 3 * np.sin(xx / 37))
    a[swirl > 0.45] = (204, 100, 32)
    a[np.abs(swirl) < 0.03] = (232, 170, 66)
    def stamp(cx, cy, r, petals, colour, rot=0.0):
        dx = (xx - cx + n / 2) % n - n / 2
        dy = (yy - cy + n / 2) % n - n / 2
        d = np.hypot(dx, dy)
        edge = r * (0.55 + 0.45 * np.abs(np.cos(petals / 2 * (np.arctan2(dy, dx) + rot))))
        a[d < edge + 7] = (234, 178, 72)
        a[d < edge] = colour
    for i in range(4):
        for j in range(4):
            cx, cy = i * 256 + (j % 2) * 128, j * 256
            for k in range(3):
                ang = k * 2.1 + i + j
                stamp(cx + 105 * math.cos(ang), cy + 105 * math.sin(ang), 42, 2, (150, 100, 44), -ang)
            stamp(cx, cy, 82, 7, (188, 46, 30), i)
            stamp(cx, cy, 44, 7, (226, 108, 42), i + 0.45)
            stamp(cx, cy, 17, 12, (94, 56, 34))
    return image_from("batik", a)

def plaid():
    n = 512
    bands = [(0, 70, (150, 78, 54)), (70, 84, (240, 218, 178)), (84, 150, (188, 126, 88)),
             (150, 162, (224, 118, 48)), (162, 220, (126, 66, 50)), (220, 256, (216, 186, 152))]
    line = np.zeros((256, 3), np.float32)
    for lo, hi, c in bands:
        line[lo:hi] = c
    line = np.tile(line, (2, 1))
    return image_from("plaid", (line[None, :, :] + line[:, None, :]) / 2)

def noise_tex(name, a, b, n=256):
    r = np.random.default_rng(3).random((n, n, 1)).astype(np.float32)
    return image_from(name, np.array(a, np.float32) * r + np.array(b, np.float32) * (1 - r))

def obj(name, mesh_or_curve, material=None):
    o = bpy.data.objects.new(name, mesh_or_curve)
    col.objects.link(o)
    if material:
        o.data.materials.append(material)
    return o

def mesh(name, verts, faces, material, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    return obj(name, me, material)

def bevel(o, width, segments=5):
    m = o.modifiers.new("Bevel", "BEVEL")
    m.width, m.segments, m.limit_method = width, segments, "ANGLE"
    m.angle_limit = math.radians(35)
    m.harden_normals = False
    o.modifiers.new("Normals", "WEIGHTED_NORMAL").keep_sharp = False
    return o

def slab(name, pts, y, thick, material, round_=0.3):
    """Pixel outline extruded back from depth y."""
    n = len(pts)
    verts = [P(px, py, y) for px, py in pts]
    verts += [v + Vector((0, thick, 0)) for v in verts]
    faces = [list(range(n)), list(range(2 * n - 1, n - 1, -1))]
    faces += [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]
    o = mesh(name, verts, faces, material)
    if round_:
        bevel(o, round_)
    return o

def box(name, c, size, material, round_=0.2, rot=(0, 0, 0)):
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
    for p in me.polygons:
        p.use_smooth = True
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
    cu.dimensions, cu.bevel_depth, cu.bevel_resolution, cu.use_fill_caps = "3D", radius, 4, True
    cu.resolution_u = 16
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

def stroke(name, pix, y, width, material, radii=None):
    return tube(name, [P(px, py, y(px, py) if callable(y) else y) for px, py in pix], S(width, -1.0 if callable(y) else y) / 2, material, radii)

def blade(name, base, mid, tip, width, material):
    pts = []
    for i in range(9):
        t = i / 8
        pts.append(base * (1 - t) ** 2 + mid * 2 * t * (1 - t) + tip * t * t)
    verts, faces = [], []
    for i, p in enumerate(pts):
        d = pts[min(i + 1, 8)] - pts[max(i - 1, 0)]
        side = d.cross(Vector((0, 1, 0))).normalized() * width * math.sin(math.pi * (0.12 + 0.88 * i / 8)) / 2
        verts += [p - side, p + Vector((0, -width * 0.15, 0)), p + side]
    for i in range(8):
        a = i * 3
        faces += [(a, a + 1, a + 4, a + 3), (a + 1, a + 2, a + 5, a + 4)]
    return mesh(name, verts, faces, material)

# ---------------------------------------------------------------- materials
skin = mat("kulit", (238, 178, 136), 0.48)
_b = next(n for n in skin.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
_b.inputs["Subsurface Weight"].default_value = 0.4
_b.inputs["Subsurface Scale"].default_value = 0.55
_b.inputs["Subsurface Radius"].default_value = (1.0, 0.6, 0.45)
_b.inputs["Specular IOR Level"].default_value = 0.42
skin_dark = mat("kulit_bayang", (196, 128, 90), 0.5)
hair = mat("rambut", (20, 13, 11), 0.34)
felt = mat("peci", (3, 3, 3), 0.85)
_b = next(n for n in felt.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
_b.inputs["Sheen Weight"].default_value = 0.5
_b.inputs["Specular IOR Level"].default_value = 0.18
_b.inputs["Sheen Roughness"].default_value = 0.35
_b.inputs["Sheen Tint"].default_value = (*lin((150, 120, 100)), 1)
ink = mat("tinta", (24, 17, 15), 0.4)
shirt = mat("batik", image=batik(), scale=0.072, rough=0.7)
sarung = mat("sarung", image=plaid(), scale=0.33, rough=0.85)
gold = mat("emas", (250, 190, 60), 0.25, 1.0)
gem = mat("permata", (246, 250, 255), 0.02, 0.85, emit=0.12)
_b = next(n for n in gem.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
_b.inputs["IOR"].default_value = 2.4
grain = mat("gabah", (220, 170, 74), 0.45)
grain_b = mat("gabah_tua", (170, 122, 48), 0.55)
grain_c = mat("gabah_muda", (246, 210, 118), 0.42)
straw = mat("jerami", (208, 172, 82), 0.55)
leafy = mat("daun_kering", (190, 162, 62), 0.55)

def cloth_bump(m, strength):
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    no = nt.nodes.new("ShaderNodeTexNoise")
    no.inputs["Scale"].default_value = 14
    bu = nt.nodes.new("ShaderNodeBump")
    bu.inputs["Strength"].default_value = strength
    bu.inputs["Distance"].default_value = 0.12
    nt.links.new(tc.outputs["Object"], no.inputs["Vector"])
    nt.links.new(no.outputs["Fac"], bu.inputs["Height"])
    nt.links.new(bu.outputs["Normal"], b.inputs["Normal"])
cloth_bump(shirt, 0.6)
cloth_bump(sarung, 0.8)
next(n for n in sarung.node_tree.nodes if n.type == "MAPPING").inputs["Rotation"].default_value = (0, math.radians(40), 0)

def cuff_tex():
    n = 512
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    a = np.zeros((n, n, 3), np.float32) + (216, 130, 40)
    gold_ = (112, 30, 16)
    for i in range(4):
        for j in range(4):
            dx = (xx - i * 128 - (j % 2) * 64 + n / 2) % n - n / 2
            dy = (yy - j * 128 + n / 2) % n - n / 2
            d, th = np.hypot(dx, dy), np.arctan2(dy, dx)
            edge = 44 * (0.6 + 0.4 * np.abs(np.cos(3 * th)))
            a[np.abs(d - edge) < 4] = gold_
            a[np.abs(d - edge * 0.55) < 3] = gold_
            a[d < 9] = gold_
    a[(np.abs((xx + yy) % 48 - 24) < 2) & (a[..., 0] > 140)] = (212, 142, 50)
    return image_from("manset_bordir", a)

# ---------------------------------------------------------------- character
group("Karakter")
slab("torso", [(760, 1150), (1330, 1100), (1490, 1235), (1520, 1500), (1500, 2150), (560, 2150),
               (540, 1500), (640, 1170)], 0.0, 3.0, shirt, 0.9)
slab("leher", [(868, 1070), (1066, 1070), (1082, 1200), (968, 1372), (856, 1200)], -0.12, 1.5, skin, 0.15)
for sx, pts in (("L", [(736, 1150), (866, 1122), (968, 1372), (840, 1352), (756, 1262)]),
                ("R", [(968, 1372), (1070, 1112), (1215, 1148), (1160, 1290), (1076, 1392)])):
    slab("kerah_" + sx, pts, -0.45, 0.4, shirt, 0.08)
slab("sarung", [(1230, 1075), (1340, 1048), (1505, 1130), (1530, 1270), (1450, 1540), (1240, 1890), (960, 2230),
                (820, 2340), (470, 2340), (640, 2090), (890, 1760), (1100, 1430), (1205, 1190)], -0.6, 0.6, sarung, 0.25)
for i, pix in enumerate(([(1270, 1100), (1215, 1330), (1010, 1690), (800, 2050)],
                         [(1420, 1130), (1340, 1390), (1150, 1760), (950, 2090)])):
    stroke("sarung_lipat_%d" % i, pix, -0.66, 26, sarung)

def limb(name, a, b, width, material, depth=None, round_=0.34):
    d = b - a
    o = box(name, (a + b) / 2, (width, depth or width, d.length + width * 0.45), material, width * round_)
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = d.to_track_quat("Z", "Y")
    return o

brocade = mat("manset_emas", (184, 96, 30), 0.65)
ARM = {"kiri": (P(540, 1330, 1.0), P(260, 1860, 0.0), P(610, 1720, -1.9)),
       "kanan": (P(1530, 1310, 1.0), P(1745, 1850, -0.3), P(1325, 1805, -1.9))}
for side, (sh, el, wr) in ARM.items():
    path = [sh, sh.lerp(el, 0.55), el, el.lerp(wr, 0.5), wr.lerp(el, 0.12), wr]
    tube("lengan_" + side, path, 1.0, shirt, [1.46, 1.32, 1.22, 1.14, 1.08, 1.06])
    ball("bahu_" + side, sh, (1.34, 1.34, 1.34), shirt)
    brocade = mat("manset", image=cuff_tex(), scale=0.42, rough=0.65)
    tube("manset_" + side, [wr.lerp(el, 0.7), wr.lerp(el, 0.22)], 1.3, brocade, smooth=False)


trousers = mat("celana", (52, 40, 36), 0.85)
sandal = mat("sandal", (110, 70, 38), 0.6)
box("pinggul", Vector((0.0, 1.5, -12.6)), (8.4, 3.1, 3.2), shirt, 1.3)
for side, x in (("kiri", -2.3), ("kanan", 2.3)):
    limb("paha_" + side, Vector((x, 1.5, -13.6)), Vector((x, 1.5, -17.2)), 3.2, trousers, 2.9, 0.25)
    box("kaki_sandal_" + side, Vector((x, 0.9, -17.6)), (3.4, 4.4, 0.8), sandal, 0.3)


HROW = [505, 540, 580, 650, 760, 860, 940, 1000, 1045, 1085, 1118, 1140]
HWID = [235, 295, 335, 346, 350, 354, 355, 350, 330, 284, 204, 85]
HMID, HALF = 1.1, 2.1

def NE_at(py):
    return float(np.interp(py, [505, 850, 1000, 1140], [3.6, 3.4, 2.7, 2.3]))
def bulge(px, py):
    g = lambda cx, cy, rx, ry: math.exp(-(((px - cx) / rx) ** 2 + ((py - cy) / ry) ** 2))
    return 0.78 * (g(760, 895, 130, 112) + g(1172, 895, 130, 112)) + 0.46 * g(966, 1092, 190, 38) - 0.17 * g(966, 1046, 190, 22) + 0.1 * g(966, 800, 45, 60)

def half_depth(py):
    return HALF * float(np.interp(py, [505, 560, 990, 1085, 1140], [0.86, 1, 1, 0.8, 0.45]))

def surf(px, py):
    u = min(abs(px - 966) / float(np.interp(py, HROW, HWID)), 0.98)
    e = NE_at(py)
    return HMID - half_depth(py) * (1 - u ** e) ** (1 / e) - bulge(px, py)

def make_head():
    rows, n = 90, 96
    verts, faces = [], []
    for j in range(rows + 1):
        py = 505 + (1140 - 505) * j / rows
        w, hd = float(np.interp(py, HROW, HWID)), half_depth(py)
        for i in range(n):
            a = 2 * math.pi * i / n
            cx = math.copysign(abs(math.cos(a)) ** (2 / NE_at(py)), math.cos(a))
            cy = math.copysign(abs(math.sin(a)) ** (2 / NE_at(py)), math.sin(a))
            px = 966 + w * cx
            yy = HMID + hd * cy
            if cy < 0:
                yy -= bulge(px, py) * min(1, -cy * 2)
            verts.append(P(px, py, yy))
    for j in range(rows):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            faces.append((a, b, b + n, a + n))
    faces += [tuple(range(n)), tuple(range(rows * n, rows * n + n))[::-1]]
    mesh("kepala", verts, faces, skin)
make_head()
def paint_head():
    o = bpy.data.objects["kepala"]
    hm = skin.copy()
    hm.name = "kulit_kepala"
    mats["kulit_kepala"] = hm
    o.data.materials[0] = hm
    nt = hm.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    at, mul = nt.nodes.new("ShaderNodeAttribute"), nt.nodes.new("ShaderNodeVectorMath")
    at.attribute_name, mul.operation = "warna", "MULTIPLY"
    mul.inputs[0].default_value = b.inputs["Base Color"].default_value[:3]
    nt.links.new(at.outputs["Color"], mul.inputs[1])
    nt.links.new(mul.outputs[0], b.inputs["Base Color"])
    attr = o.data.color_attributes.new("warna", "FLOAT_COLOR", "POINT")
    g = lambda px, py, cx, cy, rx, ry: math.exp(-(((px - cx) / rx) ** 2 + ((py - cy) / ry) ** 2))
    for v, c in zip(o.data.vertices, attr.data):
        k = D / (D + v.co.y)
        px, py = 966 + v.co.x * 100 * k, HORIZON_PY - (v.co.z - HZ) * 100 * k
        front = 1.0 if v.co.y < 0.8 else 0.0
        under = front * (g(px, py, 752, 992, 118, 40) + g(px, py, 1180, 992, 118, 40))
        chin = front * g(px, py, 966, 1052, 170, 17)
        blush = front * (g(px, py, 745, 905, 90, 75) + g(px, py, 1187, 905, 90, 75))
        shine = front * (g(px, py, 728, 862, 40, 32) + g(px, py, 1152, 858, 40, 32))
        red = (1 - 0.03 * under - 0.08 * chin) * (1 + 0.14 * shine)
        green = (1 - 0.08 * under - 0.14 * chin - 0.08 * blush) * (1 + 0.17 * shine)
        blue = (1 - 0.1 * under - 0.16 * chin - 0.08 * blush) * (1 + 0.19 * shine)
        c.color = (red, green, blue, 1)
paint_head()

def make_hair():
    rows, n = 72, 128
    verts, keep, faces = [], [], []
    for j in range(rows + 1):
        py = 520 + (900 - 520) * j / rows
        w, hd = float(np.interp(py, HROW, HWID)), half_depth(py)
        e = NE_at(py)
        lim = -0.84 if py < 715 else (-0.5 if py < 790 else 0.5 + 0.48 * max(0.0, (py - 790) / 110) ** 2)
        for i in range(n):
            a = 2 * math.pi * i / n
            cx = math.copysign(abs(math.cos(a)) ** (2 / e), math.cos(a))
            cy = math.copysign(abs(math.sin(a)) ** (2 / e), math.sin(a))
            verts.append(P(966 + w * cx * 1.075, py, HMID + hd * cy * 1.07))
            nape = cy > 0.5 and abs(cx) > math.sqrt(max(0.0, 1 - (max(0.0, py - 690) / 215) ** 2))
            keep.append(cy > lim and not nape)
    for j in range(rows):
        for i in range(n):
            f = (j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i)
            if all(keep[k] for k in f):
                faces.append(f)
    o = mesh("rambut", verts, faces, hair)
    so = o.modifiers.new("Tebal", "SOLIDIFY")
    so.thickness, so.offset = 0.16, 0
make_hair()

# peci: a domed velvet crown, arched at the front edge, creased in the middle
def peci():
    n = 112
    levels = ((0.0, 372), (0.06, 383), (0.4, 372), (0.66, 357), (0.82, 336), (0.91, 303), (0.97, 248), (1.0, 150))
    rings_ = []
    for h, hw in levels:
        ring = []
        for i in range(n):
            a = 2 * math.pi * i / n
            cx = math.copysign(abs(math.cos(a)) ** 0.45, math.cos(a))
            cy = math.copysign(abs(math.sin(a)) ** 0.45, math.sin(a))
            bottom = 508 + 70 * cx * cx
            py = bottom + (124 - bottom) * h
            y = HMID + (2.36 - 0.24 * h) * cy
            if cy < 0:
                y -= 0.42 * max(0.0, 1 - abs(cx))
            ring.append(P(965 + hw * cx, py, y))
        rings_.append(ring)
    verts = [v for rg in rings_ for v in rg]
    faces = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i)
             for k in range(len(rings_) - 1) for i in range(n)]
    faces += [tuple(range(n)), tuple(range(len(verts) - 1, len(verts) - n - 1, -1))]
    mesh("peci", verts, faces, felt)
peci()

F = lambda px, py: surf(px, py) - 0.05
stroke("alis_kiri", [(748, 602), (815, 560), (875, 572), (920, 602)], F, 40, hair, [0.45, 1.1, 1, 0.5])
stroke("alis_kanan", [(1008, 648), (1080, 632), (1140, 618), (1188, 638)], F, 40, hair, [0.55, 1, 1.1, 0.4])
eye = mat("mata", (8, 12, 20), 1.0)
next(x for x in eye.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Specular IOR Level"].default_value = 0.0
for n, cx in (("kiri", 862), ("kanan", 1074)):
    slab("mata_" + n, [(cx + 43 * math.cos(a), 714 + 50 * math.sin(a)) for a in np.linspace(0, math.pi, 16)],
         min(surf(cx + dx, py) for dx in (-40, 0, 40) for py in (714, 740, 764)) - 0.22, 0.16, eye, 0.03)
    stroke("kelopak_" + n, [(cx - 66, 714), (cx, 708), (cx + 62, 712)], F, 20, ink, [0.3, 1, 0.8])
stroke("mulut", [(835, 936), (900, 956), (1000, 954), (1075, 922), (1128, 868)], F, 17, ink, [0.3, 1, 1, 0.9, 0.7])
stroke("sudut_mulut", [(1106, 854), (1136, 872), (1146, 900)], F, 10, ink, [0.5, 1, 0.3])
stroke("dagu_lipat", [(850, 1078), (966, 1096), (1085, 1074)], F, 9, skin_dark, [0.1, 1, 0.1])
stroke("kerut", [(975, 590), (985, 625), (1002, 642)], F, 9, skin_dark, [0.3, 1, 0.4])
for side, a, b, c in (("kiri", (952, 878), (893, 878), (836, 911)), ("kanan", (982, 873), (1042, 864), (1098, 880))):
    stroke("kumis_%s" % side, [a, b, c], F, 22, hair, [0.4, 1.0, 0.1])
    for i in range(130):
        t = random.random()
        cx_ = (1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0]
        cy_ = (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]
        wide = 17 * math.sin(math.pi * min(0.95, 0.2 + 0.8 * t))
        x0, y0 = cx_ + random.uniform(-4, 4), cy_ + random.uniform(-wide, wide * 0.5)
        out = -1 if side == "kiri" else 1
        stroke("kumis_%s_%d" % (side, i), [(x0, y0), (x0 + out * random.uniform(8, 17), y0 + random.uniform(6, 17))], F, 4.2,
               hair, [1, 0.25])

slab("plaket", [(942, 1400), (1008, 1400), (1028, 2000), (955, 2000)], -0.32, 0.3, shirt, 0.08)
for py in (1428,):
    ball("kancing_%d" % py, P(968, py, -0.95), (0.26, 0.17, 0.26), mat("kancing_tua", (118, 62, 28), 0.2))
for side, x in (("kiri", 930), ("kanan", 1006)):
    stroke("lipit_plaket_" + side, [(968 + (x - 968) * 0.5, 1372), (x, 1450), (x + 4, 1600)], -0.6, 12,
           mat("lis_plaket", (206, 132, 48), 0.55), [0.4, 1, 1])
for n, pix in (("kiri", [(736, 1150), (756, 1262), (840, 1352), (968, 1372)]),
               ("kanan", [(968, 1372), (1076, 1392), (1160, 1290), (1215, 1148)])):
    stroke("kerah_lis_" + n, pix, -0.5, 9, mat("lis_kerah", (190, 128, 54), 0.6))
def rounded(pix):
    pix = [Vector((a_, b_, 0)) for a_, b_ in pix]
    pts = [pix[0], pix[0].lerp(pix[1], 0.16)] + pix[1:-1] + [pix[-2].lerp(pix[-1], 0.84), pix[-1]]
    return [(v.x, v.y) for v in pts], [0.12, 0.9] + [1.0] * (len(pts) - 4) + [0.9, 0.12]

for i, (pix, y, w) in enumerate((
        ([(1300, 1075), (1210, 1260), (1060, 1520), (880, 1800), (640, 2120), (520, 2320)], -0.95, 88),
        ([(1420, 1100), (1360, 1280), (1210, 1540), (1030, 1830), (800, 2130), (690, 2330)], -0.95, 100),
        ([(1500, 1165), (1470, 1340), (1340, 1580), (1170, 1870), (960, 2160), (860, 2340)], -0.8, 84),
        ([(1530, 1780), (1330, 1930), (1060, 2070), (760, 2200), (560, 2300)], -0.75, 130),
        ([(1540, 1920), (1360, 2070), (1100, 2190), (840, 2300)], -0.6, 110))):
    pts_, rad_ = rounded(pix)
    stroke("sarung_gelung_%d" % i, pts_, -0.52 + (0.14 if i % 2 else -0.08), w * 1.24, sarung, rad_)
tube("sarung_punggung", [P(1350, 1110, -0.55), P(1400, 1050, 0.9), P(1390, 1085, 2.7), P(1230, 1420, 3.12),
                         P(960, 1800, 3.12), P(720, 2110, 2.95), P(640, 2240, 2.4)], S(80), sarung, [0.6, 1, 1.1, 1.1, 1.1, 1.0, 0.8])

for i, (pix, w) in enumerate((([(800, 2140), (640, 2085), (520, 1985), (478, 1875)], 92),
                               ([(860, 2230), (660, 2185), (520, 2095), (450, 1985)], 74))):
    pts_, rad_ = rounded(pix)
    stroke("sarung_pinggang_%d" % i, pts_, -0.5, w, sarung, rad_)

group("Tangan")
def loft(verts, faces, path, half_a, half_b, axis, expo, cap=0.9, n=28):
    """Rounded-square tube along path: half_a measured along axis, half_b across it."""
    rings_ = []
    tangents = [(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized() for i in range(len(path))]
    for i, (c, d) in enumerate(zip(path, tangents)):
        side = (axis - d * axis.dot(d)).normalized()
        rings_.append((c, side, d.cross(side), half_a[i], half_b[i]))
    def rounded(end, sign):
        c, a_, b_, ha, hb = rings_[end]
        d = tangents[end]
        return [(c + d * sign * min(ha, hb) * cap * math.sin(f), a_, b_, ha * math.cos(f) ** 0.6, hb * math.cos(f) ** 0.6)
                for f in (0.4, 0.8, 1.15, 1.42)]
    rings_ = rounded(0, -1)[::-1] + rings_ + rounded(-1, 1)
    start = len(verts)
    for c, a_, b_, ha, hb in rings_:
        for k in range(n):
            t = 2 * math.pi * k / n
            x = math.copysign(abs(math.cos(t)) ** (2 / expo), math.cos(t))
            z = math.copysign(abs(math.sin(t)) ** (2 / expo), math.sin(t))
            verts.append(c + a_ * x * ha + b_ * z * hb)
    for j in range(len(rings_) - 1):
        for k in range(n):
            a, b = start + j * n + k, start + j * n + (k + 1) % n
            faces.append((a, b, b + n, a + n))
    faces.append(tuple(range(start, start + n))[::-1])
    faces.append(tuple(range(len(verts) - n, len(verts))))

GRIP_R, GRIP_D = 1.2, 1.36

def grip_frame(grip, angle):
    a = math.radians(angle)
    f = Vector((math.cos(a), 0, math.sin(a)))
    t = Vector((math.sin(a), 0, -math.cos(a)))
    def point(deg, v):
        """A point on the curl round the stems: -90 is the knuckle side, 0 faces the camera, 130 is behind."""
        th = math.radians(deg)
        si = math.copysign(abs(math.sin(th)) ** 0.85, math.sin(th))
        return P(grip[0], grip[1], -1.95) + t * v + f * GRIP_R * si + Vector((0, -GRIP_D * math.cos(th), 0))
    return f, t, point

def hand(tag, grip, angle, wrist, fingers, palm_w, palm_t):
    f, t, point = grip_frame(grip, angle)
    verts, faces = [], []
    for v, length, half_a, half_b in fingers:
        degs = [-62 + (length + 62) * i / 13 for i in range(14)]
        path = [point(d, v) for d in degs]
        wide = [half_a * float(np.interp(i / 13, [0, 0.3, 0.75, 1], [1.0, 0.99, 0.95, 0.86])) for i in range(14)]
        thick = [half_b * float(np.interp(i / 13, [0, 0.18, 0.45, 0.75, 1], [1.0, 1.1, 0.9, 0.85, 0.74])) for i in range(14)]
        loft(verts, faces, path, wide, thick, t, 3.2)
    knuckle = P(grip[0], grip[1], -2.78) - f * 1.05
    back = [wrist, wrist.lerp(knuckle, 0.35) + Vector((0, -0.2, 0)), wrist.lerp(knuckle, 0.7) + Vector((0, -0.22, 0)),
            knuckle, P(grip[0], grip[1], -3.0) - f * 0.62]
    loft(verts, faces, back, palm_w, palm_t, t, 3.2, cap=0.5)
    o = mesh("telapak_" + tag, verts, faces, skin)
    m = o.modifiers.new("Remesh", "REMESH")
    m.mode, m.voxel_size, m.use_smooth_shade = "VOXEL", 0.034, True
    sm = o.modifiers.new("Halus", "SMOOTH")
    sm.factor, sm.iterations = 0.6, 6

hand("kiri", (850, 1565), 24, P(610, 1720, -1.9),
     ((-1.32, 116, 0.425, 0.5), (-0.44, 130, 0.43, 0.52), (0.44, 124, 0.43, 0.52), (1.32, 106, 0.405, 0.48)),
     [1.05, 1.36, 1.66, 1.76, 1.66], [0.92, 0.96, 0.82, 0.6, 0.36])
hand("kanan", (1130, 1935), 212, P(1325, 1805, -1.9),
     ((-1.14, 86, 0.54, 0.62), (0.0, 98, 0.55, 0.65), (1.14, 80, 0.52, 0.6)),
     [1.15, 1.55, 1.82, 1.86, 1.74], [1.05, 1.15, 1.05, 0.78, 0.46])

def diamond():
    n, c = 16, P(834, 1614, -4.0)
    def circ(r_, dy, off=0.0):
        return [c + Vector((r_ * math.cos(2 * math.pi * (i + off) / n), dy, r_ * math.sin(2 * math.pi * (i + off) / n)))
                for i in range(n)]
    v = circ(S(50), 0.05) + circ(S(36), -0.2, 0.5) + circ(S(20), -0.33) + [c + Vector((0, 0.3, 0))]
    f = [tuple(range(2 * n, 3 * n))]
    for ring in (0, 1):
        for i in range(n):
            j, a = (i + 1) % n, ring * n
            f += [(a + i, a + j, a + n + i), (a + j, a + n + j, a + n + i)]
    f += [((i + 1) % n, i, 3 * n) for i in range(n)]
    o = mesh("berlian", v, f, gem, smooth=False)
    facets = [mat("facet_%d" % k, rgb, 0.02, met, emit=e) for k, (rgb, met, e) in enumerate(
        [((255, 255, 255), 1.0, 1.3), ((246, 246, 250), 1.0, 0.25), ((96, 98, 108), 1.0, 0.0),
         ((232, 238, 248), 1.0, 0.7)])]
    for m in facets:
        o.data.materials.append(m)
    for poly_ in o.data.polygons:
        poly_.material_index = (0, 2, 4, 1, 3, 2, 1)[poly_.index % 7]
    tube("bezel", circ(S(56), 0.12) + circ(S(56), 0.12)[:1], 0.11, gold, smooth=False)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        ball("cakar_%d" % k, c + Vector((0.5 * math.cos(a), -0.05, 0.5 * math.sin(a))), (0.11, 0.11, 0.11), gold)
diamond()
bpy.context.view_layer.update()
_f, _t, _point = grip_frame((850, 1565), 24)
_c = _point(6, 0.44)
_n = Vector((_f.x * math.sin(math.radians(20)), -math.cos(math.radians(20)), _f.z * math.sin(math.radians(20)))).normalized()
tube("cincin", [_c + _t * math.copysign(abs(math.cos(x)) ** 0.75, math.cos(x)) * 0.55
                + _n * math.copysign(abs(math.sin(x)) ** 0.75, math.sin(x)) * 0.58
                for x in np.linspace(0, 2 * math.pi, 33)], 0.17, gold, smooth=False)
_new = _c + _n * 0.8
_m = Matrix.Translation(_new) @ Matrix.Scale(0.74, 4) @ Matrix.Translation(-P(834, 1614, -3.9))
for _o in list(col.objects):
    if _o.name.startswith(("berlian", "bezel", "cakar", "kilat")):
        _o.matrix_world = _m @ _o.matrix_world
ball("dudukan", _new - _n * 0.1, (0.34, 0.16, 0.34), gold)

# ---------------------------------------------------------------- rice bundle
group("Padi")
grain_me = ball_mesh("butir", grain, 10, 8)
grain_mes = [grain_me, ball_mesh("butir_b", grain_b, 10, 8), ball_mesh("butir_c", grain_c, 10, 8)]
tie = P(1075, 1780, -1.9)
def panicle(i, mid, neck, tip, y):
    m, n, t = P(*mid, y), P(*neck, y), P(*tip, y)
    top = P(neck[0] * 0.55 + tip[0] * 0.45, min(neck[1], tip[1]) - 45, y)
    start = tie + Vector((random.uniform(-0.45, 0.45), random.uniform(-0.3, 0.3), random.uniform(-0.3, 0.3)))
    tube("tangkai_%d" % i, [start, m, n], 0.07, straw)
    q = lambda s: n * (1 - s) ** 2 + top * 2 * s * (1 - s) + t * s * s
    tube("malai_%d" % i, [q(k / 6) for k in range(7)], 0.045, straw)
    for k in range(25):
        s = 0.03 + 0.97 * k / 24
        d = (q(min(s + 0.02, 1)) - q(max(s - 0.02, 0))).normalized()
        side = d.cross(Vector((0, 1, 0))).normalized() * (1 if k % 2 else -1)
        o = obj("butir_%d_%d" % (i, k), grain_mes[(i + k // 2) % 3])
        axis = (d + side * 0.45).normalized()
        o.location = q(s) + side * 0.17 + Vector((0, random.uniform(-0.18, 0.18), 0))
        o.rotation_mode = "QUATERNION"
        o.rotation_quaternion = axis.to_track_quat("Z", "Y")
        o.scale = (0.17, 0.14, 0.35)
        if k % 2 == 0:
            tube("bulu_%d_%d" % (i, k), [o.location + axis * 0.3, o.location + axis * 0.75 + side * 0.08,
                                        o.location + axis * 1.15 + side * 0.2], 0.014, leafy, [1, 0.7, 0.2], smooth=False)

for i, (mid, neck, tip, y) in enumerate([
        ((800, 1450), (330, 930), (20, 830), -1.7), ((760, 1460), (300, 1060), (15, 985), -2.3),
        ((720, 1480), (320, 1180), (0, 1240), -2.0), ((740, 1500), (360, 1220), (40, 1390), -2.6),
        ((700, 1520), (330, 1310), (20, 1600), -2.1), ((790, 1430), (460, 990), (150, 880), -2.5),
        ((820, 1420), (540, 1020), (350, 870), -1.9), ((850, 1420), (640, 1060), (520, 880), -2.2),
        ((880, 1430), (700, 1150), (620, 960), -2.4), ((760, 1470), (400, 1120), (120, 1100), -2.9),
        ((730, 1500), (420, 1240), (170, 1270), -3.1), ((800, 1450), (520, 1150), (330, 1010), -3.0),
        ((840, 1440), (610, 1190), (480, 1080), -2.8), ((700, 1470), (260, 1100), (0, 1110), -1.6)]):
    panicle(i, mid, neck, tip, y)
for i in range(24):
    tx, ty = random.uniform(30, 620), random.uniform(860, 1430)
    panicle(20 + i, (random.uniform(700, 850), random.uniform(1410, 1520)),
            (tx * 0.5 + 340, ty * 0.45 + 640), (tx, ty), random.uniform(-2.9, -1.3))
for i in range(24):
    tx, ty = random.uniform(0, 420), random.uniform(860, 1620)
    panicle(60 + i, (random.uniform(690, 830), random.uniform(1420, 1540)), (tx * 0.45 + 380, ty * 0.45 + 660),
            (tx, ty), random.uniform(-3.0, -1.0))
for i in range(16):
    tx, ty = random.uniform(0, 760), random.uniform(720, 1650)
    blade("daun_panjang_%d" % i, P(random.uniform(700, 850), random.uniform(1420, 1600), -2.0),
          P(tx * 0.6 + 260, ty - 260, -2.0), P(tx, ty, random.uniform(-3.2, -1.0)), random.uniform(0.22, 0.4), leafy)
for i in range(52):
    dx, dz = random.uniform(-0.5, 0.5), random.uniform(-0.28, 0.28)
    tube("batang_%d" % i, [P(730 + dx * 130, 1430 + dz * 90, -1.9), P(1060 + dx * 62, 1790 + dz * 60, -1.95 + dz),
                           P(1165 + dx * 80, 2040 + dz * 60, -1.95 + dz),
                           P(1290 + dx * 170, 2300 + dz * 120, -1.9 + dz)], 0.08, straw)
for i in range(46):
    dx, dz = random.uniform(-0.75, 0.75), random.uniform(-0.3, 0.3)
    tube("batang_bawah_%d" % i, [P(1060 + dx * 55, 1790 + dz * 40, -1.95 + dz),
                                 P(1170 + dx * 95, 2045 + dz * 40, -1.95 + dz),
                                 P(1330 + dx * 170, 2370 + random.uniform(-55, 55), -1.9 + dz)], 0.09, straw)
rope = mat("tali", (190, 150, 78), 0.9)
rope_d = mat("tali_tua", (138, 100, 48), 0.9)
mid = P(1020, 1752, -1.95)
axis = (P(1060, 1790, -1.95) - P(730, 1430, -1.95)).normalized()
for k in range(24):
    c = mid + axis * random.uniform(-0.62, 0.62)
    lean = (axis + Vector((random.uniform(-0.4, 0.4), random.uniform(-0.25, 0.25), random.uniform(-0.4, 0.4)))).normalized()
    a_ = lean.cross(Vector((0, 1, 0))).normalized()
    b_ = lean.cross(a_)
    rad = random.uniform(0.9, 1.04)
    tube("tali_%d" % k, [c + (a_ * math.cos(x) + b_ * math.sin(x)) * rad * random.uniform(0.95, 1.05)
                         for x in np.linspace(0, 2 * math.pi, 19)], random.uniform(0.03, 0.055),
         rope if k % 3 else rope_d, smooth=False)
for k, (dx, dz) in enumerate(((-1.3, -1.3), (-0.5, -1.7), (1.4, 0.3))):
    tube("tali_ujung_%d" % k, [mid + Vector((0, -0.95, 0)), mid + Vector((dx * 0.5, -1.15, dz * 0.4)),
                               mid + Vector((dx, -1.0, dz))], 0.04, rope, [1, 0.9, 0.4])

for i, (b, m, t, w, y) in enumerate([
        ((720, 1360), (460, 1010), (228, 705), 0.55, -2.3), ((640, 1300), (520, 1000), (472, 770), 0.42, -2.3),
        ((790, 1450), (715, 1200), (712, 995), 0.4, -3.2), ((800, 1500), (460, 1230), (20, 1640), 0.55, -3.0),
        ((620, 1350), (260, 1050), (0, 965), 0.6, -2.3), ((700, 1420), (500, 1350), (210, 1620), 0.4, -3.3)]):
    blade("daun_padi_%d" % i, P(*b, y), P(*m, y), P(*t, y), w, leafy)

grass_m = mat("tanah", image=noise_tex("rumput", (150, 160, 72), (106, 130, 56)), scale=0.08, rough=0.9)
paddy = mat("padi_hijau", image=noise_tex("padi", (174, 176, 78), (116, 140, 56)), scale=0.12, rough=0.9)
dirt = mat("pematang", image=noise_tex("tanah_t", (142, 104, 62), (104, 74, 44)), scale=0.15, rough=0.95)
# ---------------------------------------------------------------- buffalo
group("Kerbau")
hide = mat("kerbau", (96, 88, 86), 0.5)
cloth_bump(hide, 0.55)
hide_l = mat("kerbau_moncong", (78, 62, 62), 0.11)
next(n for n in hide_l.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Coat Weight"].default_value = 0.6
horn = mat("tanduk", (112, 100, 88), 0.5)
inner = mat("kuping_dalam", (132, 98, 96), 0.7)
white = mat("sklera", (246, 240, 224), 0.35, emit=0.22)
Y = 3.0
slab("kerbau_kepala", [(1545, 705), (1640, 690), (1800, 705), (1850, 790), (1800, 960), (1755, 1085),
                       (1520, 1090), (1515, 940), (1510, 790)], Y, 1.8, hide, 0.55)
slab("kerbau_moncong", [(1510, 965), (1600, 948), (1700, 955), (1752, 1010), (1745, 1090), (1650, 1140),
                        (1545, 1130), (1495, 1070)], Y - 0.7, 1.4, hide_l, 0.6)
for px in (1548, 1678):
    ball("lubang_%d" % px, P(px, 1022, Y - 0.72), (S(30, Y), 0.14, S(20, Y)), ink, (0, 0.5 if px < 1600 else -0.5, 0))
stroke("kerbau_mulut", [(1540, 1092), (1615, 1078), (1690, 1100)], Y - 0.75, 13, ink)
for n, cx, tilt in (("kiri", 1570, 1), ("kanan", 1738, -1)):
    ball("sklera_" + n, P(cx, 852, Y - 0.05), (S(56, Y), 0.22, S(41, Y)), white)
    ball("pupil_" + n, P(cx + 6, 858, Y - 0.3), (S(20, Y), 0.08, S(20, Y)), ink)
    slab("kelopak_kerbau_" + n, [(cx - 54, 808), (cx + 54, 808), (cx + 52, 842), (cx - 52, 842)],
         Y - 0.42, 0.45, hide, 0.08)
    stroke("tonjolan_" + n, [(cx - 62, 800 - tilt * 6), (cx, 778), (cx + 62, 800 + tilt * 8)], Y - 0.3, 46, hide,
           [0.5, 1, 0.5])
    stroke("alis_kerbau_" + n, [(cx - 52, 794 - tilt * 8), (cx, 798), (cx + 52, 794 + tilt * 12)], Y - 0.4, 22, ink)
slab("kuping_kiri", [(1365, 862), (1430, 815), (1515, 810), (1520, 880), (1470, 915), (1400, 900)], Y + 0.3, 0.4, hide, 0.18)
slab("kuping_kiri_dalam", [(1395, 862), (1440, 835), (1505, 830), (1498, 872), (1440, 885)], Y + 0.22, 0.2, inner, 0.06)
slab("kuping_kanan", [(1815, 815), (1900, 820), (1990, 880), (1930, 925), (1850, 900)], Y + 0.3, 0.4, hide, 0.18)
slab("kuping_kanan_dalam", [(1840, 838), (1895, 842), (1960, 882), (1910, 898), (1855, 878)], Y + 0.22, 0.2, inner, 0.06)
stroke("tanduk_kiri", [(1535, 775), (1420, 745), (1345, 665), (1395, 560)], Y + 0.6, 112, horn, [1, 0.85, 0.55, 0.06])
stroke("tanduk_kanan", [(1795, 775), (1920, 780), (2075, 705), (2080, 575)], Y + 0.6, 116, horn, [1, 0.85, 0.55, 0.06])
BANK = -8.5
ball("kerbau_badan", Vector((11.6, 9.6, -1.4)), (3.6, 5.2, 3.3), hide)
ball("kerbau_pundak", Vector((10.6, 6.6, -0.6)), (3.0, 2.6, 3.0), hide)
limb("kerbau_leher", Vector((9.2, 4.4, 0.2)), Vector((10.6, 7.0, -0.8)), 3.6, hide)
for n, x, y in (("dkn", 9.2, 6.4), ("dkr", 12.8, 6.8), ("bkn", 9.6, 12.6), ("bkr", 13.4, 12.8)):
    if n.startswith("d"):
        path = [(x + (11.6 - x) * 0.3, y, -0.8), (x + 0.15, y - 0.1, -3.7), (x - 0.05, y - 0.45, -5.2), (x, y, -6.5), (x, y - 0.25, BANK + 0.6)]
        rad = [1.15, 0.95, 0.9, 0.5, 0.68]
    else:
        path = [(x + (11.6 - x) * 0.3, y - 0.2, -0.7), (x + 0.3, y - 0.8, -3.5), (x - 0.2, y + 0.7, -5.4), (x, y + 0.35, -6.8), (x, y + 0.1, BANK + 0.6)]
        rad = [1.2, 1.15, 0.78, 0.52, 0.68]
    tube("kaki_" + n, [Vector(v_) for v_ in path], 0.95, hide, rad)
    box("kuku_" + n, Vector((x, y - 0.15, BANK + 0.4)), (1.5, 1.7, 0.85), mat("kuku", (48, 40, 36), 0.45), 0.3)
tube("ekor", [Vector((12.0, 14.4, 0.2)), Vector((12.6, 15.4, -2.4)), Vector((12.4, 15.2, -5.0))], 0.22, hide)
ball("ekor_ujung", Vector((12.4, 15.2, -5.5)), (0.4, 0.4, 0.8), hair)
stroke("jerami_mulut", [(1505, 1110), (1620, 1085), (1720, 1115), (1835, 1218)], Y - 0.85, 10, straw)
for i in range(16):
    t = i / 15
    px, py = 1760 + 80 * t, 1140 + 82 * t
    ball("butir_kerbau_%d" % i, P(px + (16 if i % 2 else -10), py + (-10 if i % 2 else 12), Y - 0.88),
         (0.08, 0.07, 0.19), grain, (0, math.radians(135 + (30 if i % 2 else -30)), 0))

# ---------------------------------------------------------------- background
def fuse_hide():
    """Body, neck, chest, legs and head block become a single skin, so no seams or loose lumps show from the side."""
    bpy.context.view_layer.update()
    dg_ = bpy.context.evaluated_depsgraph_get()
    parts = [o for o in bpy.data.collections["Kerbau"].objects
             if o.name.startswith(("kerbau_badan", "kerbau_pundak", "kerbau_leher", "kerbau_dada", "kerbau_kepala", "kaki_"))]
    verts, faces = [], []
    for o in parts:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg_))
        k = len(verts)
        verts += [o.matrix_world @ v.co for v in me.vertices]
        faces += [tuple(i + k for i in p.vertices) for p in me.polygons]
        bpy.data.meshes.remove(me)
    for o in parts:
        bpy.data.objects.remove(o)
    o = bpy.data.objects.new("kerbau_kulit", bpy.data.meshes.new("kerbau_kulit"))
    o.data.from_pydata([tuple(v) for v in verts], [], faces)
    o.data.materials.append(mats["kerbau"])
    bpy.data.collections["Kerbau"].objects.link(o)
    m = o.modifiers.new("Remesh", "REMESH")
    m.mode, m.voxel_size, m.use_smooth_shade = "VOXEL", 0.11, True
    sm = o.modifiers.new("Halus", "SMOOTH")
    sm.factor, sm.iterations = 0.6, 9
fuse_hide()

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
    return 0.3 + 0.52 * side ** 1.5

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
paddy_t = mat("teras_atas", image=noise_tex("teras_hijau", (204, 214, 76), (138, 170, 48)), scale=2.0, rough=0.9)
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
for i in range(700):
    a, rr = rnd(0, 6.283), math.sqrt(random.random())
    x = TERRACE[0] + TERRACE[2] * 0.39 * rr * math.cos(a)
    y = TERRACE[1] + TERRACE[3] * 0.39 * rr * math.sin(a)
    if math.hypot(x + 10.2, y - 57.0) > 1.35:
        put("padi_puncak_%d" % i, random.choice(low), Vector((x, y, TOP_Z)), rnd(0.2, 0.36), rnd(0, 6.283))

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
for i, (u, v, d) in enumerate(((140, 290, 72), (60, 470, 105), (1440, 390, 60), (1790, 170, 46), (1530, 250, 64),
                               (1660, 200, 56), (1905, 300, 50), (1300, 560, 98))):
    p = wm(u, v, d)
    palm_to(str(i), p.x, p.y, p.z, rnd(0, 6.283))
for i, (x, y, k) in enumerate(((-0.4, 37.5, 0.62), (-0.7, 33.0, 0.42), (10.2, 34.0, 0.62), (9.6, 39.5, 0.5),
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
fence("pagar", [(1.0, 40), (0.5, 33.4), (1.7, 31.2)])
fence("pagar_kanan", [(5.0, 30.3), (8.4, 30.4), (10.7, 32), (10.9, 40)])
yard = mat("halaman", image=noise_tex("tanah_halaman", (170, 132, 82), (136, 104, 62)), scale=2.5, rough=0.95)
def patch_ground(name, pts, width):
    verts, faces = [], []
    for k, (x, y) in enumerate(pts):
        for s_ in (-1, 1):
            verts.append(Vector((x + s_ * width, y, ground_z(x + s_ * width, y) + 0.04)))
        if k:
            faces.append((2 * k - 2, 2 * k - 1, 2 * k + 1, 2 * k))
    mesh(name, verts, faces, yard)
_rim = [(6.0 + 4.7 * math.cos(a), 35.8 + 4.7 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 41)[:-1]]
mesh("halaman", [Vector((x, y, ground_z(x, y) + 0.035)) for x, y in _rim], [tuple(range(len(_rim)))], yard)
patch_ground("jalan", [(3.35 - 0.12 * k, 32.0 - k) for k in range(0, 7)], 0.55)

# rig: rigid parts follow bones, Roblox style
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
bone("badan", Vector((0, 1.5, -12)), Vector((0, 1.5, -2)))
bone("kepala", Vector((0, 1.2, -2)), Vector((0, 1.2, 7)), "badan")
for side, x in (("kiri", -2.3), ("kanan", 2.3)):
    sh, el, wr = ARM[side]
    bone("lengan_atas_" + side, sh, el, "badan")
    bone("lengan_bawah_" + side, el, wr, "lengan_atas_" + side)
    bone("tangan_" + side, wr, wr + (wr - el).normalized() * 2, "lengan_bawah_" + side)
    bone("kaki_" + side, Vector((x, 1.5, -12)), Vector((x, 1.5, -17.2)), "badan")
bpy.ops.object.mode_set(mode="OBJECT")
bpy.context.view_layer.update()

def follow(o, name):
    world_m = o.matrix_world.copy()
    pb = arm.pose.bones[name]
    o.parent, o.parent_type, o.parent_bone = arm, "BONE", name
    o.matrix_parent_inverse = (pb.matrix @ Matrix.Translation((0, pb.length, 0))).inverted()
    o.matrix_world = world_m

HEAD = ("kepala", "rambut", "peci", "alis", "mata", "kilau", "kelopak_", "kantung", "mulut", "sudut", "dagu", "pipi",
        "kerut", "kumis")
def bone_for(o):
    n = o.name
    side = "kanan" if "kanan" in n else "kiri"
    if n.startswith("manset"):
        return "lengan_bawah_" + side
    if n.startswith("lipatan_siku"):
        return "lengan_bawah_" + side
    if n.startswith(("paha", "kaki_sandal")):
        return "kaki_" + side
    if n.startswith(HEAD):
        return "kepala"
    return "badan"
for side, (sh, el, wr) in ARM.items():
    cu_obj = bpy.data.objects["lengan_" + side]
    me = bpy.data.meshes.new_from_object(cu_obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    o = bpy.data.objects.new("lengan_mesh_" + side, me)
    bpy.data.collections["Karakter"].objects.link(o)
    bpy.data.objects.remove(cu_obj)
    me.update()
    for v, nrm in zip(me.vertices, [vn.vector.copy() for vn in me.vertex_normals]):
        for centre, depth, freq, reach in ((el, 0.17, 6.5, 2.0), (sh.lerp(el, 0.22), 0.13, 5.5, 1.6)):
            off = v.co - centre
            d = off.length
            v.co += nrm * depth * math.sin(freq * (off.z + 0.6 * off.x) + 1.3) * math.exp(-(d / reach) ** 2)
    up, low = o.vertex_groups.new(name="lengan_atas_" + side), o.vertex_groups.new(name="lengan_bawah_" + side)
    for v in me.vertices:
        d_up = (v.co - (sh + el) / 2).length
        d_low = (v.co - (el + wr) / 2).length
        t = min(1.0, max(0.0, 0.5 + (d_up - d_low) / 2.5))
        up.add([v.index], 1 - t, "REPLACE")
        low.add([v.index], t, "REPLACE")
    for poly_ in me.polygons:
        poly_.use_smooth = True
    o.modifiers.new("Tulang", "ARMATURE").object = arm
    o.parent = arm
for o in list(bpy.data.collections["Karakter"].objects):
    if not o.name.startswith("lengan_mesh"):
        follow(o, bone_for(o))
for o in list(bpy.data.collections["Tangan"].objects):
    right = o.name.startswith("telapak_kanan")
    follow(o, "tangan_kanan" if right else "tangan_kiri")
for name, owner in (("Padi", None), ("Kerbau", None)):
    root = obj("GESER_" + name, None)
    root.empty_display_size = 2
    root.location = P(1080, 1780, -1.9) if name == "Padi" else Vector((11.0, 8.0, BANK))
    bpy.context.view_layer.update()
    for o in list(bpy.data.collections[name].objects):
        o.parent = root
        o.matrix_parent_inverse = root.matrix_world.inverted()
    if name == "Padi":
        follow(root, "tangan_kiri")

# push the buffalo into the mid-ground: same picture placement maths as reference #1
bpy.context.view_layer.update()
_root = bpy.data.objects["GESER_Kerbau"]
BUFFALO = 0.14
_a, _b = P(1654, 852, 3.0), wm(1712, 1020, 11.0)
_root.matrix_world = Matrix.Translation(_b) @ Matrix.Scale(BUFFALO, 4) @ Matrix.Translation(-_a) @ _root.matrix_world
K = 1.75 / 26.7
_rig = bpy.data.objects["rig_orang"]
_rig.scale, _rig.location = (K, K, K), (0, 0, 18.0 * K)
# shader distances are in world units, so they shrink with the models
_b_ = next(n for n in mats["kulit"].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
_b_.inputs["Subsurface Scale"].default_value *= K
next(n for n in mats["kulit_kepala"].node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Subsurface Scale"].default_value *= K
for _n, _k in (("batik", K), ("sarung", K), ("kerbau", BUFFALO)):
    for _node in mats[_n].node_tree.nodes:
        if _node.type == "BUMP":
            _node.inputs["Distance"].default_value *= _k

def add_ao(name, distance, floor):
    nt = mats[name].node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    sock = b.inputs["Base Color"]
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = distance * (BUFFALO if name == "kerbau" else K)
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value, mr.inputs["From Max"].default_value = 0.25, 0.95
    mr.inputs["To Min"].default_value = floor
    scale_ = nt.nodes.new("ShaderNodeVectorMath")
    scale_.operation = "SCALE"
    if sock.links:
        nt.links.new(sock.links[0].from_socket, scale_.inputs[0])
    else:
        scale_.inputs[0].default_value = sock.default_value[:3]
    nt.links.new(ao.outputs["AO"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], scale_.inputs["Scale"])
    nt.links.new(scale_.outputs[0], sock)
for _name, _d, _f in (("kulit_kepala", 0.8, 0.88), ("kulit", 1.1, 0.68), ("batik", 1.0, 0.68), ("sarung", 1.0, 0.62), ("gabah", 1.0, 0.55),
                      ("gabah_tua", 1.0, 0.5), ("gabah_muda", 1.0, 0.6), ("jerami", 0.7, 0.55), ("daun_kering", 0.8, 0.4),
                      ("tali", 0.6, 0.35), ("kerbau", 1.4, 0.6)):
    add_ao(_name, _d, _f)

def add_mist(m, near, far_, amount):
    """Distance haze in the shader, so it holds from any angle: blue-grey, warm and thicker towards the sun."""
    nt = m.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    cd, mr, em, mix, geo, dot_, pw_, col_, boost, fac = (nt.nodes.new(t) for t in (
        "ShaderNodeCameraData", "ShaderNodeMapRange", "ShaderNodeEmission", "ShaderNodeMixShader", "ShaderNodeNewGeometry",
        "ShaderNodeVectorMath", "ShaderNodeMath", "ShaderNodeMix", "ShaderNodeMath", "ShaderNodeMath"))
    mr.inputs["From Min"].default_value, mr.inputs["From Max"].default_value = near, far_
    mr.inputs["To Min"].default_value, mr.inputs["To Max"].default_value = 0.0, amount
    dot_.operation, pw_.operation, boost.operation, fac.operation = "DOT_PRODUCT", "POWER", "MULTIPLY_ADD", "MULTIPLY"
    dot_.inputs[1].default_value = -Vector((-12.0, 60.0, 6.8)).normalized()
    pw_.inputs[1].default_value, pw_.use_clamp = 24, True
    boost.inputs[1].default_value, boost.inputs[2].default_value = 0.55, 1.0
    fac.use_clamp = True
    col_.data_type = "RGBA"
    col_.inputs[6].default_value = (*lin((180, 208, 218)), 1)
    col_.inputs[7].default_value = (*lin((246, 226, 178)), 1)
    nt.links.new(geo.outputs["Incoming"], dot_.inputs[0])
    nt.links.new(dot_.outputs["Value"], pw_.inputs[0])
    nt.links.new(pw_.outputs[0], col_.inputs[0])
    nt.links.new(col_.outputs[2], em.inputs["Color"])
    nt.links.new(pw_.outputs[0], boost.inputs[0])
    nt.links.new(cd.outputs["View Distance"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], fac.inputs[0])
    nt.links.new(boost.outputs[0], fac.inputs[1])
    nt.links.new(fac.outputs[0], mix.inputs["Fac"])
    nt.links.new(b.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
for _name in ("tanah_sawah", "sawah_daun", "sawah_daun2", "sawah_daun3", "sawah_gabah", "sawah_gabah2", "teras_atas",
              "teras_kuning", "teras_tebing", "batang_kelapa", "ruas", "daun", "daun_muda", "kelapa", "daun_pisang",
              "rimbun", "rimbun_muda", "bukit", "anyaman", "kayu", "kayu_tua", "genteng", "genteng_tua", "pagar_bambu",
              "halaman", "batu", "pematang"):
    add_mist(mats[_name], 28.0, 250.0, 0.55)

# ---------------------------------------------------------------- camera, sky, light
group("Kamera_Lampu")
cam = bpy.data.cameras.new("kamera_icon")
cam.sensor_width = 36
cam.lens = 36 * D / 25.59
cam.shift_x = 3.5 / 2559
cam.shift_y = -(966 - 470) / 1932
cam.clip_end = 2000
cam.dof.use_dof = True
cam.dof.focus_distance = CAM_D - 0.15
cam.dof.aperture_fstop = 24.0
co = obj("kamera_icon", cam)
co.location, co.rotation_euler = (0, -CAM_D, CAM_H), (math.radians(90), 0, 0)
scene.camera = co
only_head = bpy.data.collections.new("hanya_kepala")
only_head.objects.link(bpy.data.objects["kepala"])
_l = bpy.data.lights.new("kilau_pipi", "AREA")
_l.energy, _l.size, _l.color = 2.8, 0.3, (1.0, 0.94, 0.86)
_o = obj("kilau_pipi", _l)
_o.location = Vector((-0.85, -1.25, 1.95))
_o.rotation_euler = (_o.location - Vector((-0.08, -0.1, 1.27))).to_track_quat("Z", "Y").to_euler()
_o.light_linking.receiver_collection = only_head

world = bpy.data.worlds.new("langit")
scene.world = world
world.use_nodes = True
nt = world.node_tree
bg = next(n for n in nt.nodes if n.type == "BACKGROUND")
tc = nt.nodes.new("ShaderNodeTexCoord")
sep = nt.nodes.new("ShaderNodeSeparateXYZ")
ramp = nt.nodes.new("ShaderNodeValToRGB")
nt.links.new(tc.outputs["Generated"], sep.inputs[0])
nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
els = ramp.color_ramp.elements
els[0].position, els[0].color = 0.0, (*lin((158, 204, 242)), 1)
els[1].position, els[1].color = 0.045, (*lin((108, 176, 238)), 1)
e = els.new(0.11)
e.color = (*lin((92, 152, 228)), 1)
tc2, mp_, noise_, cr, mx = (nt.nodes.new(t) for t in ("ShaderNodeTexCoord", "ShaderNodeMapping", "ShaderNodeTexNoise",
                                                    "ShaderNodeValToRGB", "ShaderNodeMix"))
mx.data_type = "RGBA"
mp_.inputs["Scale"].default_value = (5, 5, 16)
noise_.inputs["Scale"].default_value = 1.0
noise_.inputs["Detail"].default_value = 9
noise_.inputs["Roughness"].default_value = 0.68
cr.color_ramp.elements[0].position, cr.color_ramp.elements[1].position = 0.56, 0.92
nt.links.new(tc2.outputs["Generated"], mp_.inputs["Vector"])
nt.links.new(mp_.outputs["Vector"], noise_.inputs["Vector"])
nt.links.new(noise_.outputs["Fac"], cr.inputs["Fac"])
nt.links.new(cr.outputs["Color"], mx.inputs[0])
nt.links.new(ramp.outputs["Color"], mx.inputs[6])
mx.inputs[7].default_value = (*lin((252, 252, 250)), 1)
dirn = Vector((-12.0, 60.0, 6.8)).normalized()
dot_, pw_, pw2_, sc_, add_ = (nt.nodes.new(t) for t in ("ShaderNodeVectorMath", "ShaderNodeMath", "ShaderNodeMath",
                                                  "ShaderNodeVectorMath", "ShaderNodeVectorMath"))
dot_.operation, pw_.operation, pw2_.operation, sc_.operation, add_.operation = "DOT_PRODUCT", "POWER", "POWER", "SCALE", "ADD"
dot_.inputs[1].default_value = dirn
pw_.inputs[1].default_value = 65
pw_.use_clamp = True
nt.links.new(tc2.outputs["Generated"], dot_.inputs[0])
nt.links.new(dot_.outputs["Value"], pw_.inputs[0])
sc_.inputs[0].default_value = (0.85, 0.68, 0.4)
nt.links.new(pw_.outputs[0], sc_.inputs["Scale"])
nt.links.new(mx.outputs[2], add_.inputs[0])
nt.links.new(sc_.outputs[0], add_.inputs[1])
nt.links.new(add_.outputs[0], bg.inputs["Color"])
bg.inputs["Strength"].default_value = 0.66

def sun(name, direction, energy, colour, angle=8):
    l = bpy.data.lights.new(name, "SUN")
    l.energy, l.color, l.angle = energy, colour, math.radians(angle)
    o = obj(name, l)
    o.rotation_euler = Vector(direction).to_track_quat("Z", "Y").to_euler()
sun("matahari", (-0.7, -0.5, 0.5), 3.1, (1.0, 0.8, 0.56), 12)
sun("isi", (0.5, -0.82, 0.2), 1.15, (0.86, 0.9, 1.0), 40)
sun("tepi", (-0.6, 0.55, 0.55), 4.0, (1.0, 0.72, 0.36), 4)
sun("tepi_kerbau", (-0.85, 0.45, 0.3), 3.0, (1.0, 0.66, 0.28), 3)
bpy.data.objects["tepi_kerbau"].light_linking.receiver_collection = bpy.data.collections["Kerbau"]

scene.render.engine = "CYCLES"
scene.cycles.samples = int(os.environ.get("SAMPLES", "128"))
scene.cycles.use_denoising = True
scene.cycles.transparent_max_bounces = 16
prefs = bpy.context.preferences.addons["cycles"].preferences
for kind in ("OPTIX", "CUDA", "HIP", "ONEAPI"):
    try:
        prefs.compute_device_type = kind
    except TypeError:
        continue
    prefs.get_devices()
    gpus = [d for d in prefs.devices if d.type == kind]
    if gpus:
        for d in prefs.devices:
            d.use = d.type == kind
        scene.cycles.device = "GPU"
        print("GPU", kind)
        break
scene.view_settings.view_transform = "Standard"
scene.view_settings.exposure = 0.36
try:
    scene.view_settings.look = "Medium High Contrast"
except TypeError:
    pass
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
    glow_ = np.clip(a[..., :3] - 0.86, 0, None) * np.array((1.0, 0.86, 0.6), np.float32)
    k = max(3, w // 60)
    for _ in range(3):
        for ax in (0, 1):
            pad = [(k + 1, k) if i == ax else (0, 0) for i in range(3)]
            c = np.cumsum(np.pad(glow_, pad, mode="edge"), axis=ax, dtype=np.float64)
            n = glow_.shape[ax]
            glow_ = ((np.take(c, range(2 * k + 1, 2 * k + 1 + n), ax) - np.take(c, range(n), ax)) / (2 * k + 1)).astype(np.float32)
    a[..., :3] = 1 - (1 - a[..., :3]) * (1 - np.clip(glow_ * 1.5, 0, 0.9))
    yy_, xx_ = np.mgrid[0:h, 0:w].astype(np.float32)
    dx_, dy_ = xx_ + 0.02 * w, yy_ - 1.04 * h
    ang = np.arctan2(dy_, dx_)
    rays = np.clip(np.sin(ang * 29) * 0.6 + np.sin(ang * 17 + 1.3) * 0.6, 0, 1)
    rays = rays * np.exp(-np.hypot(dx_, dy_) / (0.45 * w)) * 0.14
    a[..., :3] = 1 - (1 - a[..., :3]) * (1 - rays[..., None] * np.array((1.0, 0.86, 0.56), np.float32))
    lum = a[..., :3] @ np.array((0.3, 0.59, 0.11), np.float32)
    a[..., :3] = np.clip(lum[..., None] + (a[..., :3] - lum[..., None]) * 1.12, 0, 1) ** 0.94
    img.pixels.foreach_set(a.ravel())
    img.filepath_raw, img.file_format = path, "PNG"
    img.save()
bloom(scene.render.filepath)
side = os.environ.get("SIDE_VIEW")
if side:
    cam.lens, cam.shift_x, cam.shift_y, cam.dof.use_dof = 33, 0, 0, False
    scene.cycles.samples = 24
    scene.render.resolution_x = scene.render.resolution_y = 800
    for tag, eye, target in (("kiri", (-6.5, -3.5, 3.2), (0, 3, 0.5)), ("kanan", (9, 4, 2.6), (0.5, 6, 0)),
                             ("skala", (-34, 17, 4.5), (2, 17, -0.5)), ("atas", (-3, -10, 17), (0, 17, -1))):
        eye, target = Vector(eye), Vector(target)
        co.location, co.rotation_euler = eye, (eye - target).to_track_quat("Z", "Y").to_euler()
        scene.render.filepath = side + "_" + tag + ".png"
        bpy.ops.render.render(write_still=True)
dg = bpy.context.evaluated_depsgraph_get()
def height(objs):
    zs = [(o.matrix_world @ Vector(c)).z for o in objs if o.type in ("MESH", "CURVE") for c in o.bound_box]
    return max(zs) - min(zs)
bpy.context.view_layer.update()
print("DONE TINGGI orang %.2f kerbau %.2f rumah %.2f m" % (
    height(list(bpy.data.collections["Karakter"].objects)), height(list(bpy.data.collections["Kerbau"].objects)),
    height([o for o in bpy.data.collections["Rumah"].objects if o.name.startswith("Rumah_")])))
print("DONE", scene.render.engine, len(scene.objects))
