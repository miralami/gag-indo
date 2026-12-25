"""Preview of a workshop from its Luau data (src/shared/Bengkel.luau or BengkelJadul.luau), without Studio.

    lune run assets/bengkel/dump_parts.luau parts.json BengkelJadul
    blender --background --factory-startup --python assets/bengkel/render_preview.py -- parts.json

Writes preview/[jadul_]<shot>.jpg with a 5.3-stud figure and a grey box where the bike goes. Colours only, no Roblox materials.
"""

import json
import math
import os
import sys

import bpy
from mathutils import Euler, Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = json.load(open(sys.argv[sys.argv.index("--") + 1], encoding="utf-8"))
TO_BLENDER = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))  # Roblox (x, y, z) -> Blender (x, -z, y)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
mats = {}


def material(hexv):
    if hexv not in mats:
        m = bpy.data.materials.new(hexv)
        m.use_nodes = True
        rgb = [(int(hexv[i : i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)]
        bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Base Color"].default_value = (*rgb, 1)
        bsdf.inputs["Roughness"].default_value = 0.9
        mats[hexv] = m
    return mats[hexv]


def shape(kind):
    h = 0.5
    if kind == "Cylinder":  # its axis is x
        ring = [(math.cos(i * math.tau / 20) / 2, math.sin(i * math.tau / 20) / 2) for i in range(20)]
        v = [(-h, a, b) for a, b in ring] + [(h, a, b) for a, b in ring]
        return v, [tuple(range(19, -1, -1)), tuple(range(20, 40))] + [(i, (i + 1) % 20, 20 + (i + 1) % 20, 20 + i) for i in range(20)]
    if kind == "Wedge":  # full height at +z, nothing at -z
        v = [(-h, -h, -h), (h, -h, -h), (h, -h, h), (-h, -h, h), (-h, h, h), (h, h, h)]
        return v, [(0, 1, 2, 3), (3, 2, 5, 4), (0, 4, 5, 1), (0, 3, 4), (1, 5, 2)]
    v = [(x, y, z) for x in (-h, h) for y in (-h, h) for z in (-h, h)]
    return v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]


def add(p):
    r = [math.radians(a) for a in p["rot"]]
    rot = Matrix.Rotation(r[0], 3, "X") @ Matrix.Rotation(r[1], 3, "Y") @ Matrix.Rotation(r[2], 3, "Z")
    v, f = shape(p["shape"])
    pts = [TO_BLENDER @ (rot @ Vector([c * s for c, s in zip(q, p["size"])]) + Vector(p["at"])) for q in v]
    me = bpy.data.meshes.new(p["name"])
    me.from_pydata(pts, [], f)
    me.materials.append(material(p["color"]))
    me.validate()
    o = bpy.data.objects.new(p["name"], me)
    scene.collection.objects.link(o)
    if p.get("text"):
        c = bpy.data.curves.new("text", "FONT")
        c.body, c.align_x, c.align_y, c.offset = p["text"], "CENTER", "CENTER", 0.015
        c.materials.append(material(p["textColor"]))
        t = bpy.data.objects.new("text", c)
        scene.collection.objects.link(t)
        bpy.context.view_layer.update()
        s = min(p["size"][0] * 0.94 / t.dimensions.x, p["size"][1] * 0.8 / t.dimensions.y)
        t.scale = (s, s, s)
        t.rotation_euler = Euler((math.pi / 2, 0, 0))
        t.location = TO_BLENDER @ (Vector(p["at"]) + Vector((0, 0, p["size"][2] / 2 + 0.03)))


def box(size, at, color, yaw=0):
    add({"name": "x", "shape": "Block", "size": size, "at": at, "rot": [0, yaw, 0], "color": color})


for part in DATA["parts"]:
    add(part)
bike = DATA["bike"]
box((1.6, 3.6, 7), (bike["at"][0], bike["at"][1] + 1.8, bike["at"][2]), "777777", bike["yaw"])
box((400, 0.1, 400), (0, -0.05, 0), "7f9450")
box((2, 4, 1), (1, 2.6, 8), "2f5fc0")
box((1.2, 1.2, 1.2), (1, 5.2, 8), "f0c040")

for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        continue
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 85
scene.view_settings.view_transform = "Standard"
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.data.color = 3.0, (1, 0.93, 0.82)
sun.rotation_euler = (math.radians(50), 0, math.radians(25))
scene.collection.objects.link(sun)
world = bpy.data.worlds.new("sky")
scene.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value, bg.inputs["Strength"].default_value = (0.75, 0.8, 0.9, 1), 0.8
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
scene.render.resolution_x, scene.render.resolution_y = 1100, 800
PREFIX = "jadul_" if DATA["name"] == "BengkelJadul" else ""
# name: camera and target in Roblox axes, lens
SHOTS = {
    "depan": ((30, 22, 48), (0, 7.5, 1), 40),
    "dalam": ((-1, 6.5, 19), (-1, 5.2, -9), 24),
    "belakang": ((-32, 24, -42), (0, 7, 0), 40),
}
for name, (pos, target, lens) in SHOTS.items():
    cam.data.lens = lens
    cam.location = TO_BLENDER @ Vector(pos)
    cam.rotation_euler = (TO_BLENDER @ Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(HERE, "preview", PREFIX + name + ".jpg")
    bpy.ops.render.render(write_still=True)
