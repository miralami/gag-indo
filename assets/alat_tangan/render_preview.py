"""The tools held by a tall and a short block figure:
blender --background assets/alat_tangan/alat_tangan.blend --python assets/alat_tangan/render_preview.py"""

import math
import os

import bpy
from mathutils import Matrix, Vector

scene = bpy.context.scene
source = {o.name: o for o in bpy.data.objects if o.type == "MESH"}


def flat(c):
    mat = bpy.data.materials.new("flat")
    mat.use_nodes = True
    next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (*[(k / 255) ** 2.2 for k in c], 1)
    return mat


SHIRT, SKIN, PANTS = flat((74, 112, 168)), flat((206, 160, 120)), flat((64, 66, 80))


def box(size, loc, mat, frame=Matrix()):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.matrix_world = frame @ Matrix.Translation(loc) @ Matrix.Diagonal((*size, 1))
    o.data.materials.append(mat)


def place(name, matrix):
    o = source[name].copy()
    scene.collection.objects.link(o)
    o.matrix_world = matrix


def figure(x, y, tool, height=5.3, both=False, sack=False):
    """Faces +Y in its own frame, turned three quarters to the camera."""
    k = height / 5.3
    f = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(-115), 4, "Z")
    s = f @ Matrix.Scale(k, 4)
    for dx in (-0.45, 0.45):
        box((0.8, 0.8, 2.0), (dx, 0, 1.0), PANTS, s)
    box((1.9, 0.95, 2.05), (0, 0, 3.03), SHIRT, s)
    box((1.15, 1.15, 1.15), (0, 0, 4.68), SKIN, s)
    arm_z = 2.9 / k if both else 3.6
    for dx in (-1, 1):
        if dx > 0 or both:
            box((0.6, 1.9, 0.6), (dx * 0.95 if both else 1.27, 0.6, arm_z), SKIN, s)
        else:
            box((0.6, 0.6, 1.9), (-1.27, 0, 3.05), SKIN, s)
    if both:
        place(tool, f @ Matrix.Translation((0, 1.4 * k, 0)))
        place("traktor_roda", f @ Matrix.Translation((0, 1.4 * k + 3.6, 1.25)))
    elif sack:
        place(tool, s @ Matrix.Translation((1.25, 0, 4.05)))
    else:
        place(tool, s @ Matrix.Translation((1.27, 1.4, arm_z)) @ Matrix.Scale(1 / k, 4))


for i, (tool, h) in enumerate((("cangkul_bambu", 5.3), ("cangkul_baja", 6.2), ("sabit", 5.3), ("gembor", 4.3), ("karung_pikul", 5.3))):
    figure(-15 + i * 5.2, 0, tool, h, sack=tool == "karung_pikul")
figure(9.6, 0, "traktor_tangan", 5.3, both=True)
for o in source.values():
    o.hide_render = True
box((400, 400, 0.2), (0, 0, -0.1), flat((126, 104, 78)))
world = bpy.data.worlds.new("sky")
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (0.45, 0.62, 0.85, 1)
scene.world = world
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.rotation_euler = 3.0, (math.radians(45), 0, math.radians(-30))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scene.collection.objects.link(cam)
scene.camera = cam
cam.location = (0.5, -30, 7)
cam.rotation_euler = (Vector((0.5, 0, 3.2)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.angle = math.radians(62)
try:
    scene.render.engine = "BLENDER_EEVEE"
except TypeError:
    scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.eevee.taa_render_samples = 16
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 1600, 520
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 88
scene.render.filepath = os.path.join(os.path.dirname(os.path.abspath(__file__)), "preview", "alat.jpg")
bpy.ops.render.render(write_still=True)
