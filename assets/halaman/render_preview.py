"""The five yard packs and the weeds, as village_halaman.py lays them out, at phone size.
blender --background assets/halaman/halaman.blend --python assets/halaman/render_preview.py"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools", "studio"))
try:
    from village_halaman import PACKS
except ImportError:  # Blender's Python has no Pillow: read the table alone
    text = open(os.path.join(HERE, "..", "..", "tools", "studio", "village_halaman.py"), encoding="utf-8").read()
    space = {}
    exec(text[text.index("PACKS = {"):text.index("YARD_TURN")], space)
    PACKS = space["PACKS"]
scene = bpy.context.scene
own = {o.name: [o] for o in scene.objects}
for path, names in (("village_set/village_set.blend", ["bangku"]), ("village_set2/village_set2.blend", ["kandang", "ayam_betina", "anak_ayam"]),
                    ("village_set3/village_set3.blend", ["drum_biru", "pagar_bambu"]), ("pohon_variasi/pohon_variasi.blend", ["pisang_c"])):
    with bpy.data.libraries.load(os.path.join(HERE, "..", path)) as (_, to):
        to.objects = names
    own.update({o.name.split(".")[0]: [o] for o in to.objects})
for o in list(scene.objects):
    scene.collection.objects.unlink(o)


def put(name, x, y, yaw):
    for o in own[name]:
        c = bpy.data.objects.new(name, o.data)
        c.matrix_world = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
        scene.collection.objects.link(c)


def flat(c):
    mat = bpy.data.materials.new("flat")
    mat.use_nodes = True
    next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*[(k / 255) ** 2.2 for k in c], 1)
    return mat


def box(size, loc, mat):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    bpy.context.object.scale = size
    bpy.context.object.data.materials.append(mat)


for i, pack in enumerate(PACKS.values()):
    cx, cy = (i % 3 - 1) * 17, 7 - (i // 3) * 15
    for q in pack["items"]:
        put(q["model"], cx + q["x"], cy - q["z"], q["yaw"])
box((400, 400, 0.2), (0, 0, -0.1), flat((112, 146, 70)))
box((2, 1.2, 5.3), (8.6, -10, 2.65), flat((74, 112, 168)))
world = bpy.data.worlds.new("sky")
world.use_nodes = True
next(n for n in world.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.45, 0.62, 0.85, 1)
scene.world = world
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.rotation_euler = 3.2, (math.radians(45), 0, math.radians(-30))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.location = (0, -38, 17)
cam.rotation_euler = (Vector((0, 0, 1.5)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.angle = math.radians(62)
try:
    scene.render.engine = "BLENDER_EEVEE"
except TypeError:
    scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.eevee.taa_render_samples = 16
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 1266, 585
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 88
scene.render.filepath = os.path.join(HERE, "preview", "paket.jpg")
bpy.ops.render.render(write_still=True)
