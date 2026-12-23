"""Review renders: pasar_muka in place on the diorama, with the shops of pasar_samping on both sides.

    blender --background assets/pasar_muka/pasar_muka.blend --python assets/pasar_muka/render_preview.py [-- shot ...]

Does not save the .blend. Writes preview/*.jpg.
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.dirname(HERE)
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


def append(path, matrix, skip="_REF", only=None):
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = [only] if only else list(src.objects)
    objs = [o for o in dst.objects if o and o.type == "MESH" and not o.name.startswith(skip)]
    for o in objs:
        scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    for o in objs:
        o.parent = None
        o.matrix_world = matrix @ o.matrix_world
    return objs


# the diorama's footprint centre is at y = +1.55 in its own file
append(os.path.join(ASSETS, "pasar", "pasar_diorama.blend"), Matrix.Translation((0, -1.55, 0)))
# the shops along both sides, placed as in tools/studio/village_build.luau
for x, turn in ((50.4, 0.0), (-50.4, math.pi)):
    append(os.path.join(ASSETS, "village_set3", "village_set3.blend"), Matrix.Translation((x, 0.5, 0)) @ Matrix.Rotation(turn, 4, "Z"),
           only="pasar_samping")
for x in (-85, 108):
    append(os.path.join(ASSETS, "rumah_desa", "rumah_desa.blend"), Matrix.Translation((x, -30, 0)) @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Scale(1.1, 4))


def slab(x0, x1, y0, y1, z, mat):
    me = bpy.data.meshes.new("slab")
    me.from_pydata([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [], [[0, 1, 2, 3]])
    me.materials.append(mat)
    scene.collection.objects.link(bpy.data.objects.new("slab", me))


slab(-700, 700, -700, 700, -0.3, flat("grass", "7d9a48"))
slab(-300, 300, -67, -58, -0.1, flat("path", "a58560"))

# 5.3-stud player figures for scale
grey = flat("fig", "3f6fb0")
for x, y in ((8, -60), (-4, -47), (24, -56)):
    bpy.ops.mesh.primitive_cylinder_add(radius=0.9, depth=3.9, location=(x, y, 1.95))
    bpy.context.active_object.data.materials.append(grey)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.75, location=(x, y, 4.6))
    bpy.context.active_object.data.materials.append(grey)

for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "CYCLES"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        continue
try:
    scene.eevee.taa_render_samples = 12
except AttributeError:
    pass
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 88
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("sky")
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = lin("a8cdee")
bg.inputs["Strength"].default_value = 0.85
scene.world = world
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy = 3.0
sun.data.color = (1.0, 0.94, 0.84)
sun.data.angle = 0.05
sun.rotation_euler = (math.radians(46), 0, math.radians(-28))
scene.collection.objects.link(sun)

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam

# name: (eye, target, vertical fov, width, height). 70 deg vertical is Roblox's default.
SHOTS = {
    "alun_alun": ((-4, -130, 10), (0, -45, 17), 62, 1375, 635),
    "alun_alun_34": ((-84, -122, 12), (4, -42, 14), 56, 1375, 635),
    "path_front": ((12, -74, 8), (-2, -45, 13), 70, 1375, 635),
    "path_wing": ((50, -68, 7), (20, -44, 10), 70, 1375, 635),
    "inside_gate": ((-1, -66, 9), (2, -20, 8), 70, 1375, 635),
    "corner": ((84, -112, 12), (28, -36, 11), 56, 1375, 635),
    "corner_close": ((68, -72, 7), (44, -44, 9), 70, 1375, 635),
    "bridge_side": ((30, 243, 16), (0, 0, 16), 40, 1375, 635),
    "back_close": ((-26, 94, 9), (2, 44, 10), 60, 1375, 635),
    "aerial": ((95, -135, 80), (0, -35, 8), 50, 1200, 800),
}

for name, (eye, target, fov, w, h) in SHOTS.items():
    if ARGS and name not in ARGS:
        continue
    cam.location = eye
    cam.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    cam.data.sensor_fit = "VERTICAL"
    cam.data.angle_y = math.radians(fov)
    cam.data.clip_end = 3000
    scene.render.resolution_x, scene.render.resolution_y = w, h
    scene.render.filepath = os.path.join(OUT, name + ".jpg")
    bpy.ops.render.render(write_still=True)
    print("SHOT", name)
