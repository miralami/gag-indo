"""Previews of the yard behind the market, in place.

    blender --background assets/halaman_pasar/halaman_pasar.blend --python assets/halaman_pasar/render_preview.py [-- shot ...]
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
B = json.load(open(os.path.join(HERE, "boxes.json")))
sc = bpy.context.scene
os.makedirs(os.path.join(HERE, "preview"), exist_ok=True)
# the yard's frame is the scene's; the market is turned round behind it
MARKET = Matrix.Translation((0, 43.6, 0)) @ Matrix.Rotation(math.pi, 4, "Z")


def flat(name, rgb):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*[(c / 255) ** 2.2 for c in rgb], 1)
    b.inputs["Roughness"].default_value = 0.9
    return m


def box(x0, x1, y0, y1, z0, z1, mat):
    me = bpy.data.meshes.new("kotak")
    v = [(x, y, z) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
    me.from_pydata(v, [], [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
    me.materials.append(mat)
    sc.collection.objects.link(bpy.data.objects.new("kotak", me))


def load(folder, pick):
    with bpy.data.libraries.load(os.path.join(HERE, "..", folder, folder + ".blend")) as (a, b):
        b.objects = [n for n in a.objects if pick(n)]
    return b.objects


for n, (x, y, yaw) in B["places"].items():
    bpy.data.objects[n].matrix_world = Matrix.Translation((x, y, 0.1)) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
for o in load("pasar_muka", lambda n: n.startswith("pasar_")):
    sc.collection.objects.link(o)
    o.matrix_world = MARKET
R = json.load(open(os.path.join(HERE, "..", "ruko_samping", "boxes.json")))
for o in load("ruko_samping", lambda n: n.startswith("ruko_") or n.startswith("atap_")):
    sc.collection.objects.link(o)
    x, y, yaw = (*R["roof_blender_xy"], 0) if o.name.startswith("atap_") else R["places_blender_xy_yaw"][o.name[5:]]
    o.matrix_world = MARKET @ Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
motor = load("village_set", lambda n: n == "motor_bebek")[0]
for x, y, yaw in B["motors"]:
    o = motor.copy()
    sc.collection.objects.link(o)
    o.parent = None
    o.matrix_world = Matrix.Translation((x, y, 0.1)) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
box(-500, 500, -500, 500, -1, -0.02, flat("rumput", (112, 158, 66)))
for x0, x1, y0, y1 in B["slabs"]:
    box(x0, x1, y0, y1, -0.1, 0.1, flat("semen", (186, 184, 176)))
box(66, 72, -10, 80, -0.1, 0.02, flat("gang", (176, 146, 104)))
# the words the game writes, so the pictures show them
letters = flat("huruf", (250, 250, 250))
for q in B["boards"]:
    if q["item"] == "truk_sayur":
        x, y, _ = B["places"][q["item"]]
        c = bpy.data.curves.new("tulisan", "FONT")
        c.body, c.align_x, c.align_y, c.size = "DOA IBU", "CENTER", "CENTER", 1.1
        c.offset = 0.02
        c.materials.append(letters)
        o = bpy.data.objects.new("tulisan", c)
        o.location = (x + q["centre"][0], y - q["centre"][2], q["centre"][1] + 0.1)
        o.rotation_euler = (math.radians(90 - q["tilt"]), 0, 0)
        sc.collection.objects.link(o)
skin, shirt = flat("kulit", (230, 180, 130)), flat("baju", (48, 92, 170))
for x, y in ((2, -12), (25, -20), (-19, -13)):
    for dx in (-0.5, 0.5):
        box(x + dx - 0.48, x + dx + 0.48, y - 0.45, y + 0.45, 0.1, 2.1, shirt)
    box(x - 1, x + 1, y - 0.5, y + 0.5, 2.1, 4.1, shirt)
    box(x - 0.6, x + 0.6, y - 0.6, y + 0.6, 4.1, 5.3, skin)
w = bpy.data.worlds.new("w")
w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value, bg.inputs["Strength"].default_value = (0.5, 0.68, 0.9, 1), 0.85
sc.world = w
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.data.color, sun.data.angle = 3.2, (1, 0.94, 0.84), 0.04
sun.rotation_euler = (math.radians(48), 0, math.radians(-35))
sc.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.clip_end = 1500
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
SHOTS = {  # eye, target, lens
    "semua": ((0, -75, 22), (0, 0, 7), 24), "bongkar": ((14, -34, 7), (35, -7, 5), 24), "truk": ((56, -34, 7), (33, -14, 5), 26),
    "parkir": ((-8, -27, 7), (-29, -4, 4.5), 24), "sampah": ((-38, -24, 7), (-50, -5, 3), 28), "jembatan": ((0, -245, 14), (0, 0, 12), 40),
}
for name, (eye, to, lens) in SHOTS.items():
    if want and name not in want:
        continue
    cam.location = eye
    cam.rotation_euler = (Vector(to) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    sc.render.filepath = os.path.join(HERE, "preview", name + ".jpg")
    bpy.ops.render.render(write_still=True)
