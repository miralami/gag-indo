"""One phone-size preview of the greenery beside a 5.3-stud player:
blender --background assets/alam_desa/alam_desa.blend --python assets/alam_desa/render_preview.py"""

import math
import os

import bpy
from mathutils import Vector

scene = bpy.context.scene
for name, x, y in (("pohon_kamboja", -11, 6), ("pohon_kamboja_2", 13, 7), ("rumpun_semak", -8, -5), ("semak_a", 0, -5), ("semak_b", 7, -5)):
    bpy.data.objects[name].location = (x, y, 0)


def flat(c):
    mat = bpy.data.materials.new("flat")
    mat.use_nodes = True
    next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*[(k / 255) ** 2.2 for k in c], 1)
    return mat


def box(size, loc, mat):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    bpy.context.object.scale = size
    bpy.context.object.data.materials.append(mat)


box((400, 400, 0.2), (0, 0, -0.1), flat((112, 146, 70)))
blue = flat((74, 112, 168))
for s, dx, z in (((0.8, 0.8, 2.0), -0.45, 1.0), ((0.8, 0.8, 2.0), 0.45, 1.0), ((2.0, 1.0, 2.1), 0, 3.05), ((1.2, 1.2, 1.2), 0, 4.7)):
    box(s, (1 + dx, 2, z), blue)
world = bpy.data.worlds.new("sky")
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.45, 0.62, 0.85, 1)
scene.world = world
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.rotation_euler = 3.2, (math.radians(45), 0, math.radians(-30))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.location = (0, -34, 9)
cam.rotation_euler = (Vector((0, 0, 4.6)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.angle = math.radians(56)
try:
    scene.render.engine = "BLENDER_EEVEE"
except TypeError:
    scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.eevee.taa_render_samples = 16
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 1266, 585
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 88
scene.render.filepath = os.path.join(os.path.dirname(os.path.abspath(__file__)), "preview", "alam.jpg")
bpy.ops.render.render(write_still=True)
