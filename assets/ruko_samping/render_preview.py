"""Previews of ruko_samping with the real market front and back around it.

    blender --background assets/ruko_samping/ruko_samping.blend --python assets/ruko_samping/render_preview.py -- [names of shots]
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
B = json.load(open(os.path.join(HERE, "boxes.json")))
want = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
sc = bpy.context.scene
src = {o.name: o for o in sc.objects if o.type == "MESH"}


def flat(name, c):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*[(k / 255) ** 2.2 for k in c], 1)
    b.inputs["Roughness"].default_value = 0.95
    return m


def put(o, x, y, yaw, dy=0.0, z=0.0):
    c = o.copy()
    sc.collection.objects.link(c)
    c.hide_render = False
    c.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Translation((0, dy, 0))


def box(x, y, z, sx, sy, sz, m):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z))
    bpy.context.object.scale = (sx, sy, sz)
    bpy.context.object.data.materials.append(m)


for o in src.values():
    o.hide_render = True
for n, (x, y, yaw) in B["places_blender_xy_yaw"].items():
    put(src["ruko_" + n], x, y, yaw)
    put(src["isi_" + n], x, y, yaw)
    if n in B["closed"]:
        put(src[B["closed"][n]], x, y, yaw, B["faces"][n] + 0.05, 0.5)
with bpy.data.libraries.load(os.path.join(HERE, "..", "pasar_muka", "pasar_muka.blend")) as (a, b):
    b.objects = [n for n in a.objects if n.startswith("pasar_")]
for o in b.objects:
    sc.collection.objects.link(o)
box(0, 0, -0.55, 700, 700, 1, flat("rumput", (112, 158, 66)))
box(-68.6, 0, -0.02, 6, 160, 0.1, flat("gang", (176, 146, 104)))
box(0, -58, -0.02, 300, 12, 0.1, flat("jalan", (150, 122, 92)))
box(0, 0, 0.0, 94, 78, 0.1, flat("lantai", (188, 186, 178)))
kulit, baju = flat("kulit", (230, 180, 130)), flat("baju", (48, 92, 170))
for x, y in ((61.0, -24), (68.0, 3), (61.0, 30), (-61.2, -22), (-68.0, 24)):
    for sx, sy, sz, dx, z, m in ((0.95, 0.9, 2, -0.5, 1, baju), (0.95, 0.9, 2, 0.5, 1, baju), (1, 2, 2, 0, 3, baju), (1.2, 1.2, 1.2, 0, 4.7, kulit)):
        box(x, y + dx, z, sx, sy, sz, m)
w = bpy.data.worlds.new("w")
w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.5, 0.68, 0.9, 1)
bg.inputs["Strength"].default_value = 0.85
sc.world = w
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.data.color, sun.data.angle = 3.2, (1, 0.94, 0.84), 0.04
sc.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.clip_end = 900
sc.collection.objects.link(cam)
sc.camera = cam
try:
    sc.render.engine = "BLENDER_EEVEE"
except TypeError:
    sc.render.engine = "BLENDER_EEVEE_NEXT"
sc.eevee.taa_render_samples = 16
sc.view_settings.view_transform = "Standard"
sc.render.image_settings.file_format = "JPEG"
sc.render.image_settings.quality = 88
sc.render.resolution_x, sc.render.resolution_y = 1280, 640
SHOTS = {  # eye, target, lens, side the sun is on
    "muka_kiri": ((-33, -84, 9), (-33, -45, 8), 24, -1), "muka_kanan": ((33, -84, 9), (33, -45, 8), 24, -1),
    "muka_dalam": ((14, -8, 9), (-36, -41, 7), 24, -1), "muka_ujung": ((78, -72, 12), (46, -44, 7), 26, 1),
    "isi_jajanan": ((-28.6, -60, 6.5), (-24.4, -44, 5), 20, -1), "isi_pulsa": ((28.6, -60, 6.5), (24.4, -44, 5), 20, -1),
    "isi_fotokopi": ((-37, -58, 6), (-40, -44, 5), 20, -1), "isi_cukur": ((37, -58, 6), (40, -44, 5), 20, -1),
    "kanan": ((112, -34, 13), (54, 2, 9), 26, 1), "kiri": ((-112, -34, 13), (-54, 2, 9), 26, -1),
    "tani": ((84, -28, 7), (55, -26, 6.5), 24, 1), "alat": ((84, -2, 7), (55, 0.5, 6.5), 24, 1), "pakaian": ((84, 25, 7), (55, 27, 6.5), 24, 1),
    "warteg": ((-84, -28, 7), (-55, -26, 6.5), 24, -1), "buah": ((-84, -2, 7), (-55, 0.5, 6.5), 24, -1), "daging": ((-84, 25, 7), (-55, 27, 6.5), 24, -1),
    "teras": ((61.5, -44, 6.5), (60.5, 30, 5), 24, 1), "sudut": ((92, -92, 14), (38, -30, 9), 26, 1), "dalam": ((-30, -30, 8), (47, 12, 8), 22, 1),
}
for name, (eye, to, lens, side) in SHOTS.items():
    if want and name not in want:
        continue
    sun.rotation_euler = (math.radians(50), 0, math.radians(48 * side))
    cam.location = eye
    cam.rotation_euler = (Vector(to) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    sc.render.filepath = os.path.join(HERE, "preview", name + ".jpg")
    bpy.ops.render.render(write_still=True)
