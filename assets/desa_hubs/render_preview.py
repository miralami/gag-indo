"""Review shots of desa_hubs.blend (does not save it).

    blender --background assets/desa_hubs/desa_hubs.blend --python assets/desa_hubs/render_preview.py

Writes preview/<name>.jpg from the same side as the reference sheet, with a 5.3-stud figure.
"""

import math
import os

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "preview")
# name: (which side the camera stands: -1 left / 1 right, figure position)
SHOTS = {"balai": (1, (3, -14)), "pakrt": (1, (-19, -18)), "warung": (1, (-5, -13)), "musala": (-1, (-8, -13)), "polsek": (-1, (-9, -12))}


def flat(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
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
scene.render.image_settings.quality = 85
scene.view_settings.view_transform = "Standard"

bpy.ops.mesh.primitive_plane_add(size=600, location=(0, 0, -0.03))
bpy.context.active_object.data.materials.append(flat("ground", (0.2, 0.25, 0.09)))
skin, shirt = flat("skin", (0.8, 0.55, 0.05)), flat("shirt", (0.02, 0.1, 0.45))
parts = []
for size, z, mat in (((2, 1, 2), 1.0, shirt), ((2, 1, 2), 3.0, shirt), ((1.2, 1.2, 1.2), 4.65, skin)):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.active_object
    o.scale = size
    o.data.materials.append(mat)
    parts.append((o, z))

sun = bpy.data.lights.new("sun", "SUN")
sun.energy = 3.0
sun.color = (1.0, 0.93, 0.82)
sun.angle = math.radians(3)
sun_obj = bpy.data.objects.new("sun", sun)
sun_obj.rotation_euler = (math.radians(50), 0, math.radians(25))
scene.collection.objects.link(sun_obj)
world = bpy.data.worlds.new("sky")
scene.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.75, 0.8, 0.9, 1.0)
bg.inputs["Strength"].default_value = 0.7

cam_data = bpy.data.cameras.new("cam")
cam_data.lens = 60
cam = bpy.data.objects.new("cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam
scene.render.resolution_x, scene.render.resolution_y = 1100, 850
os.makedirs(OUT, exist_ok=True)
hubs = [o for o in scene.collection.objects if o.name.startswith("hub_")]
for name, (side, (fx, fy)) in SHOTS.items():
    for o in hubs:
        o.hide_render = o.name != "hub_" + name
    for o, z in parts:
        o.location = (fx, fy, z)
    target = Vector((0, -1, 10))
    cam.location = target + Vector((side * 0.58, -0.82, 0.48)).normalized() * 108
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(OUT, name + ".jpg")
    bpy.ops.render.render(write_still=True)
