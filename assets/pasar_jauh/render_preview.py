"""The far version next to the real market, from the same spots and in the same light.

    blender --background --factory-startup --python assets/pasar_jauh/render_preview.py [-- shot ...]
"""
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_pasar_jauh as far  # noqa: E402

SHOTS = {  # eye, target, lens
    "alun": ((-60, -225, 12), (0, 0, 14), 40), "jembatan": ((20, 245, 14), (0, 0, 14), 40),
    "samping": ((230, -90, 25), (0, 0, 14), 40), "dekat": ((-95, -120, 30), (0, 0, 12), 28), "dekat_belakang": ((90, 130, 35), (0, 0, 12), 28),
}
want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
bpy.ops.wm.read_factory_settings(use_empty=True)
far.scene()
sc = bpy.context.scene
real = [o for o in sc.objects if not o.get("cetakan")]
with bpy.data.libraries.load(os.path.join(HERE, "pasar_jauh.blend")) as (a, b):
    b.objects = list(a.objects)
light = b.objects[0]
sc.collection.objects.link(light)
me = bpy.data.meshes.new("rumput")
me.from_pydata([(-900, -900, 0), (900, -900, 0), (900, 900, 0), (-900, 900, 0)], [], [(0, 1, 2, 3)])
g = bpy.data.materials.new("rumput")
g.use_nodes = True
next(n for n in g.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.16, 0.34, 0.05, 1)
me.materials.append(g)
sc.collection.objects.link(bpy.data.objects.new("rumput", me))
w = bpy.data.worlds.new("w")
w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value, bg.inputs["Strength"].default_value = (0.5, 0.68, 0.9, 1), 0.85
sc.world = w
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.data.color = 3.2, (1, 0.94, 0.84)
sun.rotation_euler = (math.radians(48), 0, math.radians(35))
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
sc.render.image_settings.file_format, sc.render.image_settings.quality = "JPEG", 88
sc.render.resolution_x, sc.render.resolution_y = 800, 400
for name, (eye, to, lens) in SHOTS.items():
    if want and name not in want:
        continue
    cam.location, cam.data.lens = eye, lens
    cam.rotation_euler = (Vector(to) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    for kind in ("asli", "jauh"):
        for o in real:
            o.hide_render = kind == "jauh"
        light.hide_render = kind == "asli"
        sc.render.filepath = os.path.join(HERE, "preview", f"{name}_{kind}.jpg")
        bpy.ops.render.render(write_still=True)
