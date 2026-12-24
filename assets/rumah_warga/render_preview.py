"""Review shots of rumah_warga.blend (does not save it), angled like the references in refs/.

    blender --background assets/rumah_warga/rumah_warga.blend --python assets/rumah_warga/render_preview.py

Writes preview/<a..e>.jpg (with a 5.3-stud figure), preview/back.jpg and preview/street.jpg. Pass `-- ac` to render
only houses a and c.
"""

import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "preview")
ONLY = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "abcde"
# camera azimuth per house, degrees from the front towards the viewer's right
ANGLE = {"a": 30, "b": 24, "c": 30, "d": 26, "e": 22}


def flat(name, rgb):
    mat = bpy.data.materials.new(name)
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.95
    return mat


scene = bpy.context.scene
for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "CYCLES"):
    try:
        scene.render.engine = engine
        break
    except TypeError:
        continue
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 88
scene.view_settings.view_transform = "Standard"

bpy.ops.mesh.primitive_plane_add(size=900, location=(0, 0, -0.02))
bpy.context.active_object.data.materials.append(flat("ground", (0.45, 0.33, 0.2)))
figure = flat("figure", (0.02, 0.1, 0.5))
parts = []
bpy.ops.mesh.primitive_cylinder_add(radius=0.9, depth=3.8, location=(0, 0, 1.9))
parts.append(bpy.context.active_object)
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.75, location=(0, 0, 4.55))
parts.append(bpy.context.active_object)
for part in parts:
    part.data.materials.append(figure)

sun = bpy.data.lights.new("sun", "SUN")
sun.energy = 2.3
sun.angle = math.radians(4)
sun_obj = bpy.data.objects.new("sun", sun)
sun_obj.rotation_euler = (math.radians(46), 0, math.radians(158))
scene.collection.objects.link(sun_obj)
world = bpy.data.worlds.new("sky")
scene.world = world
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.75, 0.8, 0.9, 1.0)
bg.inputs["Strength"].default_value = 0.65


def shoot(name, loc, target, lens, size):
    cam_data = bpy.data.cameras.new(name)
    cam_data.lens = lens
    cam = bpy.data.objects.new(name, cam_data)
    scene.collection.objects.link(cam)
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = size
    os.makedirs(OUT, exist_ok=True)
    scene.render.filepath = os.path.join(OUT, name + ".jpg")
    bpy.ops.render.render(write_still=True)


def only(key):
    for other in "abcde":
        bpy.data.collections["RumahWarga_" + other.upper()].hide_render = key is not None and other != key


for i, key in enumerate("abcde"):
    if key not in ONLY:
        continue
    x = (2 - i) * 48
    only(key)
    for part, z in zip(parts, (1.9, 4.55)):
        part.location = (x + 1.5, 16.5, z)
    a = math.radians(ANGLE[key])
    dist, height = 94, 35
    # the viewer's right is -x
    shoot(key, (x - math.sin(a) * dist, math.cos(a) * dist, height), (x, 0, 7.5), 80, (900, 900))

only(None)
for part in parts:
    part.location.y = -300
if ONLY == "abcde":
    shoot("back", (40, -300, 130), (0, 0, 4), 50, (1600, 500))
    shoot("street", (-40, 290, 14), (0, 0, 9), 42, (1800, 420))  # about a player's eye height
