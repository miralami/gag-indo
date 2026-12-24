"""Previews of pasar_dalam: each stall from a player's eye, then the main aisle inside the market.

    blender --background assets/pasar_dalam/pasar_dalam.blend --python assets/pasar_dalam/render_preview.py -- [stalls|aisle]
"""

import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "preview")
MODES = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else ["stalls", "aisle"]
scene = bpy.context.scene
src = {o.name: o for o in scene.objects if o.type == "MESH"}
for o in src.values():
    o.hide_render = True


def flat(name, c):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    b = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*[(k / 255) ** 2.2 for k in c], 1)
    b.inputs["Roughness"].default_value = 0.9
    return mat


def put(name, x, y, yaw=0, z=0):
    o = src[name].copy()
    scene.collection.objects.link(o)
    o.hide_render = False
    o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
    return o


def box(size, loc, mat):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    bpy.context.object.scale = size
    bpy.context.object.data.materials.append(mat)


def person(x, y):
    for s, dx, z in (((0.8, 0.8, 2.0), -0.45, 1.0), ((0.8, 0.8, 2.0), 0.45, 1.0), ((2.0, 1.0, 2.1), 0, 3.05), ((1.2, 1.2, 1.2), 0, 4.7)):
        box(s, (x + dx, y, z), blue)


blue = flat("fig", (74, 112, 168))
world = bpy.data.worlds.new("sky")
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.45, 0.62, 0.85, 1)
bg.inputs["Strength"].default_value = 0.9
scene.world = world
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.data.color, sun.data.angle = 3.0, (1, 0.94, 0.84), 0.05
sun.rotation_euler = (math.radians(48), 0, math.radians(-30))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
try:
    scene.render.engine = "BLENDER_EEVEE"
except TypeError:
    scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.eevee.taa_render_samples = 12
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 86
scene.view_settings.view_transform = "Standard"


def shot(name, eye, target, vfov, w, h):
    cam.location = eye
    cam.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle = math.radians(vfov)
    scene.render.resolution_x, scene.render.resolution_y = w, h
    scene.render.filepath = os.path.join(OUT, name)
    bpy.ops.render.render(write_still=True)


if "stalls" in MODES:
    box((400, 400, 0.2), (0, 0, -0.1), flat("floor", (150, 146, 138)))
    names = [n for n in src if n.startswith("lapak_")] + ["meja_timbang"]
    for row, group in enumerate((names[:4], names[4:])):
        made = [put(n, (i - 1.5) * 13.5, 0) for i, n in enumerate(group)]
        if row == 0:
            person(-28.2, -5.5)
        shot(f"lapak_{row + 1}.jpg", (0, -30, 8.5), (0, 0, 5.2), 33, 1500, 460)
        for o in made:
            bpy.data.objects.remove(o)

if "aisle" in MODES:
    with bpy.data.libraries.load(os.path.join(HERE, "..", "pasar", "pasar_diorama.blend")) as (a, b):
        b.objects = [n for n in a.objects if n.startswith(("Pendopo", "Wall", "Ground_Dirt"))]
    for o in b.objects:
        scene.collection.objects.link(o)
    for name, x, y, yaw in json.load(open(os.path.join(HERE, "boxes.json")))["places_blender_xy_yaw"].values():
        put(name, x, y, yaw)
    for i in range(6):
        for j in range(5):
            put("lantai_semen", -40 + 16 * i, -34 + 16 * j)
    for y in (-31, -20, -9):
        put("lampu_gantung", -3.5, y + 5.5)
    put("terpal_lorong", -3.5, -20)
    put("meja_timbang", -3.5, 8, 0)
    person(-5.5, -24)
    shot("lorong.jpg", (-3.5, -48, 7.5), (-3.5, 0, 6), 60, 1375, 635)
    shot("lorong_dekat.jpg", (0.5, -30, 7), (-14, -14, 4.5), 62, 1375, 635)
    shot("timur.jpg", (44, -34, 9), (24, 2, 5), 60, 1375, 635)
