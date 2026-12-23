"""Review renders of village_set.blend (does not save it).

    blender --background assets/village_set/village_set.blend --python assets/village_set/render_preview.py [-- name ... | group]

Each item from player eye height in daylight with a 5.3-stud grey figure, plus group shots beside
the imported house. Writes preview/*.jpg.
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "preview")
ARGS = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
os.makedirs(OUT, exist_ok=True)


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


scene = bpy.context.scene
for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "CYCLES"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        continue
try:
    scene.eevee.taa_render_samples = 16
except AttributeError:
    pass
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 88
scene.view_settings.view_transform = "Standard"

items = {c.name: list(c.objects) for c in scene.collection.children}

bpy.ops.mesh.primitive_plane_add(size=1600)
ground = bpy.context.active_object
ground.data.materials.append(flat("ground", "7d9a48"))


def figure():
    mat = flat("fig", "8c8c8c")
    parts = []
    bpy.ops.mesh.primitive_cylinder_add(radius=0.8, depth=3.9, location=(0, 0, 1.95))
    parts.append(bpy.context.active_object)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.72, location=(0, 0, 4.58))
    parts.append(bpy.context.active_object)
    for p in parts:
        p.data.materials.append(mat)
    return parts


fig = figure()


def stand(x, y, z=0.0):
    for p, h in zip(fig, (1.95, 4.58)):
        p.location = (x, y, z + h)


sun = bpy.data.lights.new("sun", "SUN")
sun.energy = 3.2
sun.color = (1.0, 0.94, 0.82)
sun.angle = math.radians(2)
so = bpy.data.objects.new("sun", sun)
so.rotation_euler = (math.radians(46), 0, math.radians(-32))
scene.collection.objects.link(so)
world = bpy.data.worlds.new("sky")
world.use_nodes = True
scene.world = world
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.46, 0.66, 0.95, 1)
bg.inputs["Strength"].default_value = 0.85

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.data.clip_end = 3000


def shoot(name, loc, target, lens, w=800, h=800):
    cam.location = loc
    cam.data.lens = lens
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    scene.render.resolution_x, scene.render.resolution_y = w, h
    scene.render.filepath = os.path.join(OUT, name + ".jpg")
    bpy.ops.render.render(write_still=True)


def show(names):
    for n, objs in items.items():
        for o in objs:
            o.hide_render = n not in names


for name, objs in items.items():
    if ARGS and name not in ARGS:
        continue
    show({name})
    ground.location.z = 0
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    size = hi - lo
    if name == "jembatan":
        ground.location.z = -9
        stand(3, -20, 0.6)
        shoot(name, (-58, -54, 14), (0, -4, -3), 42, 1200, 800)
        shoot(name + "_deck", (1.5, -46, 5.9), (0, 0, 2), 28, 1200, 700)
        continue
    if name == "padi_petak":
        stand(-9, -8)
        shoot(name, (-14, -20, 9), (0, 0, 1), 46)
        copies = []
        for i in range(-3, 4):
            for j in range(-3, 4):
                c = objs[0].copy()
                c.location = (i * 12, j * 12, 0)
                scene.collection.objects.link(c)
                copies.append(c)
        stand(-44, -46)
        shoot(name + "_field", (-60, -100, 30), (0, 0, 0), 55, 1200, 700)
        for c in copies:
            bpy.data.objects.remove(c)
        continue
    big = max(size.z, max(size.x, size.y) * 0.95, 6.5)
    stand(hi.x * 0.62 + 2.0 if size.z > 12 else hi.x + 1.6, lo.y * 0.45 - 1.0)
    if name in ("motor_bebek", "angkot"):
        stand(lo.x - 1.6, hi.y * 0.7)
    dist = big * 1.55 + 4
    ang = math.radians(-28 if name not in ("motor_bebek", "angkot") else 52)
    eye = Vector((math.sin(ang), -math.cos(ang), 0)) * dist + Vector((0, 0, 5.0))
    shoot(name, eye, (0, 0, max(2.0, size.z * 0.5)), 46)

# group shots beside the house (scale 1.1, its front turned to -Y)
if not ARGS or "group" in ARGS:
    ground.location.z = 0
    house_blend = os.path.join(HERE, "..", "rumah_desa", "rumah_desa.blend")
    with bpy.data.libraries.load(house_blend) as (src, dst):
        dst.objects = list(src.objects)
    house = [o for o in dst.objects if o and o.type == "MESH"]
    turn = Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Scale(1.1, 4)
    for o in house:
        world_m = o.matrix_basis.copy()
        scene.collection.objects.link(o)
        o.matrix_world = turn @ world_m
    layout = {
        "beringin": (-52, 46),
        "beringin_kecil": (84, 62),
        "mangga": (-27, 9),
        "randu": (44, 42),
        "kelapa": (24, 14),
        "pisang": (19.5, 1),
        "bambu": (-4, 36),
        "semak_a": (-10, -18),
        "semak_b": (11, -18.5),
        "motor_bebek": (-18, -17),
        "angkot": (28, -24),
        "menara_air": (58, 14),
        "gardu_kentongan": (-44, -4),
        "halte": (46, -16),
        "lampu_jalan": (-15, -26),
        "bangku": (-26, -22),
    }
    for n, objs in items.items():
        for o in objs:
            o.hide_render = n not in layout
            if n in layout:
                o.location = (*layout[n], 0)
    items["angkot"][0].rotation_euler.z = math.radians(75)
    items["motor_bebek"][0].rotation_euler.z = math.radians(65)
    stand(-4, -22)
    shoot("group", (6, -112, 17), (0, 0, 12), 40, 1600, 800)
    shoot("group_street", (6, -58, 5.3), (2, 0, 9), 27, 1600, 800)
