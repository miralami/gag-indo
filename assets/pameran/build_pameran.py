"""One GLB with every new model laid out side by side, so a tester imports a single file.

    blender --background --factory-startup --python assets/pameran/build_pameran.py

Writes pameran.glb and preview.jpg, and fills the CENTRES and GRIPS tables of pasang.luau. Test branch only: not for the game.
"""

import math
import os
import re

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
MX = -40
AT = {  # name: x, y, z, yaw in degrees
    "lapak_sayur": (MX - 13.5, -25, 0, 90), "lapak_bumbu": (MX - 13.5, -14, 0, 90), "lapak_ikan": (MX - 13.5, -3, 0, 90),
    "lapak_daging": (MX - 13.5, 8, 0, 90), "lapak_kelontong": (MX + 13.5, -25, 0, -90), "lapak_baju": (MX + 13.5, -14, 0, -90),
    "lapak_bibit": (MX + 13.5, -3, 0, -90), "meja_timbang": (MX, 18, 0, 0), "lantai_semen": (MX, -14, 0.02, 0),
    "terpal_lorong": (MX, -14, 0, 0), "lampu_gantung": (MX, -3, 0, 0),
    "warung_tini": (12, 14, 0, 0),
    "pohon_kamboja": (39, 18, 0, 0), "pohon_kamboja_2": (55, 18, 0, 0), "rumpun_semak": (37, 2, 0, 0), "semak_a": (47, 2, 0, 0),
    "semak_b": (56, 2, 0, 0),
    "cangkul_bambu": (-8, -24, 1.7, 90), "cangkul_baja": (-3, -24, 1.7, 90), "sabit": (2, -24, 1.7, 90), "gembor": (6, -24, 1.7, 90),
    "karung_pikul": (13, -24, 0.2, 90), "traktor_tangan": (30, -24, 0, 90), "traktor_roda": (30 - 3.6, -24, 1.25, 90),
}
FILES = ("pasar_dalam", "warung_tini", "alam_desa", "alat_tangan", "crops")
HELD = ("cangkul_bambu", "cangkul_baja", "sabit", "gembor")

bpy.ops.wm.read_factory_settings(use_empty=True)
crops = []
for name in FILES:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "..", name, name + ".glb"))
    new = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    if name == "crops":
        crops = sorted(o.name for o in new)
for i, name in enumerate(crops):
    AT[name] = (72 + 9 * (i % 4), 24 - 9 * (i // 4), 0, 0)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
assert {o.name for o in meshes} == set(AT), {o.name for o in meshes} ^ set(AT)
centres = {}
for o in meshes:
    x, y, z, yaw = AT[o.name]
    o.parent = None
    o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
    o.data.transform(o.matrix_world)  # bake: every mesh sits at the origin, already in its place
    o.matrix_world = Matrix()
    lo, hi = (Vector(f(v.co[i] for v in o.data.vertices) for i in range(3)) for f in (min, max))
    c = (lo + hi) / 2
    centres[o.name] = (c.x, c.z, -c.y)
bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "pameran.glb"), export_format="GLB", export_cameras=False, export_lights=False)

path = os.path.join(HERE, "pasang.luau")
text = open(path, encoding="utf-8").read()
rows = "".join(f"\t{n} = Vector3.new({c[0]:.3f}, {c[1]:.3f}, {c[2]:.3f}),\n" for n, c in sorted(centres.items()))
text = re.sub(r"local CENTRES = \{\n.*?\n?\}\n", lambda _: "local CENTRES = {\n" + rows + "}\n", text, count=1, flags=re.S)
rows = "".join(f"\t{n} = Vector3.new({AT[n][0]}, {AT[n][2]}, {-AT[n][1]}),\n" for n in HELD)
text = re.sub(r"local GRIPS = \{\n.*?\n?\}\n", lambda _: "local GRIPS = {\n" + rows + "}\n", text, count=1, flags=re.S)
open(path, "w", encoding="utf-8", newline="\n").write(text)

scene = bpy.context.scene
bpy.ops.mesh.primitive_cube_add(size=1, location=(25, 0, -0.55))
ground = bpy.context.object
ground.scale = (176, 96, 1)
mat = bpy.data.materials.new("ground")
mat.use_nodes = True
next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.16, 0.28, 0.08, 1)
ground.data.materials.append(mat)
world = bpy.data.worlds.new("sky")
world.use_nodes = True
next(n for n in world.node_tree.nodes if n.type == "BACKGROUND").inputs["Color"].default_value = (0.45, 0.62, 0.85, 1)
scene.world = world
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.rotation_euler = 3.0, (math.radians(45), 0, math.radians(-30))
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
for o in (sun, cam):
    scene.collection.objects.link(o)
scene.camera = cam
cam.location = (22, -92, 50)
cam.rotation_euler = (Vector((22, -4, 0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.angle = math.radians(78)
cam.data.clip_end = 1000
scene.view_settings.view_transform = "Standard"
scene.eevee.taa_render_samples = 16
scene.render.resolution_x, scene.render.resolution_y = 1500, 700
scene.render.image_settings.file_format = "JPEG"
scene.render.filepath = os.path.join(HERE, "preview.jpg")
bpy.ops.render.render(write_still=True)
print("PAMERAN", len(centres), "meshes")
