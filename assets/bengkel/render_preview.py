"""Contact shots of UBENGKEL and what a vehicle carries, with a 5.3-stud figure.

    blender --background assets/bengkel/bengkel.blend --python assets/bengkel/render_preview.py [-- shot ...]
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


MOTOR = os.path.join(HERE, "..", "kendaraan", "motor.glb")
bpy.ops.import_scene.gltf(filepath=MOTOR)
WHEEL = {"motor_badan": (0, 0, 0), "motor_roda_depan": (0, -2.69, 1.09), "motor_roda_belakang": (0, 2.33, 1.14)}
for o in list(bpy.context.selected_objects):
    if o.type == "MESH":
        SRC[o.name] = o
        for c in list(o.users_collection):
            c.objects.unlink(o)


def bike(x, y, z=0.0, turn=0.0):
    base = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
    for n in WHEEL:
        o = SRC[n].copy()
        STAGE.objects.link(o)
        at = WHEEL[n] if SRC[n].matrix_world.translation.length < 0.01 and n != "motor_badan" else (0, 0, 0)
        o.matrix_world = base @ Matrix.Translation(at) @ SRC[n].matrix_world


SHOTS = {
    "depan": (lambda: (put("ubengkel"), man(-2, -14), bike(-7.6, 2.4, 1.62)), (-24, -44, 17), (0, -2, 7), 34),
    "kanan": (lambda: (put("ubengkel"), man(3, -14), bike(-7.6, 2.4, 1.62)), (30, -36, 14), (0, -2, 7), 34),
    "bak": (lambda: (put("ubengkel"), man(-3, 1, 0.6), bike(-7.6, 2.4, 1.62)), (-3, -17, 6.5), (-6, 9, 4.5), 26),
    "toko": (lambda: (put("ubengkel"), man(4, -4, 0.6)), (3, -17, 7), (8.5, 6, 4.5), 26),
    "belakang": (lambda: put("ubengkel"), (34, 38, 18), (0, 0, 7), 34),
    "muatan": (lambda: (put("bronjong"), bike(0, 0), put("karung_muat", 5, 0), put("bak_kayu", 13, 0, 0, 2), put("knalpot_brong", 7.5, -1)), (2, -20, 8), (7, 0, 2), 34),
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
