"""Render usulan isi pasar dari tata_letak.json, memakai model yang sudah ada.

    blender --background assets/pasar_dalam/pasar_dalam.blend --python assets/pasar_dalam/denah/render_denah.py -- atas|luar|lorong|samping|belakang|malam|pasar_malam
"""
import json, math, os, sys
import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Matrix, Vector

H = os.path.dirname(os.path.abspath(__file__)); A = os.path.join(H, "..", "..")
L = json.load(open(os.path.join(H, "tata_letak.json"), encoding="utf8"))
MODES = sys.argv[sys.argv.index("--")+1:]; MALAM = MODES[0] in ("malam", "pasar_malam")
sc = bpy.context.scene; src = {o.name: o for o in sc.objects if o.type == "MESH"}

def muat(path, pick, m=None):
    with bpy.data.libraries.load(os.path.join(A, *path)) as (a, b): b.objects = [n for n in a.objects if pick(n)]
    out = [o for o in b.objects if o and o.type == "MESH"]
    for o in out: sc.collection.objects.link(o)
    bpy.context.view_layer.update()
    for o in out:
        w = o.matrix_world.copy(); o.parent = None; o.matrix_world = (m or Matrix()) @ w
    return out

butuh = {b[0] for b in L["barang"]}
for v in ("village_set", "village_set2", "village_set3"):
    for o in muat((v, v+".blend"), lambda n: n in butuh): src.setdefault(o.name, o)
RK = json.load(open(os.path.join(A, "ruko_samping", "boxes.json")))
for o in muat(("ruko_samping", "ruko_samping.blend"), lambda n: True): src.setdefault(o.name, o)
for o in src.values(): o.hide_render = True
muat(("pasar", "pasar_diorama.blend"), lambda n: n.startswith("Pendopo"), Matrix.Translation((0, -1.55, 0)))
muat(("pasar_muka", "pasar_muka.blend"), lambda n: n.startswith("pasar_"))

def mat(n, c, e=0):
    m = bpy.data.materials.new(n); m.use_nodes = True
    b = next(k for k in m.node_tree.nodes if k.type == "BSDF_PRINCIPLED"); c = (*[(k/255)**2.2 for k in c], 1)
    b.inputs["Base Color"].default_value = c; b.inputs["Roughness"].default_value = .9
    if e: b.inputs["Emission Color"].default_value = c; b.inputs["Emission Strength"].default_value = e
    return m
KAYU, PAPAN, PUTIH, KUNING = mat("k", (84,52,28)), mat("p", (28,66,48)), mat("w", (245,240,225), .5), mat("y", (255,208,70), .6)
TINTA = mat("t", (45,35,28)); RUMPUT = mat("r", (120,150,70)); BOHLAM = mat("b", (255,214,140), 6 if MALAM else 0)
ORANG = {"pemain": mat("o1", (60,110,190)), "npc": mat("o2", (190,70,50)), "gelap": mat("o3", (30,30,36))}; KULIT = mat("ku", (205,155,115)); CELANA = mat("ce", (62,52,46))

def put(n, x, y, yaw=0, z=0):
    o = src[n].copy(); sc.collection.objects.link(o); o.hide_render = False
    o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Z"); return o.matrix_world
def box(s, m4, loc, mt):
    v = [(x*s[0]/2, y*s[1]/2, z*s[2]/2) for x in (-1,1) for y in (-1,1) for z in (-1,1)]
    d = bpy.data.meshes.new("b"); d.from_pydata(v, [], [(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]); d.materials.append(mt)
    o = bpy.data.objects.new("b", d); sc.collection.objects.link(o); o.matrix_world = m4 @ Matrix.Translation(loc)
def tulis(s, m4, loc, tinggi, mt, lebar=None, rata="CENTER"):
    c = bpy.data.curves.new("t", "FONT"); c.body = s; c.size = tinggi; c.align_x = rata; c.align_y = "CENTER"; c.materials.append(mt)
    o = bpy.data.objects.new("t", c); o.visible_shadow = False; sc.collection.objects.link(o); bpy.context.view_layer.update()
    k = min(1, lebar/o.dimensions.x) if lebar and o.dimensions.x else 1
    o.matrix_world = m4 @ Matrix.Translation(loc) @ Matrix.Rotation(math.pi/2, 4, "X") @ Matrix.Scale(k, 4)
def orang(k, x, y):
    m = Matrix.Translation((x, y, .1))
    for dx in (-.45,.45): box((.8,.8,2), m, (dx,0,1), CELANA)
    box((2,1,2.1), m, (0,0,3.05), ORANG[k]); box((1.2,1.2,1.2), m, (0,0,4.7), KULIT if k != "gelap" else ORANG[k])
def cahaya(x, y, z, e, c=(1,.72,.38)):
    l = bpy.data.lights.new("l", "POINT"); l.energy = e; l.color = c; l.shadow_soft_size = .6
    o = bpy.data.objects.new("l", l); o.location = (x,y,z); sc.collection.objects.link(o)

I = Matrix()
box((900,900,.2), I, (0,0,-.4), RUMPUT)
for i in range(6):
    for j in range(5): put("lantai_semen", -40+16*i, -31.4+16*j)
for n, (x, y, yaw) in RK["places_blender_xy_yaw"].items():
    put("ruko_"+n, x, y, yaw); put("isi_"+n, x, y, yaw)
    if n in RK["closed"]: put(RK["closed"][n], x + (RK["faces"][n]+.05)*(1 if x < 0 else -1), y, yaw, .5)
for n, x, y, yaw, teks in L["barang"]:
    m = put(n, x, y, yaw)
    if n.startswith("lapak"): tulis(teks, m, (0,-5.52,8.95), .8, TINTA, 4.5)
    if n == "meja_timbang": tulis(teks, m, (0,.9,10.4), 1.1, TINTA, 8.4)
for x, y, naik in L["lampu"]:  # lampu lorong dinaikkan supaya papan harga tidak tertutup
    put("lampu_gantung", x, y, z=naik)
    for dx in (-7, 7): atas = 23.6 + (48.8-abs(x+dx))*.27; box((.06,.06,atas-12.4-naik), I, (x+dx, y, (atas+12.4+naik)/2), KAYU)
ATAP = []
for n in ("atap_los", "atap_terang"): put(n, *RK["roof_blender_xy"]); ATAP.append(sc.objects[-1])
bening = mat("bening", (235,232,205)); b = next(k for k in bening.node_tree.nodes if k.type == "BSDF_PRINCIPLED"); b.inputs["Alpha"].default_value = .35
bening.surface_render_method = "BLENDED"; ATAP[1].data = ATAP[1].data.copy(); ATAP[1].data.materials.clear(); ATAP[1].data.materials.append(bening); ATAP[1].visible_shadow = False
for x, y, z in RK["lamps_blender_xyz"]:
    box((.9,.9,.8), I, (x, y, z-.2), BOHLAM)
    if MALAM: cahaya(x, y, z-1.2, 2600)
x, y, w, h = L["papan_harga"]; m = Matrix.Translation((x, y, 0))
for dx in (-w/2, w/2): box((.5,.5,17), m, (dx,0,8.5), KAYU)
box((w+.8,.3,h+.8), m, (0,.05,14.4), KAYU); box((w,.4,h), m, (0,0,14.4), PAPAN)
tulis("HARGA HARI INI", m, (0,-.25,16.1), 1.15, KUNING)
for i, (a, b) in enumerate((("Padi","naik"),("Cabai","turun"),("Jagung","tetap"))):
    tulis(a, m, (-5.3,-.25,14.8-i*1.05), .95, PUTIH, rata="LEFT"); tulis(b, m, (5.3,-.25,14.8-i*1.05), .95, KUNING if b=="naik" else PUTIH, rata="RIGHT")
for x, y in L["pesanan"]:  # tanda pesanan di atas lapak yang sedang butuh barang
    m = Matrix.Translation((x, y, 14.2)) @ Matrix.Rotation(math.radians(20), 4, "Z"); box((2.6,.3,2.6), m, (0,0,0), KUNING); tulis("!", m, (0,-.2,0), 2.6, TINTA)
for k, x, y in L["orang"]: orang(k, x, y)

w = bpy.data.worlds.new("w"); w.use_nodes = True; sc.world = w
g = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
g.inputs[0].default_value = (.03,.05,.13,1) if MALAM else (.45,.62,.85,1); g.inputs[1].default_value = .9
s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); s.data.energy = .35 if MALAM else 3; s.data.color = (.6,.7,1) if MALAM else (1,.94,.84)
s.rotation_euler = (math.radians(42),0,math.radians(-30)); sc.collection.objects.link(s)
if MALAM:
    for x, y, z, e in ((2,19,10,2000),(-30,21,8,500)): cahaya(x,y,z,e)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
try: sc.render.engine = "BLENDER_EEVEE"
except TypeError: sc.render.engine = "BLENDER_EEVEE_NEXT"
sc.eevee.taa_render_samples = 16; sc.render.image_settings.file_format = "JPEG"; sc.render.image_settings.quality = 88; sc.view_settings.view_transform = "Standard"
SUDUT = {"atas": ((0,-52,140),(0,-4,0),44,1500,1250), "lorong": ((1,-44,8),(1,2,7.5),58,1500,750), "atap": ((-6,-20,6.5),(3,12,12),70,1500,750), "samping": ((42,-26,7),(-10,2,10),66,1500,750), "luar": ((-85,95,75),(0,0,8),42,1500,900), "depan": ((-70,-120,48),(0,-10,10),42,1500,900), "tepi": ((-88,-6,38),(-40,0,18),50,1500,900), "belakang": ((-40,30,8),(20,-10,10),68,1500,750), "malam": ((1,-44,8),(1,2,7.5),58,1500,750), "pasar_malam": ((21,6,10),(38,-24,3.5),62,1500,750)}
for n in MODES:
    for o in ATAP: o.hide_render = n == "atas"  # dari atas atapnya dibuka supaya isinya terlihat
    e, t, f, W, Hh = SUDUT[n]; cam.location = e; cam.rotation_euler = (Vector(t)-Vector(e)).to_track_quat("-Z","Y").to_euler()
    cam.data.sensor_fit = "VERTICAL"; cam.data.angle = math.radians(f); cam.data.clip_end = 2000
    sc.render.resolution_x, sc.render.resolution_y = W, Hh; sc.render.filepath = os.path.join(H, f"3d_{n}.jpg"); bpy.ops.render.render(write_still=True)
    if n == "atas":
        bpy.context.view_layer.update(); tt = {}
        for no, _, _, (a,b,c,d), _ in L["zona"]:
            q = world_to_camera_view(sc, cam, Vector(((a+c)/2,(b+d)/2,{2:16,1:9}.get(no, 11 if no in (3,4,5,7) else 5)))); tt[no] = (q.x*W, (1-q.y)*Hh)
        for hf, sisi, y0, pj, *_ in L["ruko"]:
            q = world_to_camera_view(sc, cam, Vector((-54 if sisi == "kiri" else 54, y0+pj/2, 23))); tt[hf] = (q.x*W, (1-q.y)*Hh)
        json.dump(tt, open(os.path.join(H, "titik.json"), "w"))
