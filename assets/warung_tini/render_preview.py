"""Previews of the warung beside the reference house: blender --background assets/warung_tini/warung_tini.blend --python assets/warung_tini/render_preview.py"""

import math
import os

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
scene = bpy.context.scene
with bpy.data.libraries.load(os.path.join(HERE, "..", "rumah_desa", "rumah_desa.blend")) as (a, b):
    b.objects = list(a.objects)
house = [o for o in b.objects if o and o.type == "MESH" and not o.name.startswith("_REF")]
for o in house:
    scene.collection.objects.link(o)
bpy.context.view_layer.update()
world_of = {o: o.matrix_world.copy() for o in house}
for o in house:
    o.parent = None
    o.matrix_world = Matrix.Translation((34, 4, 0)) @ Matrix.Scale(1.1, 4) @ world_of[o]


def flat(c):
    mat = bpy.data.materials.new("flat")
    mat.use_nodes = True
    next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*[(k / 255) ** 2.2 for k in c], 1)
    return mat


def box(size, loc, mat):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    bpy.context.object.scale = size
    bpy.context.object.data.materials.append(mat)


box((600, 600, 0.2), (0, 0, -0.1), flat((126, 148, 84)))
box((600, 14, 0.2), (0, -24, -0.05), flat((150, 126, 96)))
blue = flat((74, 112, 168))
for px, py in ((3, -14.5), (-3, 0.8)):
    for s, dx, z in (((0.8, 0.8, 2.0), -0.45, 1.0), ((0.8, 0.8, 2.0), 0.45, 1.0), ((2.0, 1.0, 2.1), 0, 3.05), ((1.2, 1.2, 1.2), 0, 4.7)):
        box(s, (px + dx, py, z + (0.5 if py > -10 else 0)), blue)
world = bpy.data.worlds.new("sky")
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.45, 0.62, 0.85, 1)
scene.world = world
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.rotation_euler = 3.0, (math.radians(50), 0, math.radians(-30))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
try:
    scene.render.engine = "BLENDER_EEVEE"
except TypeError:
    scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.eevee.taa_render_samples = 16
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 1266, 585
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 88
cam.data.sensor_fit = "VERTICAL"
for name, eye, target, fov in (("depan", (6, -52, 10), (9, 0, 8), 45), ("dekat", (-1, -19, 6.5), (-4, 0, 5.2), 62), ("samping", (-40, -32, 14), (0, 0, 7), 42)):
    cam.location = eye
    cam.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    cam.data.angle = math.radians(fov)
    scene.render.filepath = os.path.join(HERE, "preview", name + ".jpg")
    bpy.ops.render.render(write_still=True)
