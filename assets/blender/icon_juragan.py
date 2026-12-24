# Rebuilds the Juragan Desa icon as a 3D scene, laid out in the pixel space of the 1932px reference.
# Run: blender --background --python assets/blender/icon_juragan.py
import bpy, bmesh, math, random, os
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
random.seed(7)
D, HORIZON_PY = 60.0, 560.0
HZ = (966 - HORIZON_PY) / 100

ZG = -18.0
KEYS = [(-600, ZG), (6, ZG), (18, -12.0), (30, -6.0), (50, 0.0), (70, 1.5), (100, 2.0), (700, 2.0)]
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
    a = np.zeros((n, n, 3), np.float32) + (166, 54, 26)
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
                stamp(cx + 105 * math.cos(ang), cy + 105 * math.sin(ang), 42, 2, (98, 74, 40), -ang)
            stamp(cx, cy, 82, 7, (188, 46, 30), i)
            stamp(cx, cy, 44, 7, (226, 108, 42), i + 0.45)
            stamp(cx, cy, 17, 12, (94, 56, 34))
    return image_from("batik", a)

def plaid():
    n = 512
    bands = [(0, 70, (92, 44, 34)), (70, 84, (222, 196, 160)), (84, 150, (150, 96, 70)),
             (150, 162, (196, 92, 40)), (162, 220, (74, 36, 32)), (220, 256, (186, 156, 128))]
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
skin = mat("kulit", (226, 164, 120), 0.5)
_b = next(n for n in skin.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
_b.inputs["Subsurface Weight"].default_value = 0.35
_b.inputs["Subsurface Scale"].default_value = 0.35
skin_dark = mat("kulit_bayang", (196, 128, 90), 0.5)
hair = mat("rambut", (34, 26, 24), 0.5)
felt = mat("peci", (36, 30, 29), 0.85)
_b = next(n for n in felt.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
_b.inputs["Sheen Weight"].default_value = 0.85
_b.inputs["Sheen Roughness"].default_value = 0.35
_b.inputs["Sheen Tint"].default_value = (*lin((176, 140, 112)), 1)
ink = mat("tinta", (24, 17, 15), 0.4)
shirt = mat("batik", image=batik(), scale=0.082, rough=0.7)
sarung = mat("sarung", image=plaid(), scale=0.33, rough=0.85)
gold = mat("emas", (250, 190, 60), 0.25, 1.0)
gem = mat("permata", (246, 250, 255), 0.02, 0.85, emit=0.12)
_b = next(n for n in gem.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
_b.inputs["IOR"].default_value = 2.4
grain = mat("gabah", (214, 160, 62), 0.42)
grain_b = mat("gabah_tua", (176, 122, 44), 0.5)
grain_c = mat("gabah_muda", (234, 192, 98), 0.4)
straw = mat("jerami", (206, 166, 66), 0.55)
leafy = mat("daun_kering", (196, 156, 48), 0.55)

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

# ---------------------------------------------------------------- character
group("Karakter")
slab("torso", [(760, 1150), (1330, 1100), (1490, 1235), (1520, 1500), (1500, 2150), (560, 2150),
               (540, 1500), (640, 1170)], 0.0, 3.0, shirt, 0.9)
slab("leher", [(830, 1080), (1150, 1080), (1150, 1220), (966, 1425), (830, 1200)], -0.12, 1.5, skin, 0.15)
for sx, pts in (("L", [(700, 1150), (848, 1122), (968, 1420), (842, 1395), (735, 1262)]),
                ("R", [(968, 1420), (1132, 1112), (1272, 1150), (1188, 1285), (1052, 1430)])):
    slab("kerah_" + sx, pts, -0.45, 0.4, shirt, 0.08)
ball("kancing", P(982, 1395, -0.3), (0.22, 0.12, 0.22), mat("kancing", (110, 48, 30), 0.3))
slab("sarung", [(1230, 1075), (1340, 1048), (1505, 1130), (1530, 1270), (1450, 1540), (1240, 1890), (960, 2230),
                (820, 2340), (470, 2340), (640, 2090), (890, 1760), (1100, 1430), (1205, 1190)], -0.85, 0.9, sarung, 0.35)
for i, pix in enumerate(([(1270, 1100), (1215, 1330), (1010, 1690), (800, 2050)],
                         [(1420, 1130), (1340, 1390), (1150, 1760), (950, 2090)])):
    stroke("sarung_lipat_%d" % i, pix, -0.93, 26, sarung)

def limb(name, a, b, width, material, depth=None, round_=0.34):
    d = b - a
    o = box(name, (a + b) / 2, (width, depth or width, d.length + width * 0.45), material, width * round_)
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = d.to_track_quat("Z", "Y")
    return o

brocade = mat("manset_emas", (184, 96, 30), 0.65)
ARM = {"kiri": (P(540, 1330, 1.0), P(260, 1860, 0.0), P(610, 1720, -1.9)),
       "kanan": (P(1530, 1310, 1.0), P(1745, 1850, -0.3), P(1340, 1850, -1.9))}
for side, (sh, el, wr) in ARM.items():
    path = [sh, sh.lerp(el, 0.55), el, el.lerp(wr, 0.5), wr.lerp(el, 0.12), wr]
    tube("lengan_" + side, path, 1.0, shirt, [1.4, 1.26, 1.18, 1.1, 1.06, 1.06])
    ball("bahu_" + side, sh, (1.34, 1.34, 1.34), shirt)
    brocade = mat("manset", image=noise_tex("brokat", (206, 154, 62), (112, 52, 26), 48), scale=0.55, rough=0.5)
    tube("manset_" + side, [wr.lerp(el, 0.42), wr.lerp(el, 0.1)], 1.13, brocade, smooth=False)
    _u = (wr - el).normalized()
    _a = _u.cross(Vector((0, 1, 0))).normalized()
    _b = _u.cross(_a)
    for k, tt in enumerate((0.42, 0.1)):
        tube("manset_lis_%s_%d" % (side, k), [wr.lerp(el, tt) + (_a * math.cos(x) + _b * math.sin(x)) * 1.13
                                             for x in np.linspace(0, 2 * math.pi, 33)], 0.035,
             mat("lis_manset", (214, 160, 58), 0.4, 0.6), smooth=False)


trousers = mat("celana", (52, 40, 36), 0.85)
sandal = mat("sandal", (110, 70, 38), 0.6)
box("pinggul", Vector((0.0, 1.5, -12.6)), (8.4, 3.1, 3.2), shirt, 1.3)
for side, x in (("kiri", -2.3), ("kanan", 2.3)):
    limb("paha_" + side, Vector((x, 1.5, -13.6)), Vector((x, 1.5, -17.2)), 3.2, trousers, 2.9, 0.25)
    box("kaki_sandal_" + side, Vector((x, 0.9, -17.6)), (3.4, 4.4, 0.8), sandal, 0.3)
slab("rambut_belakang", [(612, 480), (1322, 480), (1328, 780), (1260, 900), (700, 900), (614, 780)], 2.6, 0.9, hair, 0.4)

HROW = [505, 540, 580, 650, 760, 860, 940, 1000, 1045, 1085, 1118, 1140]
HWID = [235, 295, 335, 346, 356, 382, 404, 398, 364, 298, 202, 80]
HMID, HALF = 1.1, 2.1

def NE_at(py):
    return float(np.interp(py, [505, 850, 1000, 1140], [3.6, 3.4, 2.7, 2.3]))
def bulge(px, py):
    g = lambda cx, cy, rx, ry: math.exp(-(((px - cx) / rx) ** 2 + ((py - cy) / ry) ** 2))
    return 0.66 * (g(742, 905, 100, 100) + g(1190, 905, 100, 100)) + 0.44 * g(966, 1094, 185, 34) - 0.16 * g(966, 1052, 175, 18) + 0.1 * g(966, 800, 45, 60)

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

for side, pts in (("kiri", [(592, 540), (690, 500), (672, 640), (632, 702), (630, 802), (608, 798), (590, 650)]),
                  ("kanan", [(1240, 500), (1340, 545), (1338, 680), (1322, 802), (1300, 800), (1296, 690), (1256, 610)])):
    slab("rambut_" + side, pts, -1.12, 3.6, hair, 0.22)

# peci: six-sided, with the front crease of the reference
def peci():
    ring = lambda py, hw, yf, cx: [P(cx - hw, py + 8, -0.7), P(cx - hw * 0.55, py, yf), P(cx, py - 6, yf - 0.55),
                                   P(cx + hw * 0.55, py, yf), P(cx + hw, py + 8, -0.7),
                                   P(cx + hw * 0.6, py - 10, 3.0), P(cx - hw * 0.6, py - 10, 3.0)]
    rings_ = [ring(545, 380, -1.45, 966), ring(360, 364, -1.4, 965), ring(240, 350, -1.35, 964),
              ring(182, 330, -1.28, 964), ring(146, 296, -1.16, 964), ring(124, 236, -0.95, 964)]
    lo = rings_[0]
    lo[0], lo[4] = P(588, 578, -0.7), P(1346, 578, -0.7)
    lo[1], lo[3] = P(690, 520, -1.45), P(1245, 524, -1.45)
    lo[2] = P(966, 488, -2.0)
    n = 7
    verts = [v for rg in rings_ for v in rg]
    faces = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i)
             for k in range(len(rings_) - 1) for i in range(n)]
    faces += [tuple(range(n)), tuple(range(len(verts) - 1, len(verts) - n - 1, -1))]
    o = bevel(mesh("peci", verts, faces, felt), 0.75, 8)
    o.modifiers["Bevel"].angle_limit = math.radians(24)
peci()

F = lambda px, py: surf(px, py) - 0.05
stroke("alis_kiri", [(748, 602), (815, 560), (875, 572), (920, 602)], F, 40, hair, [0.45, 1.1, 1, 0.5])
stroke("alis_kanan", [(1008, 648), (1080, 632), (1140, 618), (1188, 638)], F, 40, hair, [0.55, 1, 1.1, 0.4])
for n, cx in (("kiri", 862), ("kanan", 1074)):
    ball("mata_" + n, P(cx, 732, surf(cx, 732) + 0.02), (0.42, 0.15, 0.44), mat("mata", (6, 5, 5), 1.0))
    next(n for n in mats["mata"].node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Specular IOR Level"].default_value = 0.0
    stroke("kelopak_" + n, [(cx - 66, 712), (cx, 706), (cx + 64, 710)], F, 24, ink, [0.3, 1, 0.8])
    stroke("kantung_" + n, [(cx - 40, 789), (cx, 798), (cx + 40, 788)], F, 8, skin_dark, [0.2, 1, 0.2])
stroke("mulut", [(835, 936), (900, 956), (1000, 954), (1075, 922), (1128, 868)], F, 17, ink, [0.3, 1, 1, 0.9, 0.7])
stroke("sudut_mulut", [(1106, 854), (1136, 872), (1146, 900)], F, 13, ink, [0.5, 1, 0.3])
stroke("dagu", [(925, 985), (975, 975), (1030, 968)], F, 12, skin_dark, [0.2, 1, 0.2])
stroke("dagu_lipat", [(850, 1078), (966, 1096), (1085, 1074)], F, 9, skin_dark, [0.1, 1, 0.1])
stroke("pipi", [(655, 930), (672, 985), (715, 1025)], F, 8, skin_dark, [0.2, 1, 0.2])
for _side, _pts in (("kiri", [(800, 872), (782, 925), (806, 975)]), ("kanan", [(1150, 850), (1182, 902), (1164, 966)])):
    stroke("pipi_senyum_" + _side, _pts, F, 12, skin_dark, [0.15, 1, 0.1])
stroke("kerut", [(975, 590), (985, 625), (1002, 642)], F, 9, skin_dark, [0.3, 1, 0.4])
for side, x0, y0, sgn in (("kiri", 945, 877, -1), ("kanan", 982, 873, 1)):
    for i in range(34):
        t = i / 33
        x = x0 + sgn * t * 105 + random.uniform(-4, 4)
        y = y0 + (30 * t if sgn < 0 else -4 * t) + random.uniform(-4, 4)
        stroke("kumis_%s_%d" % (side, i), [(x, y), (x + sgn * 14, y + 20)], F, 7, hair, [1, 0.3])

slab("plaket", [(945, 1335), (1012, 1335), (1030, 2000), (955, 2000)], -0.32, 0.3, shirt, 0.08)
for py in (1475, 1600):
    ball("kancing_%d" % py, P(982, py, -0.5), (0.27, 0.16, 0.27), mat("kancing", (92, 46, 24), 0.25))
for n, pix in (("kiri", [(700, 1150), (735, 1262), (842, 1395), (968, 1420)]),
               ("kanan", [(968, 1420), (1052, 1430), (1188, 1285), (1272, 1150)])):
    stroke("kerah_lis_" + n, pix, -0.5, 9, mat("lis_kerah", (190, 128, 54), 0.6))
for i, (pix, y, w) in enumerate((
        ([(1300, 1075), (1210, 1260), (1060, 1520), (880, 1800), (640, 2120), (520, 2320)], -0.95, 88),
        ([(1420, 1100), (1360, 1280), (1210, 1540), (1030, 1830), (800, 2130), (690, 2330)], -0.95, 100),
        ([(1500, 1165), (1470, 1340), (1340, 1580), (1170, 1870), (960, 2160), (860, 2340)], -0.8, 84),
        ([(1530, 1780), (1330, 1930), (1060, 2070), (760, 2200), (560, 2300)], -0.75, 130),
        ([(1540, 1920), (1360, 2070), (1100, 2190), (840, 2300)], -0.6, 110))):
    stroke("sarung_gelung_%d" % i, pix, y + (0.34 if i % 2 else -0.12), w * 1.26, sarung, [0.6] + [1] * (len(pix) - 2) + [0.55])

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

def hand(tag, grip, angle, wrist):
    f, t, point = grip_frame(grip, angle)
    verts, faces = [], []
    for v, length in ((-1.32, 118), (-0.44, 132), (0.44, 126), (1.32, 108)):
        degs = [-62 + (length + 62) * i / 13 for i in range(14)]
        path = [point(d, v) for d in degs]
        wide = [float(np.interp(i / 13, [0, 0.3, 0.75, 1], [0.46, 0.455, 0.435, 0.39])) for i in range(14)]
        thick = [float(np.interp(i / 13, [0, 0.18, 0.45, 0.75, 1], [0.5, 0.54, 0.44, 0.42, 0.36])) for i in range(14)]
        loft(verts, faces, path, wide, thick, t, 2.7)
    knuckle = P(grip[0], grip[1], -2.78) - f * 1.05
    back = [wrist, wrist.lerp(knuckle, 0.35) + Vector((0, -0.2, 0)), wrist.lerp(knuckle, 0.7) + Vector((0, -0.22, 0)),
            knuckle, P(grip[0], grip[1], -3.0) - f * 0.62]
    loft(verts, faces, back, [1.05, 1.36, 1.66, 1.76, 1.66], [0.92, 0.96, 0.82, 0.6, 0.36], t, 2.9, cap=0.5)
    o = mesh("telapak_" + tag, verts, faces, skin)
    m = o.modifiers.new("Remesh", "REMESH")
    m.mode, m.voxel_size, m.use_smooth_shade = "VOXEL", 0.045, True
    sm = o.modifiers.new("Halus", "SMOOTH")
    sm.factor, sm.iterations = 0.6, 7

hand("kiri", (850, 1565), 24, P(610, 1720, -1.9))
hand("kanan", (1168, 2012), 212, P(1340, 1850, -1.9))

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
        [((255, 255, 255), 0.6, 0.9), ((255, 232, 180), 1.0, 0.25), ((150, 146, 140), 1.0, 0.0),
         ((255, 250, 238), 1.0, 0.1)])]
    for m in facets:
        o.data.materials.append(m)
    for poly_ in o.data.polygons:
        poly_.material_index = (0, 2, 4, 1, 3, 2, 1)[poly_.index % 7]
    tube("bezel", circ(S(56), 0.12) + circ(S(56), 0.12)[:1], 0.11, gold, smooth=False)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        ball("cakar_%d" % k, c + Vector((0.5 * math.cos(a), -0.05, 0.5 * math.sin(a))), (0.11, 0.11, 0.11), gold)
    for k, a in enumerate((0, math.pi / 2)):
        d = Vector((math.cos(a), 0, math.sin(a))) * 0.62
        o2 = c + Vector((-0.2, -0.5, 0.2))
        tube("kilat_%d" % k, [o2 - d, o2, o2 + d], 0.035, mat("kilat", (255, 250, 232), 0.5, emit=3.0),
             [0.02, 1, 0.02])
diamond()
bpy.context.view_layer.update()
_f, _t, _point = grip_frame((850, 1565), 24)
_c = _point(6, 0.44)
_n = Vector((_f.x * math.sin(math.radians(20)), -math.cos(math.radians(20)), _f.z * math.sin(math.radians(20)))).normalized()
tube("cincin", [_c + _t * math.copysign(abs(math.cos(x)) ** 0.75, math.cos(x)) * 0.48
                + _n * math.copysign(abs(math.sin(x)) ** 0.75, math.sin(x)) * 0.47
                for x in np.linspace(0, 2 * math.pi, 33)], 0.1, gold, smooth=False)
_new = _c + _n * 0.62
_m = Matrix.Translation(_new) @ Matrix.Scale(0.68, 4) @ Matrix.Translation(-P(834, 1614, -3.9))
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
        o.scale = (0.19, 0.16, 0.37)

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
rope = mat("tali", (178, 138, 70), 0.85)
axis = (P(1100, 1880, -1.95) - P(1035, 1735, -1.95)).normalized()
side_a = axis.cross(Vector((0, 1, 0))).normalized()
side_b = axis.cross(side_a).normalized()
mid = P(1062, 1798, -1.95)
for k in range(6):
    c = mid + axis * (k - 2.5) * 0.24
    tube("tali_%d" % k, [c + (side_a * math.cos(a) + side_b * math.sin(a)) * 1.0 for a in np.linspace(0, 2 * math.pi, 25)],
         0.095, rope, smooth=False)
tube("tali_ujung", [mid + side_b * -0.9, mid + Vector((-0.5, -1.0, -0.9)), mid + Vector((-0.8, -1.0, -1.9))], 0.11, rope)

for i, (b, m, t, w, y) in enumerate([
        ((720, 1360), (460, 1010), (228, 705), 0.55, -1.5), ((640, 1300), (520, 1000), (472, 770), 0.42, -1.8),
        ((790, 1450), (715, 1200), (712, 995), 0.4, -3.2), ((800, 1500), (460, 1230), (20, 1640), 0.55, -3.0),
        ((620, 1350), (260, 1050), (0, 965), 0.6, -1.4), ((700, 1420), (500, 1350), (210, 1620), 0.4, -3.3)]):
    blade("daun_padi_%d" % i, P(*b, y), P(*m, y), P(*t, y), w, leafy)

grass_m = mat("tanah", image=noise_tex("rumput", (150, 160, 72), (106, 130, 56)), scale=0.08, rough=0.9)
paddy = mat("padi_hijau", image=noise_tex("padi", (174, 176, 78), (116, 140, 56)), scale=0.12, rough=0.9)
dirt = mat("pematang", image=noise_tex("tanah_t", (142, 104, 62), (104, 74, 44)), scale=0.15, rough=0.95)
# ---------------------------------------------------------------- buffalo
group("Kerbau")
hide = mat("kerbau", (128, 116, 108), 0.55)
cloth_bump(hide, 1.0)
hide_l = mat("kerbau_moncong", (140, 118, 112), 0.6)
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
    ball("sklera_" + n, P(cx, 852, Y - 0.05), (S(46, Y), 0.22, S(34, Y)), white)
    ball("pupil_" + n, P(cx + 6, 858, Y - 0.3), (S(17, Y), 0.08, S(17, Y)), ink)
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
        path = [(x, y, -1.8), (x + 0.15, y - 0.1, -3.7), (x - 0.05, y - 0.45, -5.2), (x, y, -6.5), (x, y - 0.25, BANK + 0.6)]
        rad = [1.55, 0.92, 0.9, 0.5, 0.68]
    else:
        path = [(x, y - 0.2, -1.6), (x + 0.3, y - 0.8, -3.5), (x - 0.2, y + 0.7, -5.4), (x, y + 0.35, -6.8), (x, y + 0.1, BANK + 0.6)]
        rad = [1.75, 1.15, 0.78, 0.52, 0.68]
    tube("kaki_" + n, [Vector(v_) for v_ in path], 0.95, hide, rad)
    box("kuku_" + n, Vector((x, y - 0.15, BANK + 0.4)), (1.7, 1.9, 0.9), horn, 0.3)
tube("ekor", [Vector((12.0, 14.4, 0.2)), Vector((12.6, 15.4, -2.4)), Vector((12.4, 15.2, -5.0))], 0.22, hide)
ball("ekor_ujung", Vector((12.4, 15.2, -5.5)), (0.4, 0.4, 0.8), hair)
stroke("jerami_mulut", [(1505, 1110), (1620, 1085), (1720, 1115), (1835, 1218)], Y - 0.85, 10, straw)
for i in range(16):
    t = i / 15
    px, py = 1760 + 80 * t, 1140 + 82 * t
    ball("butir_kerbau_%d" % i, P(px + (16 if i % 2 else -10), py + (-10 if i % 2 else 12), Y - 0.88),
         (0.08, 0.07, 0.19), grain, (0, math.radians(135 + (30 if i % 2 else -30)), 0))

# ---------------------------------------------------------------- background
group("Latar")
mesh("sawah", [(x, y, z) for y, z in KEYS for x in (-400, 400)],
     [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(KEYS) - 1)], grass_m, smooth=False)
paddy2 = mat("padi_kuning", image=noise_tex("padi_k", (196, 174, 86), (142, 148, 60)), scale=0.12, rough=0.9)

# rice clumps: a few meshes, instanced
def clump(name, m, eared):
    verts, faces = [], []
    for k in range(13):
        a, h = random.uniform(0, 6.28), random.uniform(0.6, 1.0)
        out = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-out.y, out.x, 0)) * 0.028
        n = len(verts)
        for j in range(5):
            t = j / 4
            c = out * (0.05 + 0.45 * t * t) + Vector((0, 0, h * (t - 0.3 * t * t)))
            w = side * (1 - t * 0.92)
            verts += [c - w, c + w]
        faces += [(n + 2 * j, n + 2 * j + 1, n + 2 * j + 3, n + 2 * j + 2) for j in range(4)]
    o = mesh(name, verts, faces, m)
    me = o.data
    bpy.data.objects.remove(o)
    ears = []
    if eared:
        for k in range(5):
            a = random.uniform(0, 6.28)
            top = Vector((math.cos(a) * 0.22, math.sin(a) * 0.22, random.uniform(0.6, 0.8)))
            ears += [(top + Vector((math.cos(a), math.sin(a), -1.2)) * 0.018 * j, j) for j in range(7)]
    return me, ears
green = mat("rumpun", (114, 144, 52), 0.75)
green2 = mat("rumpun_kuning", (164, 164, 68), 0.75)
clumps = [clump("rumpun_%d" % i, green if i % 2 else green2, i < 3) for i in range(6)]
clumps_slope = clumps[3:]
# terraces rising on the left, each a curved bank with a green top
for i, (py_top, right, y) in enumerate([(830, 700, 24), (770, 670, 30), (705, 640, 36), (645, 590, 42),
                                        (590, 500, 48), (545, 390, 54)]):
    for part, a, b, m, dy in (("atas", py_top - 8, py_top + 34, paddy2 if i % 2 else paddy, 0.0), ("tebing", py_top + 30, py_top + 62, dirt, 0.3)):
        xs = [-520 + (right + 520) * k / 14 for k in range(15)]
        top_edge = [(x, a + (34 if x > right - 1 else 0) * 0.6 + random.uniform(-9, 9) + 14 * max(0, x / right) ** 3) for x in xs]
        low_edge = [(x - (30 if x > right - 1 else 0), b + random.uniform(-9, 9) + 30 * max(0, x / right) ** 3) for x in xs]
        slab("teras_%s_%d" % (part, i), top_edge + low_edge[::-1], y + dy, 5.0, m, 0.4)
    if i == 0:
        top = [P(-520, py_top + 55, y + 0.5), P(right - 40, py_top + 85, y + 0.5)]
        foot = [Vector((v.x, y - 9, H(y - 9) - 0.3)) for v in top]
        mesh("teras_lereng", [top[0], top[1], foot[1], foot[0]], [(0, 1, 2, 3)], paddy, smooth=False)
        for k in range(1100):
            u, t = random.random(), random.random()
            me, _ = random.choice(clumps_slope)
            o = obj("lereng_%d" % k, me)
            o.location = top[0].lerp(top[1], u).lerp(foot[0].lerp(foot[1], u), t)
            r_ = random.uniform(0.9, 1.7)
            o.scale, o.rotation_euler = (r_, r_, r_), (0, 0, random.uniform(0, 6.28))
    else:
        slab("teras_dasar_%d" % i, [(-520, py_top + 45), (right - 40, py_top + 75), (right - 40, py_top + 125),
                                    (-520, py_top + 125)], y + 0.8, 3.5, paddy, 0.8)

leaf = mat("daun", (66, 134, 36), 0.6)
leaf2 = mat("daun_muda", (108, 164, 42), 0.6)
bark = mat("batang_kelapa", (146, 116, 78), 0.9)
nut = mat("kelapa", (122, 120, 40), 0.6)
def rings(i, base, mid, top, y, size):
    b, m, t = P(*base, y), P(*mid, y), P(*top, y)
    for k in range(1, 16):
        u = k / 16
        c = b * (1 - u) ** 2 + (m * 2 - (b + t) / 2) * 2 * u * (1 - u) + t * u * u
        w = S(size * 0.075, y) * (1.55 - 0.75 * u)
        tube("ruas_%d_%d" % (i, k), [c + Vector((w * math.cos(a), w * math.sin(a), 0)) for a in np.linspace(0, 6.29, 13)],
             w * 0.14, mat("ruas", (104, 80, 52), 0.95), smooth=False)

def palm(i, base, mid, top, y, size):
    b, m, t = P(*base, y), P(*mid, y), P(*top, y)
    tube("kelapa_akar_%d" % i, [Vector((b.x, b.y, H(y) - 0.5)), b], S(size * 0.11, y), bark, smooth=False)
    tube("kelapa_batang_%d" % i, [b, m, t], S(size * 0.075, y), bark, [1.5, 1, 0.75])
    R = S(size, y)
    for k in range(13):
        a = math.radians(-35 + k * 250 / 12 + random.uniform(-9, 9))
        tip = t + Vector((math.cos(a) * R, random.uniform(-0.6, 0.6) * R, math.sin(a) * R * 0.55 - R * 0.22))
        md = t + Vector((math.cos(a) * R * 0.6, (tip.y - t.y) * 0.5, math.sin(a) * R * 0.75 + R * 0.12))
        d = []
        for s in range(14):
            u = s / 13
            d.append(t * (1 - u) ** 2 + md * 2 * u * (1 - u) + tip * u * u)
        tube("pelepah_%d_%d" % (i, k), d, S(size * 0.012, y), leaf2)
        for s in range(1, 13):
            along = (d[s + 1] - d[s - 1]).normalized()
            side = along.cross(Vector((0, 1, 0))).normalized()
            for sgn in (-1, 1):
                end = d[s] + side * sgn * R * 0.34 * math.sin(math.pi * (s + 1) / 15) + along * R * 0.2
                end.z -= R * random.uniform(0.08, 0.16)
                blade("anak_%d_%d_%d_%d" % (i, k, s, sgn), d[s], d[s].lerp(end, 0.45) + Vector((0, 0, R * 0.05)), end,
                      R * 0.028, leaf if (k + s) % 3 else leaf2)
    for k in range(4):
        ball("buah_%d_%d" % (i, k), t + Vector((random.uniform(-.1, .1) * R, -0.08 * R, -random.uniform(.05, .14) * R)),
             (R * 0.075,) * 3, nut)

for i, args in enumerate([
        ((135, 700), (100, 470), (135, 300), 56, 175), ((372, 700), (395, 520), (388, 395), 60, 120),
        ((28, 660), (20, 560), (42, 455), 62, 80), ((420, 700), (415, 610), (418, 538), 70, 62),
        ((522, 700), (515, 580), (540, 500), 66, 92), ((1605, 760), (1560, 590), (1500, 432), 42, 150),
        ((1900, 720), (1880, 430), (1815, 255), 40, 185), ((1350, 700), (1365, 620), (1382, 545), 80, 70)]):
    palm(i, *args)
    rings(i, *args)

def banana(i, px, py, y, size):
    base = P(px, py, y)
    R = S(size, y)
    tube("pisang_batang_%d" % i, [Vector((base.x, base.y, H(y) - 0.5)), base], R * 0.09, leaf2)
    for k in range(7):
        a = math.radians(10 + k * 27 + random.uniform(-8, 8))
        tip = base + Vector((math.cos(a) * R, random.uniform(-.3, .3) * R, math.sin(a) * R))
        blade("pisang_%d_%d" % (i, k), base, base + (tip - base) * 0.55 + Vector((0, 0, R * 0.35)), tip, R * 0.34,
              leaf2 if k % 2 else leaf)
for i, a in enumerate([(1540, 700, 50, 75), (40, 540, 52, 70), (300, 560, 72, 55)]):
    banana(i, *a)

tree = mat("rimbun", (74, 126, 52), 0.9)
far = mat("bukit", (112, 158, 138), 1.0, emit=0.12)
far2 = mat("bukit_jauh", (150, 188, 196), 1.0, emit=0.25)
for i, (px, py, rx, rz, y, m) in enumerate([
        (120, 640, 420, 220, 130, far), (1750, 620, 480, 200, 140, far), (900, 640, 600, 130, 190, far2),
        (1350, 650, 350, 150, 170, far2), (450, 650, 300, 130, 180, far2)]):
    ball("bukit_%d" % i, P(px, py, y), (S(rx, y), 6, S(rz, y)), m)
bush = ball_mesh("semak", tree, 10, 8)
for i in range(520):
    px = random.uniform(-600, 2500)
    y = random.uniform(62, 100)
    high = max(0, 1 - px / 420) * 150 + max(0, (px - 1450) / 400) * 90
    py = random.uniform(575 - high, 665)
    o = obj("semak_%d" % i, bush)
    r = S(random.uniform(22, 48), y)
    o.location = P(px, py, y)
    o.location.z = H(y) + r * 0.6 + S(high * random.uniform(0, 0.5), y)
    o.scale = (r, r, r * random.uniform(0.8, 1.25))

def plant(px, y, h, tag):
    me, ears = random.choice(clumps)
    pos = Vector(((px - 966) / 100 * (D + y) / D, y, H(y)))
    rot = random.uniform(0, 6.28)
    o = obj("tanaman_" + tag, me)
    o.location, o.scale, o.rotation_euler = pos, (h, h, h), (0, 0, rot)
    return pos, ears, rot, h
for i in range(3600):
    y = random.uniform(-4, 18) if i < 1500 else random.uniform(18, 110)
    plant(random.uniform(-550, 2450), y, random.uniform(1.6, 2.6), str(i))
for i, (py_top, right, y) in enumerate([(830, 700, 24), (770, 670, 30), (705, 640, 36), (645, 590, 42),
                                        (590, 500, 48), (545, 390, 54)]):
    for k in range(220):
        px = random.uniform(-500, right - 10)
        me, _ = random.choice(clumps)
        o = obj("tepi_%d_%d" % (i, k), me)
        o.location = P(px, py_top + random.uniform(-6, 44), y - 0.3)
        r_ = S(random.uniform(16, 50), y)
        o.scale, o.rotation_euler = (r_, r_, r_), (0, 0, random.uniform(0, 6.28))
# near stalks across the bottom edge, out of focus
for i in range(150):
    u = random.uniform(-80, 2010)
    y = random.uniform(-7, -3.6) if 260 < u < 1650 else random.uniform(-6, 2)
    edge = min(1, abs(u - 965) / 965)
    v = random.uniform(1960, 2080) - 500 * edge ** 3 * random.random()
    me, ears = random.choice(clumps[:3])
    top = q(u, v, y)
    h = qs(random.uniform(270, 430) + 180 * edge ** 2, y)
    pos, rot = top - Vector((0, 0, h * 0.75)), random.uniform(0, 6.28)
    o = obj("depan_%d" % i, me)
    o.location, o.scale, o.rotation_euler = pos, (h, h, h), (0, 0, rot)
    for p_, j in ears[::1 if i % 2 else 3]:
        g = obj("butir_depan", grain_mes[i % 3])
        g.location = pos + Matrix.Rotation(rot, 3, "Z") @ (p_ * h)
        g.scale = (0.075, 0.075, 0.16)

tall_green = mat("rumpun_depan", (104, 150, 40), 0.7)
for i in range(70):
    left = i % 2 == 0
    u = random.uniform(-90, 330) if left else random.uniform(1640, 2030)
    y = random.uniform(-5.5, -1.0)
    edge = min(1, abs(u - 965) / 965)
    top = q(u, random.uniform(1500, 1850) + 260 * (1 - edge), y)
    base = q(u + random.uniform(-70, 70), 2150, y)
    for k in range(5):
        tip = top + Vector((random.uniform(-1.6, 1.6), random.uniform(-0.6, 0.6), random.uniform(-1.6, 0.5)))
        blade("rumput_depan_%d_%d" % (i, k), base, base.lerp(top, 0.8) + Vector((0, 0, 1.0)), tip,
              random.uniform(0.2, 0.34), tall_green)
    if i % 3 == 0:
        droop = top + Vector((random.uniform(0.6, 1.6) * (1 if left else -1), 0, -1.3))
        curve = lambda t: base * (1 - t) ** 2 + (top + Vector((0, 0, 1.2))) * 2 * t * (1 - t) + droop * t * t
        tube("batang_depan_%d" % i, [curve(k / 8) for k in range(9)], 0.05, straw)
        for k in range(16):
            t = 0.62 + 0.38 * k / 15
            g = obj("butir_depan_t_%d_%d" % (i, k), grain_mes[k % 3])
            g.location = curve(t) + Vector((0.11 if k % 2 else -0.11, 0, 0))
            g.rotation_euler = (0, math.radians(150 if k % 2 else 210), 0)
            g.scale = (0.1, 0.1, 0.25)

# ---------------------------------------------------------------- houses
group("Rumah")
wall = mat("anyaman", image=noise_tex("bambu", (196, 164, 108), (148, 112, 70), 64), scale=0.45, rough=0.9)
weave = mat("anyaman_garis", (150, 116, 74), 0.9)
wood = mat("kayu", (108, 72, 44), 0.8)
tile = mat("genteng", (164, 80, 48), 0.7)
tile_d = mat("genteng_tua", (128, 60, 38), 0.75)

def poly(name, pts, y, thick, m, round_=0.1):
    pix = [(968 + (u - 965) / 0.755, 706 + (v - 645) / 0.755) for u, v in pts]
    return slab(name, pix, y, thick, m, round_)

def beam(name, a, b, w, y, m=None):
    return tube(name, [q(*a, y), q(*b, y)], qs(w, y) / 2, m or wood, smooth=False)

def roof(name, quad, y_front, y_back, rows, cols):
    """quad: ridge-left, ridge-right, eave-right, eave-left pixels; tiles as rows of round ridges."""
    rl, rr, er, el = (Vector((u, v, 0)) for u, v in quad)
    verts = [q(rl.x, rl.y, y_back), q(rr.x, rr.y, y_back), q(er.x, er.y, y_front), q(el.x, el.y, y_front)]
    mesh(name, verts, [(0, 1, 2, 3)], tile_d, smooth=False)
    for c in range(cols + 1):
        t = c / cols
        a, b = verts[0].lerp(verts[1], t), verts[3].lerp(verts[2], t)
        for k in range(rows):
            p0, p1 = a.lerp(b, k / rows), a.lerp(b, (k + 1.12) / rows)
            tube("%s_%d_%d" % (name, c, k), [p0 + Vector((0, -0.12, 0)), p1 + Vector((0, -0.32, 0))],
                 (b - verts[3].lerp(verts[2], min(1, t + 1 / cols))).length * 0.36, tile, smooth=False)

Y = 40
poly("gevel", [(1420, 565), (1578, 420), (1740, 565)], Y + 0.4, 3, wall)
poly("dinding", [(1425, 560), (1925, 560), (1925, 790), (1425, 790)], Y + 0.5, 5, wall)
for i in range(1440, 1920, 34):
    beam("anyam_a%d" % i, (i, 575), (i + 30, 775), 3, Y + 0.3, weave)
    beam("anyam_b%d" % i, (i + 30, 575), (i, 775), 3, Y + 0.3, weave)
roof("atap_utama", [(1575, 378), (1900, 430), (1960, 590), (1690, 545)], Y - 2.5, Y + 2, 7, 12)
roof("atap_teras", [(1455, 540), (1700, 548), (1660, 612), (1362, 605)], Y - 4, Y, 3, 11)
beam("lis_kiri", (1395, 578), (1578, 385), 20, Y - 2.6)
beam("lis_kanan", (1578, 385), (1700, 540), 18, Y - 2.6)
for u in (1425, 1560, 1715, 1915):
    beam("tiang_%d" % u, (u, 560), (u, 790), 20, Y - 1.5)
    beam("kaki_rumah_%d" % u, (u, 790), (u, 905), 26, Y - 1.5)
beam("lantai_rumah", (1400, 795), (1945, 795), 30, Y - 2)
for x0, x1 in ((1425, 1500), (1590, 1715)):
    beam("pagar_%d" % x0, (x0, 728), (x1, 728), 12, Y - 3)
    for u in range(x0, x1 + 1, 18):
        beam("jeruji_%d" % u, (u, 728), (u, 790), 8, Y - 3)
poly("pintu", [(1520, 640), (1578, 640), (1578, 785), (1520, 785)], Y + 0.1, 0.4, wood)
poly("jendela", [(1790, 625), (1845, 625), (1845, 700), (1790, 700)], Y + 0.1, 0.4, wood)
poly("daun_jendela", [(1800, 618), (1852, 624), (1880, 695), (1828, 700)], Y - 1.6, 0.4, wood)
for k in range(6):
    beam("tangga_%d" % k, (1462 - k * 7, 800 + k * 18), (1545 - k * 7, 800 + k * 18), 11, Y - 3 - k * 0.3)
beam("tangga_sisi_a", (1462, 795), (1420, 900), 12, Y - 3.6)
beam("tangga_sisi_b", (1548, 795), (1506, 900), 12, Y - 3.6)

Y = 52
poly("gubuk_dinding", [(165, 505), (325, 505), (325, 570), (165, 570)], Y, 3, wall)
poly("gubuk_gevel", [(165, 510), (222, 462), (290, 510)], Y - 0.1, 2, wall)
roof("gubuk_atap", [(222, 450), (300, 455), (345, 515), (260, 510)], Y - 2, Y + 1, 4, 6)
beam("gubuk_lis", (148, 514), (224, 452), 10, Y - 2)
beam("gubuk_lis_b", (224, 452), (266, 510), 10, Y - 2)
poly("gubuk_pintu", [(200, 525), (232, 525), (232, 570), (200, 570)], Y - 0.3, 0.3, wood)
poly("gubuk_tanah", [(110, 568), (380, 568), (420, 640), (80, 640)], Y + 0.3, 4, dirt, 0.5)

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
_a, _b = P(1654, 852, 3.0), q(1718, 1022, 10.0)
_m = Matrix.Translation(_b) @ Matrix.Scale(0.9 * 70 / 63, 4) @ Matrix.Translation(-_a)
_root.matrix_world = _m @ _root.matrix_world

def add_ao(name, distance, floor):
    nt = mats[name].node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    sock = b.inputs["Base Color"]
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = distance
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
for _name, _d, _f in (("kulit", 1.1, 0.5), ("batik", 1.0, 0.55), ("sarung", 1.0, 0.45), ("gabah", 0.8, 0.3),
                      ("gabah_tua", 0.8, 0.3), ("gabah_muda", 0.8, 0.35), ("jerami", 0.7, 0.3), ("daun_kering", 0.8, 0.4),
                      ("tali", 0.6, 0.35), ("kerbau", 1.4, 0.4)):
    add_ao(_name, _d, _f)

# ---------------------------------------------------------------- camera, sky, light
group("Kamera_Lampu")
cam = bpy.data.cameras.new("kamera_icon")
cam.sensor_width = 36
cam.lens = 36 * D / 25.59
cam.shift_x = 3.5 / 2559
cam.shift_y = -(1131.5 - HORIZON_PY) / 2559
cam.clip_end = 2000
cam.dof.use_dof = True
cam.dof.focus_distance = D - 1
cam.dof.aperture_fstop = 1.1
co = obj("kamera_icon", cam)
co.location, co.rotation_euler = (0, -D, HZ), (math.radians(90), 0, 0)
scene.camera = co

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
els[0].position, els[0].color = 0.0, (*lin((228, 240, 232)), 1)
els[1].position, els[1].color = 0.06, (*lin((160, 208, 244)), 1)
e = els.new(0.2)
e.color = (*lin((78, 150, 226)), 1)
nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
bg.inputs["Strength"].default_value = 0.55

glow = mat("silau", (255, 244, 214))
nt = glow.node_tree
out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
em, tr, mix = (nt.nodes.new(t) for t in ("ShaderNodeEmission", "ShaderNodeBsdfTransparent", "ShaderNodeMixShader"))
gt = nt.nodes.new("ShaderNodeTexCoord")
gr = nt.nodes.new("ShaderNodeTexGradient")
gr.gradient_type = "SPHERICAL"
pw = nt.nodes.new("ShaderNodeMath")
pw.operation = "POWER"
pw.inputs[1].default_value = 2.0
em.inputs["Color"].default_value = (*lin((255, 236, 188)), 1)
em.inputs["Strength"].default_value = 1.3
nt.links.new(gt.outputs["Object"], gr.inputs["Vector"])
nt.links.new(gr.outputs["Fac"], pw.inputs[0])
nt.links.new(pw.outputs[0], mix.inputs["Fac"])
nt.links.new(tr.outputs[0], mix.inputs[1])
nt.links.new(em.outputs[0], mix.inputs[2])
nt.links.new(mix.outputs[0], out.inputs["Surface"])
disc = mesh("silau_matahari", [(-1, 0, -1), (1, 0, -1), (1, 0, 1), (-1, 0, 1)], [(0, 1, 2, 3)], glow)
disc.location, disc.scale = q(40, 30, 90), (qs(1600, 90), 1, qs(1600, 90))
def haze(y, amount):
    m = mat("kabut_%d" % y, (255, 238, 204))
    nt = m.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    em, tr, mix = (nt.nodes.new(t) for t in ("ShaderNodeEmission", "ShaderNodeBsdfTransparent", "ShaderNodeMixShader"))
    em.inputs["Color"].default_value = (*lin((248, 232, 188)), 1)
    tc, sep, mr = (nt.nodes.new(t) for t in ("ShaderNodeTexCoord", "ShaderNodeSeparateXYZ", "ShaderNodeMapRange"))
    nt.links.new(tc.outputs["Object"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], mr.inputs["Value"])
    mr.inputs["From Min"].default_value, mr.inputs["From Max"].default_value = -4, 16
    mr.inputs["To Min"].default_value, mr.inputs["To Max"].default_value = amount, 0
    nt.links.new(mr.outputs["Result"], mix.inputs["Fac"])
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    o = mesh("silau_kabut_%d" % y, [(x, y, z) for x, z in ((-300, -60), (300, -60), (300, 18), (-300, 18))],
             [(0, 1, 2, 3)], m)
    o.visible_shadow = False
for y, a in ((34, 0.06), (58, 0.19), (105, 0.42)):
    haze(y, a)
for o in col.objects:
    if o.name.startswith("silau"):
        o.visible_shadow = o.visible_diffuse = o.visible_glossy = False

def sun(name, direction, energy, colour, angle=8):
    l = bpy.data.lights.new(name, "SUN")
    l.energy, l.color, l.angle = energy, colour, math.radians(angle)
    o = obj(name, l)
    o.rotation_euler = Vector(direction).to_track_quat("Z", "Y").to_euler()
sun("matahari", (-0.7, -0.5, 0.5), 2.7, (1.0, 0.8, 0.56), 12)
sun("isi", (0.5, -0.82, 0.2), 1.1, (0.86, 0.9, 1.0), 40)
sun("tepi", (-0.6, 0.55, 0.55), 6.5, (1.0, 0.72, 0.36), 4)
sun("tepi_kerbau", (-0.85, 0.45, 0.3), 7.0, (1.0, 0.66, 0.28), 3)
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
scene.view_settings.exposure = 0.32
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
    glow_ = np.clip(a[..., :3] - 0.66, 0, None) * np.array((1.0, 0.86, 0.6), np.float32)
    k = max(3, w // 60)
    for _ in range(3):
        for ax in (0, 1):
            pad = [(k + 1, k) if i == ax else (0, 0) for i in range(3)]
            c = np.cumsum(np.pad(glow_, pad, mode="edge"), axis=ax, dtype=np.float64)
            n = glow_.shape[ax]
            glow_ = ((np.take(c, range(2 * k + 1, 2 * k + 1 + n), ax) - np.take(c, range(n), ax)) / (2 * k + 1)).astype(np.float32)
    a[..., :3] = 1 - (1 - a[..., :3]) * (1 - np.clip(glow_ * 1.5, 0, 0.9))
    img.pixels.foreach_set(a.ravel())
    img.filepath_raw, img.file_format = path, "PNG"
    img.save()
bloom(scene.render.filepath)
side = os.environ.get("SIDE_VIEW")
if side:
    for o in scene.objects:
        if o.name.startswith("silau"):
            o.hide_render = True
    target, eye = Vector((4, 6, -5)), Vector((-38, -48, 10))
    co.location, co.rotation_euler = eye, (eye - target).to_track_quat("Z", "Y").to_euler()
    cam.lens, cam.shift_y, cam.dof.use_dof = 45, 0, False
    scene.render.filepath = side
    bpy.ops.render.render(write_still=True)
print("DONE", scene.render.engine, len(scene.objects))
