"""Build the rideable becak: the village set 3 becak without its pedals and chainring, with a lower saddle.

    blender --background --factory-startup --python assets/becak_kayuh/build_becak_kayuh.py

Writes becak_kayuh.glb and preview.jpg. Mesh, UVs and outer size are the village becak's own (assets/village_set3), so
src/server/Vehicle/MotorPedals can put it in the parked one's place and give it the parked one's texture. The crank
that turns is made of parts there. Keep CRANK and SADDLE equal to `pedals` and `body` in src/shared/Config/Motor.luau.
"""

import math
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
SET3 = os.path.join(HERE, "..", "village_set3", "build_village_set3.py")
CRANK = (1.2, 2.2)  # studs behind the middle, studs above the ground
SADDLE = 3.3  # where the rider sits

code = open(SET3, encoding="utf-8").read().rstrip()
assert code.endswith("\nmain()")
code = code[: -len("main()")]


def swap(old, new):
    global code
    assert code.count(old) == 1, old
    code = code.replace(old, new)


swap("    m.box(-0.45, 0.45, 1.2, 2.3, 3.5, 3.85, RUBBER, top=0.75)\n",
     f"    m.box(-0.45, 0.45, 1.2, 2.3, {SADDLE - 0.1}, {SADDLE + 0.25}, RUBBER, top=0.75)\n")
start = code.index("    wheel(m, (0.35, 1.05, 1.3), 0.45, 8, 3, 0.08)\n")
end = code.index("    top = max(p.z for p in m.v)\n", start)
code = code[:start] + f"""    for up, hub in ((0.34, 0.16), (-0.34, -0.16)):  # the chain, from the crank to the back wheel
        m.beam((0.3, {CRANK[0]}, {CRANK[1]} + up), (0.3, 2.85, 1.2 + hub), 0.07, RUBBER)
""" + code[end:]

S3 = {"__file__": os.path.abspath(SET3), "__name__": "set3"}
exec(compile(code, SET3, "exec"), S3)


def bounds(mesh):
    return [(min(p[i] for p in mesh.v), max(p[i] for p in mesh.v)) for i in range(3)]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    old = {"__file__": os.path.abspath(SET3), "__name__": "set3"}
    source = open(SET3, encoding="utf-8").read().rstrip()[: -len("main()")]
    exec(compile(source, SET3, "exec"), old)
    mesh = S3["becak_mesh"]()
    before, after = bounds(old["becak_mesh"]()), bounds(mesh)
    assert all(abs(a - b) < 1e-4 for x, y in zip(before, after) for a, b in zip(x, y)), (before, after)
    print("BOUNDS", after, "TRIS", mesh.tris())

    mat = bpy.data.materials.new("desa3")
    mat.use_nodes = True
    S3["make_object"]("becak_kayuh", mesh, [mat], bpy.context.scene.collection)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "becak_kayuh.glb"), export_format="GLB",
                              export_cameras=False, export_lights=False)

    # preview, with the crank drawn where the game puts it
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    image = nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(os.path.join(HERE, "..", "village_set3", "textures", "desa3.png"))
    links.new(image.outputs[0], next(n for n in nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    dark = bpy.data.materials.new("crank")
    dark.diffuse_color = (0.02, 0.02, 0.025, 1)
    y, z = CRANK
    for size, at in (((1.0, 0.16, 0.16), (0, y, z)), ((0.1, 0.12, 0.35), (0.47, y, z + 0.17)),
                     ((0.1, 0.12, 0.35), (-0.47, y, z - 0.17)), ((0.6, 0.42, 0.16), (0.75, y, z + 0.35)),
                     ((0.6, 0.42, 0.16), (-0.75, y, z - 0.35))):
        bpy.ops.mesh.primitive_cube_add(size=1, location=at)
        bpy.context.object.scale = size
        bpy.context.object.data.materials.append(dark)
    from mathutils import Vector
    scene = bpy.context.scene
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    scene.collection.objects.link(camera)
    camera.location = (10, 5.5, 4.2)
    camera.rotation_euler = (Vector((0, 0.3, 2.6)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 3, (math.radians(40), math.radians(35), 0)
    scene.collection.objects.link(sun)
    scene.world = bpy.data.worlds.new("w")
    scene.camera = camera
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.light = "STUDIO"
    scene.render.resolution_x, scene.render.resolution_y = 1000, 700
    scene.render.image_settings.file_format = "JPEG"
    scene.render.filepath = os.path.join(HERE, "preview.jpg")
    bpy.ops.render.render(write_still=True)


main()
