"""Render the built vehicles to preview/<name>_<view>.jpg, wheels in place.

    blender --background --factory-startup --python assets/kendaraan/render_preview.py -- [angkot] [motor] [pikap]
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
VIEWS = {"depan": (1.0, -1.5, 0.45), "kiri": (1, 0, 0.05), "kanan": (-1, 0.0, 0.05), "belakang": (-1.0, 1.5, 0.5), "muka": (0, -1, 0.08)}

for name in sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else ["angkot", "motor"]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, name + ".glb"))
    sc = bpy.context.scene
    if name != "motor":
        w = next(o for o in bpy.data.objects if o.name.startswith(name + "_roda"))
        for x, y in ((3.05, -5.2), (3.05, 4.75), (-3.05, -5.2), (-3.05, 4.75)):
            c = w.copy()
            sc.collection.objects.link(c)
            c.matrix_world = Matrix.Translation((x, y, 1.42)) @ Matrix.Rotation(0 if x > 0 else math.pi, 4, "Z") @ w.matrix_world
        bpy.data.objects.remove(w)
    bpy.ops.mesh.primitive_plane_add(size=200)
    g = bpy.data.materials.new("g")
    g.use_nodes = True
    g.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (0.3, 0.33, 0.3, 1)
    bpy.context.object.data.materials.append(g)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle = 3.2, 0.05
    sun.rotation_euler = (math.radians(48), 0, math.radians(35))
    sc.collection.objects.link(sun)
    pane = next((o for o in bpy.data.objects if o.name.startswith(name + "_kaca")), None)
    if pane:  # as Studio shows it
        m = pane.data.materials[0]
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value, b.inputs["Alpha"].default_value, b.inputs["Roughness"].default_value = (0.7, 0.87, 0.93, 1), 0.22, 0.05
        m.surface_render_method = "BLENDED"
    sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (0.6, 0.75, 1, 1), 0.9
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    cam.data.lens = 60
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [e.identifier for e in sc.render.bl_rna.properties["engine"].enum_items] else sc.render.engine
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 1000, 700
    sc.render.image_settings.file_format = "JPEG"
    size, mid = (18, 4.4) if name != "motor" else (8.2, 2.5)
    if name == "angkot":  # the inside, from the last bench and from the dashboard
        for view, at, to, lens in (("dalam", (0.3, 7.2, 6.6), (-0.3, -4, 4.6), 20), ("sopir", (1.6, -6.0, 6.4), (-1.2, 3, 4.6), 20)):
            cam.location, cam.data.lens = at, lens
            cam.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
            sc.render.filepath = os.path.join(HERE, "preview", f"{name}_{view}.jpg")
            bpy.ops.render.render(write_still=True)
        cam.data.lens = 60
    for view, d in VIEWS.items():
        d = Vector(d).normalized()
        cam.location = Vector((0, 0, mid)) + d * size * 1.95
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(HERE, "preview", f"{name}_{view}.jpg")
        bpy.ops.render.render(write_still=True)
