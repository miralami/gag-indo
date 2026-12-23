"""Player's-eye preview renders of crops.blend.

    blender --background assets/crops/crops.blend --python assets/crops/render_preview.py -- [mode ...]
modes: ripe (one shot per crop), grow (tumbuh and bibit), row (6 tiles, 750 px wide),
       garden (all twelve crops ripe, growing and as seedlings from the gate, phone size)
"""

import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "preview")
os.makedirs(OUT, exist_ok=True)
MODES = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else ["ripe", "grow", "row", "garden"]
IDS = "padi singkong jagung bawang cabai tembakau kopi tebu kakao cengkeh durian sawit".split()

scene = bpy.context.scene
crops = {o.name: o for o in scene.collection.objects if o.type == "MESH"}


def mat(name, colour):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*[(c / 255) ** 2.2 for c in colour], 1)
    bsdf.inputs["Roughness"].default_value = 0.9
    return m


def box(size, loc, material):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.scale = size
    o.data.materials.append(material)
    return o


ground = box((300, 300, 0.2), (0, 0, -0.5), mat("grass", (104, 140, 62)))
soil = mat("soil", (112, 78, 52))
wood = mat("wood", (138, 88, 52))
grey = mat("grey", (128, 128, 132))


def tile(x):
    return [box((6, 6, 0.4), (x, 0, -0.2), soil)] + [
        box(s, (x + dx, dy, -0.1), wood)
        for s, dx, dy in (((6.3, 0.2, 0.4), 0, 3.05), ((6.3, 0.2, 0.4), 0, -3.05), ((0.2, 6.3, 0.4), 3.05, 0), ((0.2, 6.3, 0.4), -3.05, 0))
    ]


def figure(x):
    return [
        box((0.8, 0.8, 2.0), (x - 0.45, 0, 1.0), grey),
        box((0.8, 0.8, 2.0), (x + 0.45, 0, 1.0), grey),
        box((2.0, 1.0, 2.1), (x, 0, 3.05), grey),
        box((1.2, 1.2, 1.2), (x, 0, 4.7), grey),
    ]


world = bpy.data.worlds.new("sky")
scene.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.42, 0.62, 0.85, 1)
bg.inputs["Strength"].default_value = 0.75
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy = 3.6
sun.data.color = (1.0, 0.93, 0.8)
sun.data.angle = 0.05
sun.rotation_euler = (math.radians(42), math.radians(-28), 0)
scene.collection.objects.link(sun)

camera = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(camera)
scene.camera = camera
scene.view_settings.view_transform = "Standard"
try:
    scene.render.engine = "BLENDER_EEVEE"
except TypeError:
    scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 90


def shot(path, width, height, target, hfov, distance=22.0, cam_height=9.0):
    camera.location = (target[0], -distance, cam_height)
    camera.rotation_euler = (Vector(target) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.sensor_fit = "HORIZONTAL"
    camera.data.angle = math.radians(hfov)
    scene.render.resolution_x, scene.render.resolution_y = width, height
    scene.render.filepath = os.path.join(OUT, path)
    bpy.ops.render.render(write_still=True)


for o in crops.values():
    o.hide_render = True

base = tile(0)
man = figure(5.0)


def single(name):
    crops[name].hide_render = False
    crops[name].location = (0, 0, 0)
    shot(f"_{name}.jpg", 460, 440, (1.2, 0, 3.4), 27)
    crops[name].hide_render = True


if "ripe" in MODES:
    for i in IDS:
        single(i)
if "grow" in MODES:
    for i in IDS:
        single(i + "_tumbuh")
    for i in ("bibit", "bibit_rumput", "bibit_pohon", "bibit_sawit"):
        single(i)

if "row" in MODES:
    for o in man:
        o.hide_render = True
    for o in base:
        o.hide_render = True
    for index, group in enumerate((IDS[:6], IDS[6:])):
        made = []
        for k, name in enumerate(group):
            x = (k - 2.5) * 6.4
            made += tile(x)
            crops[name].hide_render = False
            crops[name].location = (x, 0, 0)
        made += figure(-22.5)
        shot(f"phone_row_{index + 1}.jpg", 750, 260, (-0.8, 0, 3.2), 66, distance=34, cam_height=13)
        for name in group:
            crops[name].hide_render = True
        for o in made:
            bpy.data.objects.remove(o)

if "garden" in MODES:
    SEEDLING = {"kopi": "bibit_pohon", "kakao": "bibit_pohon", "cengkeh": "bibit_pohon", "durian": "bibit_pohon", "sawit": "bibit_sawit",
                "padi": "bibit_rumput", "jagung": "bibit_rumput", "tebu": "bibit_rumput", "bawang": "bibit_rumput"}
    for o in man + base:
        o.hide_render = True
    for half, group in enumerate((IDS[:6], IDS[6:])):
        made = []
        for k, crop in enumerate(group):
            for j, look in enumerate((SEEDLING.get(crop, "bibit"), crop + "_tumbuh", crop)):
                x, y = (k - 2.5) * 6.0, j * 6.0
                o = crops[look].copy()
                scene.collection.objects.link(o)
                o.hide_render = False
                o.location = (x, y, 0)
                slab = box((5.9, 5.9, 0.4), (x, y, -0.2), soil)
                made += [o, slab]
        shot(f"garden_{half + 1}.jpg", 844, 390, (0, 6, 2.5), 62, distance=24, cam_height=11)
        for o in made:
            bpy.data.objects.remove(o)
