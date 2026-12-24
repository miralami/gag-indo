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
    a = np.zeros((n, n, 3), np.float32) + (150, 48, 24)
    swirl = np.sin(xx / 17 + 3 * np.sin(yy / 41)) * np.sin(yy / 19 + 3 * np.sin(xx / 37))
    a[swirl > 0.45] = (214, 112, 30)
    a[np.abs(swirl) < 0.03] = (232, 172, 62)
    def stamp(cx, cy, r, petals, colour, rot=0.0):
        dx = (xx - cx + n / 2) % n - n / 2
        dy = (yy - cy + n / 2) % n - n / 2
        d = np.hypot(dx, dy)
        edge = r * (0.55 + 0.45 * np.abs(np.cos(petals / 2 * (np.arctan2(dy, dx) + rot))))
        a[d < edge + 7] = (238, 182, 70)
        a[d < edge] = colour
    for i in range(4):
        for j in range(4):
            cx, cy = i * 256 + (j % 2) * 128, j * 256
            for k in range(3):
                ang = k * 2.1 + i + j
                stamp(cx + 105 * math.cos(ang), cy + 105 * math.sin(ang), 42, 2, (46, 104, 70), -ang)
            stamp(cx, cy, 82, 7, (196, 46, 32), i)
            stamp(cx, cy, 44, 7, (232, 108, 52), i + 0.45)
            stamp(cx, cy, 17, 12, (60, 90, 66))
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
    return tube(name, [P(px, py, y) for px, py in pix], S(width, y) / 2, material, radii)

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
skin = mat("kulit", (232, 172, 128), 0.45)
skin_dark = mat("kulit_bayang", (196, 128, 90), 0.5)
hair = mat("rambut", (34, 26, 24), 0.5)
felt = mat("peci", (30, 27, 26), 0.95)
ink = mat("tinta", (24, 17, 15), 0.4)
shirt = mat("batik", image=batik(), scale=0.115, rough=0.7)
sarung = mat("sarung", image=plaid(), scale=0.33, rough=0.85)
gold = mat("emas", (250, 190, 60), 0.25, 1.0)
gem = mat("permata", (235, 245, 255), 0.05, 0.7, emit=0.25)
grain = mat("gabah", (222, 172, 70), 0.45)
straw = mat("jerami", (206, 166, 66), 0.55)
leafy = mat("daun_kering", (196, 156, 48), 0.55)

# ---------------------------------------------------------------- character
group("Karakter")
slab("torso", [(760, 1150), (1330, 1100), (1560, 1200), (1650, 1500), (1660, 2150), (420, 2150),
               (440, 1500), (640, 1170)], 0.0, 3.0, shirt, 0.9)
slab("leher", [(830, 1080), (1150, 1080), (1150, 1220), (962, 1335), (830, 1200)], -0.12, 1.5, skin, 0.15)
for sx, pts in (("L", [(700, 1150), (850, 1125), (970, 1330), (850, 1345), (740, 1250)]),
                ("R", [(970, 1330), (1130, 1115), (1270, 1150), (1180, 1270), (1050, 1360)])):
    slab("kerah_" + sx, pts, -0.45, 0.4, shirt, 0.08)
ball("kancing", P(982, 1395, -0.3), (0.22, 0.12, 0.22), mat("kancing", (110, 48, 30), 0.3))
slab("sarung", [(1250, 1070), (1330, 1050), (1500, 1130), (1515, 1190), (1420, 1430), (1150, 1900),
                (900, 2150), (620, 2150), (900, 1760), (1100, 1440), (1210, 1190)], -0.9, 0.9, sarung, 0.35)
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
    ball("bahu_" + side, sh, (1.7, 1.6, 1.7), shirt)
    limb("lengan_atas_" + side, sh, el, 2.9, shirt)
    limb("lengan_bawah_" + side, el, wr, 2.6, shirt)
    cuff = wr.lerp(el, 0.2)
    limb("manset_" + side, cuff.lerp(wr, 0.5), cuff, 2.7, brocade)
    for k, t in enumerate((0.13, 0.27)):
        limb("lis_%s_%d" % (side, k), wr.lerp(el, t), wr.lerp(el, t + 0.004), 2.76, gold, round_=0.34)

trousers = mat("celana", (52, 40, 36), 0.85)
sandal = mat("sandal", (110, 70, 38), 0.6)
box("pinggul_sarung", Vector((0.0, 1.5, -12.6)), (10.6, 3.3, 3.2), sarung, 0.8)
for side, x in (("kiri", -2.3), ("kanan", 2.3)):
    limb("paha_" + side, Vector((x, 1.5, -13.6)), Vector((x, 1.5, -17.2)), 3.2, trousers, 2.9, 0.25)
    box("kaki_sandal_" + side, Vector((x, 0.9, -17.6)), (3.4, 4.4, 0.8), sandal, 0.3)
slab("rambut_belakang", [(612, 480), (1322, 480), (1328, 780), (1260, 900), (700, 900), (614, 780)], 2.6, 0.9, hair, 0.4)

head = [(668, 470), (1262, 470), (1308, 620), (1312, 940), (1285, 1040), (1210, 1105), (1080, 1140),
        (850, 1142), (720, 1110), (645, 1040), (618, 940), (622, 620)]
slab("kepala", head, -1.0, 4.2, skin, 1.15)
for side, pts in (("kiri", [(592, 540), (690, 500), (672, 640), (632, 702), (630, 802), (608, 798), (590, 650)]),
                  ("kanan", [(1240, 500), (1340, 545), (1338, 680), (1322, 802), (1300, 800), (1296, 690), (1256, 610)])):
    slab("rambut_" + side, pts, -1.12, 3.6, hair, 0.22)

# peci: six-sided, with the front crease of the reference
def peci():
    ring = lambda py, hw, yf, cx: [P(cx - hw, py + 8, -0.7), P(cx - hw * 0.55, py, yf), P(cx, py - 6, yf - 0.55),
                                   P(cx + hw * 0.55, py, yf), P(cx + hw, py + 8, -0.7),
                                   P(cx + hw * 0.6, py - 10, 3.0), P(cx - hw * 0.6, py - 10, 3.0)]
    lo, hi = ring(545, 380, -1.45, 966), ring(135, 335, -1.3, 964)
    lo[0], lo[4] = P(588, 578, -0.7), P(1346, 578, -0.7)
    lo[1], lo[3] = P(690, 520, -1.45), P(1245, 524, -1.45)
    lo[2] = P(966, 488, -2.0)
    hi[2] = P(968, 98, -1.85)
    n = 7
    faces = [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    faces += [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    o = bevel(mesh("peci", lo + hi, faces, felt), 0.3)
    o.modifiers["Bevel"].angle_limit = math.radians(20)
peci()

F = -1.06
stroke("alis_kiri", [(748, 582), (815, 540), (875, 552), (920, 582)], F, 40, hair, [0.45, 1.1, 1, 0.5])
stroke("alis_kanan", [(1008, 628), (1080, 612), (1140, 598), (1188, 618)], F, 40, hair, [0.55, 1, 1.1, 0.4])
for n, cx in (("kiri", 862), ("kanan", 1074)):
    ball("mata_" + n, P(cx, 706, -0.99), (0.34, 0.14, 0.4), ink)
    ball("kilau_" + n, P(cx - 9, 694, -1.16), (0.07, 0.04, 0.07), mat("putih", (255, 255, 255), 0.2, emit=0.6))
    stroke("kelopak_" + n, [(cx - 56, 683), (cx, 676), (cx + 54, 680)], -1.12, 17, ink, [0.3, 1, 0.8])
    stroke("kantung_" + n, [(cx - 34, 758), (cx, 766), (cx + 34, 757)], -1.0, 6, skin_dark, [0.2, 1, 0.2])
stroke("mulut", [(835, 920), (900, 940), (1000, 938), (1075, 906), (1128, 852)], F, 17, ink, [0.3, 1, 1, 0.9, 0.7])
stroke("sudut_mulut", [(1106, 838), (1136, 856), (1146, 884)], F, 13, ink, [0.5, 1, 0.3])
stroke("dagu", [(925, 985), (975, 975), (1030, 968)], -1.0, 10, skin_dark, [0.2, 1, 0.2])
stroke("pipi", [(655, 930), (672, 985), (715, 1025)], -0.96, 8, skin_dark, [0.2, 1, 0.2])
stroke("kerut", [(975, 590), (985, 625), (1002, 642)], -1.0, 9, skin_dark, [0.3, 1, 0.4])
for side, x0, y0, sgn in (("kiri", 945, 862, -1), ("kanan", 982, 858, 1)):
    for i in range(34):
        t = i / 33
        x = x0 + sgn * t * 105 + random.uniform(-4, 4)
        y = y0 + (30 * t if sgn < 0 else -4 * t) + random.uniform(-4, 4)
        stroke("kumis_%s_%d" % (side, i), [(x, y), (x + sgn * 14, y + 20)], -1.04, 7, hair, [1, 0.3])

group("Tangan")
def finger(name, a, b, y, w, depth=1.3):
    a3, b3 = P(*a, y), P(*b, y)
    d = b3 - a3
    box(name, (a3 + b3) / 2, (d.length + S(w) * 0.5, depth, S(w)), skin, S(w) * 0.36,
        (0, -math.atan2(d.z, d.x), 0))
slab("telapak_kiri", [(520, 1500), (640, 1455), (780, 1760), (640, 1865), (500, 1690)], -2.3, 1.3, skin, 0.45)
finger("jari_1", (600, 1500), (870, 1430), -2.7, 122)
finger("jari_2", (660, 1630), (940, 1545), -2.8, 128)
finger("jari_3", (700, 1760), (975, 1670), -2.7, 122)
slab("telapak_kanan", [(1230, 1730), (1360, 1690), (1480, 1960), (1300, 2060), (1180, 1900)], -2.1, 1.4, skin, 0.45)
finger("jari_4", (1050, 1825), (1300, 1760), -2.6, 135)
finger("jari_5", (1010, 1975), (1290, 1885), -2.7, 140)
finger("jempol_kanan", (1020, 2090), (1250, 2010), -2.5, 130)

ring_c = P(825, 1590, -3.55)
tube("cincin", [P(778, 1548, -3.5), ring_c, P(868, 1668, -3.5)], S(30, -3.5), gold)
ball("dudukan", P(832, 1615, -3.75), (S(62), 0.22, S(68)), gold)
def diamond():
    n, c = 12, P(834, 1614, -4.0)
    def circ(r, dy, off=0.0):
        return [c + Vector((r * math.cos(2 * math.pi * (i + off) / n), dy, r * math.sin(2 * math.pi * (i + off) / n)))
                for i in range(n)]
    v = circ(S(50), 0.05) + circ(S(28), -0.2, 0.5) + [c + Vector((0, 0.3, 0))]
    f = [tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        f += [(i, j, n + i), (j, n + j, n + i), (j, i, 2 * n)]
    mesh("berlian", v, f, gem, smooth=False)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        ball("cakar_%d" % k, c + Vector((0.5 * math.cos(a), -0.05, 0.5 * math.sin(a))), (0.11, 0.11, 0.11), gold)
diamond()

# ---------------------------------------------------------------- rice bundle
group("Padi")
grain_me = ball_mesh("butir", grain, 10, 8)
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
        o = obj("butir_%d_%d" % (i, k), grain_me)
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
for i in range(34):
    dx, dz = random.uniform(-0.45, 0.45), random.uniform(-0.3, 0.3)
    tube("batang_%d" % i, [P(730 + dx * 130, 1430 + dz * 90, -1.9), tie + Vector((dx, dz, 0)),
                           P(1190 + dx * 150, 2010 + dz * 70, -1.9)], 0.075, straw)
for i, z in enumerate((-22, 0, 22)):
    stroke("ikat_%d" % i, [(985, 1800 + z), (1070, 1750 + z), (1130, 1715 + z)], -2.75, 22, straw)
for i, (b, m, t, w, y) in enumerate([
        ((720, 1360), (460, 1010), (228, 705), 0.55, -1.5), ((640, 1300), (520, 1000), (472, 770), 0.42, -1.8),
        ((790, 1450), (715, 1200), (712, 995), 0.4, -3.2), ((800, 1500), (460, 1230), (20, 1640), 0.55, -3.0),
        ((620, 1350), (260, 1050), (0, 965), 0.6, -1.4), ((700, 1420), (500, 1350), (210, 1620), 0.4, -3.3)]):
    blade("daun_padi_%d" % i, P(*b, y), P(*m, y), P(*t, y), w, leafy)

grass_m = mat("tanah", image=noise_tex("rumput", (150, 172, 52), (104, 142, 38)), scale=0.08, rough=0.9)
paddy = mat("padi_hijau", image=noise_tex("padi", (178, 190, 56), (112, 150, 38)), scale=0.12, rough=0.9)
dirt = mat("pematang", image=noise_tex("tanah_t", (142, 104, 62), (104, 74, 44)), scale=0.15, rough=0.95)
# ---------------------------------------------------------------- buffalo
group("Kerbau")
hide = mat("kerbau", (104, 92, 88), 0.75)
hide_l = mat("kerbau_moncong", (140, 118, 112), 0.6)
horn = mat("tanduk", (112, 100, 88), 0.5)
inner = mat("kuping_dalam", (132, 98, 96), 0.7)
white = mat("sklera", (244, 242, 236), 0.3)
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
    stroke("alis_kerbau_" + n, [(cx - 52, 794 - tilt * 8), (cx, 798), (cx + 52, 794 + tilt * 12)], Y - 0.4, 22, ink)
slab("kuping_kiri", [(1365, 862), (1430, 815), (1515, 810), (1520, 880), (1470, 915), (1400, 900)], Y + 0.3, 0.4, hide, 0.18)
slab("kuping_kiri_dalam", [(1395, 862), (1440, 835), (1505, 830), (1498, 872), (1440, 885)], Y + 0.22, 0.2, inner, 0.06)
slab("kuping_kanan", [(1815, 815), (1900, 820), (1990, 880), (1930, 925), (1850, 900)], Y + 0.3, 0.4, hide, 0.18)
slab("kuping_kanan_dalam", [(1840, 838), (1895, 842), (1960, 882), (1910, 898), (1855, 878)], Y + 0.22, 0.2, inner, 0.06)
stroke("tanduk_kiri", [(1535, 775), (1420, 745), (1378, 675), (1430, 592)], Y + 0.6, 88, horn, [1, 0.85, 0.55, 0.06])
stroke("tanduk_kanan", [(1795, 775), (1920, 780), (2030, 715), (2040, 610)], Y + 0.6, 92, horn, [1, 0.85, 0.55, 0.06])
BANK = -8.5
ball("kerbau_badan", Vector((11.6, 9.6, -1.4)), (3.6, 5.2, 3.3), hide)
ball("kerbau_pundak", Vector((10.6, 6.6, -0.6)), (3.0, 2.6, 3.0), hide)
limb("kerbau_leher", Vector((9.2, 4.4, 0.2)), Vector((10.6, 7.0, -0.8)), 3.6, hide)
for n, x, y in (("dkn", 9.2, 6.4), ("dkr", 12.8, 6.8), ("bkn", 9.6, 12.6), ("bkr", 13.4, 12.8)):
    tube("kaki_" + n, [Vector((x, y, -2.0)), Vector((x, y - 0.2, -5.2)), Vector((x, y, BANK + 0.6))], 0.95, hide, [1.25, 0.8, 0.72])
    box("kuku_" + n, Vector((x, y - 0.15, BANK + 0.4)), (1.7, 1.9, 0.9), horn, 0.3)
tube("ekor", [Vector((12.0, 14.4, 0.2)), Vector((12.6, 15.4, -2.4)), Vector((12.4, 15.2, -5.0))], 0.22, hide)
ball("ekor_ujung", Vector((12.4, 15.2, -5.5)), (0.4, 0.4, 0.8), hair)
box("pematang_kerbau", Vector((12.0, 10.0, (BANK + ZG) / 2)), (10.0, 13.0, BANK - ZG), dirt, 1.0)
box("pematang_rumput", Vector((12.0, 10.0, BANK - 0.15)), (10.2, 13.2, 0.3), paddy, 0.12)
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

# terraces rising on the left, each a curved bank with a green top
for i, (py_top, right, y) in enumerate([(830, 700, 24), (770, 670, 30), (705, 640, 36), (645, 590, 42),
                                        (590, 500, 48), (545, 390, 54)]):
    for part, a, b, m, dy in (("atas", py_top - 8, py_top + 34, paddy, 0.0), ("tebing", py_top + 30, py_top + 62, dirt, 0.3)):
        slab("teras_%s_%d" % (part, i), [(-250, a), (right * 0.5, a + 6), (right, a + 34), (right - 30, b + 34),
                                         (right * 0.5, b + 8), (-250, b)], y + dy, 5.0, m, 0.4)
    bottom = 560 + (HZ - H(y) + 1) * 100 * D / (D + y)
    slab("teras_dasar_%d" % i, [(-250, py_top + 45), (right - 40, py_top + 75), (right - 40, bottom), (-250, bottom)],
         y + 0.8, 3.5, paddy, 0.8)

leaf = mat("daun", (66, 134, 36), 0.6)
leaf2 = mat("daun_muda", (108, 164, 42), 0.6)
bark = mat("batang_kelapa", (146, 116, 78), 0.9)
nut = mat("kelapa", (122, 120, 40), 0.6)
def palm(i, base, mid, top, y, size):
    b, m, t = P(*base, y), P(*mid, y), P(*top, y)
    tube("kelapa_akar_%d" % i, [Vector((b.x, b.y, H(y) - 0.5)), b], S(size * 0.11, y), bark, smooth=False)
    tube("kelapa_batang_%d" % i, [b, m, t], S(size * 0.075, y), bark, [1.5, 1, 0.75])
    R = S(size, y)
    for k in range(11):
        a = math.radians(-35 + k * 250 / 10 + random.uniform(-9, 9))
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
                end = d[s] + side * sgn * R * 0.2 * math.sin(math.pi * s / 14) + along * R * 0.13 + Vector((0, 0, -R * 0.05))
                blade("anak_%d_%d_%d_%d" % (i, k, s, sgn), d[s], (d[s] + end) / 2 + Vector((0, 0, R * 0.02)), end,
                      R * 0.055, leaf if k % 2 else leaf2)
    for k in range(4):
        ball("buah_%d_%d" % (i, k), t + Vector((random.uniform(-.1, .1) * R, -0.08 * R, -random.uniform(.05, .14) * R)),
             (R * 0.075,) * 3, nut)

for i, args in enumerate([
        ((135, 700), (100, 470), (135, 300), 56, 175), ((372, 700), (395, 520), (388, 395), 60, 120),
        ((28, 660), (20, 560), (42, 455), 62, 80), ((420, 700), (415, 610), (418, 538), 70, 62),
        ((522, 700), (515, 580), (540, 500), 66, 92), ((1605, 760), (1560, 590), (1500, 432), 42, 150),
        ((1900, 720), (1880, 430), (1815, 255), 40, 185), ((1350, 700), (1365, 620), (1382, 545), 80, 70)]):
    palm(i, *args)

def banana(i, px, py, y, size):
    base = P(px, py, y)
    R = S(size, y)
    tube("pisang_batang_%d" % i, [Vector((base.x, base.y, H(y) - 0.5)), base], R * 0.09, leaf2)
    for k in range(7):
        a = math.radians(10 + k * 27 + random.uniform(-8, 8))
        tip = base + Vector((math.cos(a) * R, random.uniform(-.3, .3) * R, math.sin(a) * R))
        blade("pisang_%d_%d" % (i, k), base, base + (tip - base) * 0.55 + Vector((0, 0, R * 0.35)), tip, R * 0.34,
              leaf2 if k % 2 else leaf)
for i, a in enumerate([(1720, 640, 34, 130), (1830, 620, 38, 110), (1540, 700, 50, 75), (40, 540, 52, 70), (300, 560, 72, 55)]):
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
    px = random.uniform(-200, 2150)
    y = random.uniform(62, 100)
    high = max(0, 1 - px / 420) * 150 + max(0, (px - 1450) / 400) * 90
    py = random.uniform(575 - high, 665)
    o = obj("semak_%d" % i, bush)
    r = S(random.uniform(22, 48), y)
    o.location = P(px, py, y)
    o.location.z = H(y) + r * 0.6 + S(high * random.uniform(0, 0.5), y)
    o.scale = (r, r, r * random.uniform(0.8, 1.25))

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
green = mat("rumpun", (116, 160, 34), 0.75)
green2 = mat("rumpun_kuning", (168, 178, 46), 0.75)
clumps = [clump("rumpun_%d" % i, green if i % 2 else green2, i < 3) for i in range(6)]
def plant(px, y, h, tag):
    me, ears = random.choice(clumps)
    pos = Vector(((px - 966) / 100 * (D + y) / D, y, H(y)))
    rot = random.uniform(0, 6.28)
    o = obj("tanaman_" + tag, me)
    o.location, o.scale, o.rotation_euler = pos, (h, h, h), (0, 0, rot)
    return pos, ears, rot, h
for i in range(3600):
    y = random.uniform(-4, 18) if i < 1500 else random.uniform(18, 110)
    plant(random.uniform(-150, 2100), y, random.uniform(1.6, 2.6), str(i))
# tall foreground clumps framing the bottom corners, with grain
for i in range(46):
    left = i < 23
    px = random.uniform(-80, 330) if left else random.uniform(1620, 2020)
    y = random.uniform(-2.5, 3)
    top_py = random.uniform(1650, 1900) if left else random.uniform(1420, 1850)
    h = max(1.5, (P(px, top_py, y).z - H(y)) / 0.75)
    pos, ears, rot, hh = plant(px, y, h, "depan_%d" % i)
    for p, j in ears:
        o = obj("butir_depan", grain_me)
        o.location = pos + Matrix.Rotation(rot, 3, "Z") @ (p * hh)
        o.scale = (0.09, 0.09, 0.19)

# village house, just outside the icon frame
group("Rumah")
wall = mat("anyaman", image=noise_tex("bambu", (204, 170, 116), (160, 124, 78), 64), scale=0.3, rough=0.9)
wood = mat("kayu", (112, 76, 46), 0.8)
tile = mat("genteng", (168, 82, 52), 0.7)
hx, hy = 27.0, 24.0
base = H(hy)
for sx in (-1, 1):
    for sy in (-1, 1):
        box("tiang_%d%d" % (sx, sy), Vector((hx + sx * 4.2, hy + sy * 3.2, base + 1.5)), (0.7, 0.7, 6.0), wood, 0.1)
box("lantai", Vector((hx, hy, base + 4.4)), (10.0, 8.0, 0.6), wood, 0.15)
box("dinding", Vector((hx, hy + 0.8, base + 8.0)), (9.0, 6.0, 6.6), wall, 0.15)
box("pintu", Vector((hx - 1.5, hy - 2.25, base + 7.2)), (2.2, 0.3, 4.8), wood, 0.08)
box("jendela", Vector((hx + 2.2, hy - 2.25, base + 8.4)), (2.4, 0.3, 2.0), wood, 0.08)
for sgn in (-1, 1):
    box("atap_%d" % sgn, Vector((hx, hy + sgn * 2.4, base + 12.9)), (11.4, 6.2, 0.5), tile, 0.15, (-sgn * math.radians(34), 0, 0))
for i in range(4):
    box("tangga_%d" % i, Vector((hx - 1.5, hy - 4.6 - i * 0.8, base + 3.6 - i)), (2.6, 0.9, 0.4), wood, 0.08)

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
    if n.startswith(("lengan_atas", "lengan_bawah")):
        return n.split(".")[0]
    if n.startswith(("manset", "lis_")):
        return "lengan_bawah_" + side
    if n.startswith(("paha", "kaki_sandal")):
        return "kaki_" + side
    if n.startswith(HEAD):
        return "kepala"
    return "badan"
for o in list(bpy.data.collections["Karakter"].objects):
    follow(o, bone_for(o))
for o in list(bpy.data.collections["Tangan"].objects):
    right = o.name.startswith(("telapak_kanan", "jari_4", "jari_5", "jempol"))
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

# ---------------------------------------------------------------- camera, sky, light
group("Kamera_Lampu")
cam = bpy.data.cameras.new("kamera_icon")
cam.sensor_width = 36
cam.lens = 36 * D / 19.32
cam.shift_y = -(966 - HORIZON_PY) / 1932
cam.clip_end = 2000
cam.dof.use_dof = True
cam.dof.focus_distance = D - 1
cam.dof.aperture_fstop = 0.35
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
els[1].position, els[1].color = 0.06, (*lin((180, 220, 244)), 1)
e = els.new(0.2)
e.color = (*lin((112, 178, 232)), 1)
nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
bg.inputs["Strength"].default_value = 0.55

def sun(name, direction, energy, colour, angle=8):
    l = bpy.data.lights.new(name, "SUN")
    l.energy, l.color, l.angle = energy, colour, math.radians(angle)
    o = obj(name, l)
    o.rotation_euler = Vector(direction).to_track_quat("Z", "Y").to_euler()
sun("matahari", (-0.65, -0.5, 0.55), 3.4, (1.0, 0.86, 0.66))
sun("isi", (0.7, -0.7, 0.15), 0.55, (0.86, 0.9, 1.0), 40)
sun("tepi", (-0.55, 0.6, 0.6), 3.2, (1.0, 0.82, 0.55))

engines = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "CYCLES"):
    try:
        scene.render.engine = eng
        break
    except TypeError:
        pass
if scene.render.engine == "CYCLES":
    scene.cycles.samples = 64
else:
    scene.eevee.taa_render_samples = 64
scene.view_settings.view_transform = "Standard"
try:
    scene.view_settings.look = "Medium High Contrast"
except TypeError:
    pass
size = int(os.environ.get("ICON_SIZE", "1024"))
scene.render.resolution_x = scene.render.resolution_y = size
scene.render.filepath = os.path.join(HERE, "icon_juragan_render.png")
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "icon_juragan.blend"), compress=True)
bpy.ops.render.render(write_still=True)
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
