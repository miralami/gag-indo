"""Review renders from player eye height, with a 5.3-stud figure.

    blender --background assets/village_set2/village_set2.blend --python assets/village_set2/render_preview.py [-- shot ...]

Does not save the .blend. Writes preview/*.jpg.
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.dirname(HERE)
OUT = os.path.join(HERE, "preview")
ARGS = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
os.makedirs(OUT, exist_ok=True)
scene = bpy.context.scene

SRC = {o.name: o for o in scene.objects if o.type == "MESH"}
for o in SRC.values():
    for c in list(o.users_collection):
        c.objects.unlink(o)


def lin(hexv):
    out = []
    for i in (0, 2, 4):
        c = int(hexv[i : i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


def flat(name, hexv):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    b = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = lin(hexv)
    b.inputs["Roughness"].default_value = 0.95
    return mat


GRASS, FIG, SKIN = flat("g", "7d9a48"), flat("f", "3f6fb0"), flat("s", "d9a57a")
STAGE = bpy.data.collections.new("stage")
scene.collection.children.link(STAGE)


def place(names, x=0.0, y=0.0, rz=0.0, z=0.0, s=1.0):
    m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Scale(s, 4)
    for name in names.split():
        for n, src in SRC.items():
            if n == name or n in (name + "_2", name + "_3"):
                o = src.copy()
                STAGE.objects.link(o)
                o.matrix_world = m @ Matrix.Translation(src.location)


def append(path, matrix):
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = list(src.objects)
    objs = [o for o in dst.objects if o and o.type == "MESH" and not o.name.startswith("_REF")]
    for o in objs:
        STAGE.objects.link(o)
    bpy.context.view_layer.update()
    for o in objs:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = matrix @ mw


def slab(x0, x1, y0, y1, z, mat):
    me = bpy.data.meshes.new("slab")
    me.from_pydata([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [], [[0, 1, 2, 3]])
    me.materials.append(mat)
    STAGE.objects.link(bpy.data.objects.new("slab", me))


def cube(x, y, z, sx, sy, sz, mat):
    v = [(x + i * sx / 2, y + j * sy / 2, z + k * sz / 2) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    me = bpy.data.meshes.new("c")
    me.from_pydata(v, [], f)
    me.materials.append(mat)
    STAGE.objects.link(bpy.data.objects.new("c", me))


def figure(x, y, z=0.0):
    for dx in (-0.5, 0.5):
        cube(x + dx, y, z + 1.0, 0.9, 0.9, 2.0, FIG)
    cube(x, y, z + 3.0, 2.0, 1.0, 2.0, FIG)
    for dx in (-1.45, 1.45):
        cube(x + dx, y, z + 3.0, 0.8, 0.8, 2.0, SKIN)
    cube(x, y, z + 4.65, 1.25, 1.25, 1.3, SKIN)


for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "CYCLES"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        continue
try:
    scene.eevee.taa_render_samples = 12
    scene.eevee.use_raytracing = False
except AttributeError:
    pass
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 86
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("sky")
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = lin("b4d2ee")
bg.inputs["Strength"].default_value = 0.95
scene.world = world
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy = 3.0
sun.data.color = (1.0, 0.94, 0.84)
sun.data.angle = 0.05
sun.rotation_euler = (math.radians(46), 0, math.radians(-28))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam

HOUSE = os.path.join(ASSETS, "rumah_desa", "rumah_desa.blend")


def house(x, y):
    append(HOUSE, Matrix.Translation((x, y, 0)) @ Matrix.Scale(1.1, 4))


def single(name, eye, target, fig, fov=50):
    def fn():
        place(name)
        figure(*fig)

    return (fn, eye, target, fov, 1100, 700)


def s_tiles():
    for i in range(4):
        for j in range(4):
            place("petak_liar" if j >= 2 else "petak", (i - 1.5) * 6.2, j * 6.2)
    place("patok", -9.3, 12.4)
    figure(-14.5, 4)
    for k in (-8, 0, 8):
        place("pagar_hidup", k, 25.5)
    place("pot_bunga", 16, 6)


def s_markas():
    place("markas_jago")
    figure(-3, -17)
    figure(6, -4.4, 0.45)


def s_markas_house():
    place("markas_jago")
    house(36, 2)
    place("pisang2", -23, -4)
    place("gerobak_bakso", -23, -16, 0.25)
    place("meja_warung", -10, -19)
    place("penunjuk penunjuk_papan", 19, -16)
    place("ayam_jago", 4, -18, -0.9)
    place("ayam_betina", 8, -19, 0.8)
    place("anak_ayam", 9.6, -20, 0.8)
    figure(14, -18)
    for i in range(30):
        place("rumput_a" if i % 2 else "rumput_b", -38 + i * 2.7, -23 - (i % 3) * 1.6, i)


def s_village():
    house(-22, 6)
    place("saung", 4, 0)
    place("pisang2", 14, 6)
    place("penunjuk penunjuk_papan", 17, -7)
    place("kandang", -3, -9, 0.3)
    place("ayam_jago", -7.5, -10, -0.7)
    place("ayam_betina", 1.5, -12, 0.6)
    place("anak_ayam", 3.0, -13, 0.6)
    place("pot_bunga", -16, -9.5)
    for i in range(3):
        place("pagar_hidup", -34 + i * 8, -12)
    place("meja_warung", 17, -1)
    place("gerobak_bakso", 27, -3, -0.35)
    place("gawang_bambu", 34, 22, -0.3)
    figure(10, -9)
    for i in range(40):
        place("rumput_a" if i % 2 else "rumput_b", -30 + (i * 37) % 62, -16 + (i * 13) % 9 - 4, i)


def s_market():
    append(os.path.join(ASSETS, "pasar_muka", "pasar_muka.blend"), Matrix.Identity(4))
    place("pasar_samping", 52.0, -1.0)
    place("pasar_samping", -52.0, -1.0, math.pi)
    figure(60, -44)
    figure(64, -8)
    place("gerobak_bakso", 66, -34, math.pi / 2)


def s_side():
    place("pasar_samping")
    figure(8, -14)
    figure(8, 8)


def s_ayam():
    place("ayam_jago", -1.8, 0, -0.75)
    place("ayam_betina", 0.9, 0, 0.8)
    place("anak_ayam", 2.2, -0.8, 0.5)
    figure(4.8, 1)


def s_pagar():
    place("pagar_hidup", -4)
    place("pagar_hidup", 4)
    place("rumput_a", -3, -2.6)
    place("rumput_b", 1, -2.8)
    figure(9.6, 0)


def s_rumput():
    place("rumput_a", -2.2)
    place("rumput_b", 2.0)
    figure(5.5, 1)


SHOTS = {
    "markas": (s_markas, (-8, -40, 8), (0, -2, 9), 50, 1300, 700),
    "markas_front": (s_markas, (1, -29, 7), (0, -4, 7.5), 55, 1300, 700),
    "markas_house": (s_markas_house, (-6, -68, 13), (7, -4, 8), 42, 1600, 700),
    "saung": single("saung", (-12, -20, 8), (0, 0, 4.6), (8.5, -4)),
    "penunjuk": single("penunjuk penunjuk_papan", (3, -24, 6.5), (2, 0, 5.2), (-4.5, -1)),
    "patok": single("patok petak_liar", (-4, -9, 5.5), (0.8, 0, 1.4), (4.6, 0.5), 40),
    "tiles": (s_tiles, (-6, -14, 10), (0, 10, 0), 55, 1300, 700),
    "pisang2": single("pisang2", (-6, -30, 8), (0, 0, 7), (6.5, -2)),
    "ayam": (s_ayam, (0.2, -8.5, 3.6), (0.8, 0, 1.6), 42, 1100, 650),
    "pot_bunga": single("pot_bunga", (-2, -10, 4.6), (0.8, 0, 2.0), (4.8, 0.6), 42),
    "pagar": (s_pagar, (-4, -13, 5.5), (1, 0, 1.6), 46, 1100, 600),
    "rumput": (s_rumput, (0, -9, 4), (0.8, 0, 1.5), 40, 1100, 600),
    "gawang": single("gawang_bambu", (-9, -20, 6), (0, 1, 3.6), (8.8, -2)),
    "samping": (s_side, (34, -30, 9), (0, -2, 9.5), 58, 1400, 700),
    "samping_front": (s_side, (26, -14, 6), (0, -15, 8), 62, 1300, 700),
    "market": (s_market, (108, -78, 12), (42, -12, 12), 50, 1600, 700),
    "meja": single("meja_warung", (-4, -11, 7.5), (0.3, 0, 2.6), (5.2, 0.5), 42),
    "kandang": single("kandang", (-7, -12, 6.5), (0.3, 0, 2.6), (5.2, -1), 44),
    "gerobak": single("gerobak_bakso", (-6, -14, 6.5), (0.3, 0, 3.6), (6, 0), 46),
    "village": (s_village, (-2, -46, 11), (2, 0, 6), 48, 1600, 700),
}

for name, (fn, eye, target, fov, w, h) in SHOTS.items():
    if ARGS and name not in ARGS:
        continue
    for o in list(STAGE.objects):
        bpy.data.objects.remove(o)
    fn()
    slab(-700, 700, -700, 700, -0.02, GRASS)
    cam.location = eye
    cam.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle_y = math.radians(fov)
    cam.data.clip_end = 3000
    scene.render.resolution_x, scene.render.resolution_y = w, h
    scene.render.filepath = os.path.join(OUT, name + ".jpg")
    bpy.ops.render.render(write_still=True)
    print("SHOT", name)
