"""Contact shots of the lobby models with a 5.3-stud figure.

    blender --background assets/lobby/lobby.blend --python assets/lobby/render_preview.py [-- shot ...]
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ARGS = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
scene = bpy.context.scene
SRC = {o.name: o for o in scene.objects if o.type == "MESH"}
for o in SRC.values():
    for c in list(o.users_collection):
        c.objects.unlink(o)
STAGE = bpy.data.collections.new("stage")
scene.collection.children.link(STAGE)


def flat(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    b = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = 0.95
    return mat


EARTH, FIG, SKIN = flat("earth", (0.30, 0.19, 0.11)), flat("fig", (0.05, 0.15, 0.45)), flat("skin", (0.7, 0.4, 0.22))


def put(name, x=0.0, y=0.0, turn=0.0, z=0.0, s=1.0):
    for n in (name, name + "_daun"):
        if n in SRC:
            o = SRC[n].copy()
            STAGE.objects.link(o)
            o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Scale(s, 4)


def box(size, at, mat):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    o = bpy.context.object
    o.scale = size
    o.data.materials.append(mat)
    for c in list(o.users_collection):
        c.objects.unlink(o)
    STAGE.objects.link(o)


def man(x, y, z=0):
    box((2, 1, 4), (x, y, z + 2), FIG)
    box((1.2, 1.2, 1.2), (x, y, z + 4.7), SKIN)


# shot: things to place, camera, target, lens
SHOTS = {
    "lapak_1": (lambda: (put("warkop"), put("lapak_rumbia", 21, 1), man(0, -9), put("bangku_merah", 4, -7), put("bangku_biru", -4, -7.5)), (4, -38, 13), (10, 0, 5), 32),
    "lapak_2": (lambda: (put("lapak_terpal"), put("lapak_seng", 18, 1), put("lapak_kelapa", 36, 1), man(9, -8), put("panggangan", 6, -9)), (17, -42, 14), (18, 0, 5), 30),
    "meja": (lambda: (put("angkringan"), put("meja_panjang", 13, -2), put("bangku_merah", 11, -6), put("bangku_biru", 15, -6), man(6, -6), put("peti_duduk", 21, -4),
                      put("proyektor", 25, 0), put("batang_duduk", 13, -11), put("gasing", 4, -9), put("karung_lomba", 20, -10)), (10, -30, 13), (12, -3, 3), 32),
    "beringin": (lambda: (put("beringin_lobby"), put("dek_beringin"), man(0, -24), man(8, -14, 1.5), *(put("lampion", 15 * math.cos(a), 15 * math.sin(a), 0, 20 - (a % 1) * 3) for a in (3.6, 4.2, 4.8, 5.4, 6.0))), (18, -88, 26), (0, 0, 19), 34),
    "dek": (lambda: (put("beringin_lobby", 0, 0, 22), put("dek_beringin"), man(0, -22), man(9, -13, 1.5)), (12, -42, 12), (0, -4, 6), 30),
    "layar": (lambda: (put("layar_tancap"), *(put("bangku_tribun", x, -16 - 7 * r, 180, 1.2 * (2 - r)) for r in range(3) for x in (-12, 0, 12)), put("tikar_besar", 0, -40), man(16, -38)), (14, -74, 22), (0, -8, 11), 32),
    "kolam": (lambda: (put("dermaga"), put("dermaga", 12, 0), put("rakit", 4, -13), put("teratai", -6, -10), put("koi", 13, -8), man(2, 0, 1.8)), (6, -32, 16), (5, -4, 1), 32),
    "gapura": (lambda: (put("gapura_lobby"), put("pos_ojek", 30, 2), man(0, -4), man(24, -4)), (12, -58, 14), (13, 0, 7), 34),
    "main": (lambda: (put("panjat_pinang"), put("umbul", 15, 0, 0, 24), put("kabel_lampu", -15, 0, 0, 20), man(5, -4), put("tiang_bambu", 30, 0)), (0, -66, 16), (0, 0, 16), 34),
    "kerbau": (lambda: (put("kerbau", 0, 0, 40), put("kerbau_rebah", 11, 1, -60), put("palung", 5, 6), man(-6, 0), *(put("pagar_kerbau", -4 + 8 * i, 9) for i in range(3)),
                        put("api_unggun", 24, 0)), (4, -26, 11), (8, 0, 2.5), 32),
    "rame_1": (lambda: (put("gerobak_sate"), put("panggangan", 9.5, -3), put("tikar_makan", 0, -13), put("bangku_bambu", -10, -12, -90), man(3, 4), man(-8, -4), put("lampu_taman", 9, -13)), (10, -40, 17), (0, -4, 3.5), 34),
    "rame_2": (lambda: (put("meja_karambol"), man(7, -5), put("umbul_tinggi", -9, 3), put("ayunan", 24, 2), *(put("ayunan_papan", 24 + x, 2, 0, 10.6) for x in (-2.9, 2.9)), man(32, -4)), (13, -40, 15), (12, 0, 5), 32),
    "rame_3": (lambda: (put("panggung_musik"), man(0, -11), man(-2, 2, 1.8), put("umbul_tinggi", 14, -4)), (14, -38, 12), (0, 0, 6), 34),
}
for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        continue
scene.eevee.taa_render_samples = 24
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 82
scene.view_settings.view_transform = "Standard"
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.data.color, sun.data.angle = 3.2, (1, 0.9, 0.74), 0.05
sun.rotation_euler = (math.radians(48), 0, math.radians(-38))
scene.collection.objects.link(sun)
world = bpy.data.worlds.new("sky")
scene.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value, bg.inputs["Strength"].default_value = (0.62, 0.75, 0.95, 1), 0.75
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.clip_end = 2000
scene.collection.objects.link(cam)
scene.camera = cam
scene.render.resolution_x, scene.render.resolution_y = 1000, 560
os.makedirs(os.path.join(HERE, "preview"), exist_ok=True)
for name, (fill, pos, target, lens) in SHOTS.items():
    if ARGS and name not in ARGS:
        continue
    for o in list(STAGE.objects):
        bpy.data.objects.remove(o)
    box((600, 600, 0.1), (0, 0, -0.05), EARTH)
    fill()
    cam.data.lens = lens
    cam.location = pos
    cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(HERE, "preview", name + ".jpg")
    bpy.ops.render.render(write_still=True)
