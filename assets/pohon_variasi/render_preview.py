"""Originals beside their new shapes, and the far versions seen from 150 studs, at phone size.
blender --background assets/pohon_variasi/pohon_variasi.blend --python assets/pohon_variasi/render_preview.py"""

import math
import os

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
scene = bpy.context.scene
NEW = [o for o in scene.objects]
OLD = {"kelapa": 1, "bambu": 1, "mangga": 2, "randu": 2, "beringin_kecil": 2}


def append(path, names):
    with bpy.data.libraries.load(os.path.join(HERE, "..", path)) as (_, to):
        to.objects = names
    for o in to.objects:
        scene.collection.objects.link(o)


parts = {k: [k, k + "_2"][:n] for k, n in OLD.items()}
for o in NEW:
    o.name = "n_" + o.name
append("village_set/village_set.blend", [p for v in parts.values() for p in v])
append("village_set2/village_set2.blend", ["pisang2"])
parts["pisang2"] = ["pisang2"]
for o in NEW:
    o.name = o.name[2:]
    parts[o.name] = [o.name]


def flat(c):
    mat = bpy.data.materials.new("flat")
    mat.use_nodes = True
    next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*[(k / 255) ** 2.2 for k in c], 1)
    return mat


def box(size, loc, mat):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    bpy.context.object.scale = size
    bpy.context.object.data.materials.append(mat)


box((900, 900, 0.2), (0, 0, -0.1), flat((112, 146, 70)))
box((2, 1.2, 5.3), (0, -6, 2.65), flat((74, 112, 168)))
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
try:
    scene.render.engine = "BLENDER_EEVEE"
except TypeError:
    scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.eevee.taa_render_samples = 16
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 1266, 585
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 86


def shoot(name, row, dist, height, fov, step):
    for v in parts.values():
        for p in v:
            bpy.data.objects[p].hide_render = True
    for i, k in enumerate(row):
        for p in parts[k]:
            o = bpy.data.objects[p]
            o.hide_render, o.location = False, ((i - (len(row) - 1) / 2) * step, 6, 0)
    cam.location = (0, -dist, height)
    cam.rotation_euler = (Vector((0, 0, 11 if dist < 100 else 9)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.angle = math.radians(fov)
    scene.render.filepath = os.path.join(HERE, "preview", name + ".jpg")
    bpy.ops.render.render(write_still=True)


shoot("dekat_1", ["kelapa", "kelapa_b", "kelapa_c", "pisang2", "pisang_b", "pisang_c"], 62, 9, 72, 17)
shoot("dekat_2", ["bambu", "bambu_b", "mangga", "mangga_b", "randu", "randu_b"], 66, 9, 76, 19)
shoot("jauh", ["kelapa", "kelapa_jauh", "beringin_kecil", "beringin_kecil_jauh", "mangga", "mangga_jauh", "bambu", "bambu_jauh"], 150, 9, 66, 25)
