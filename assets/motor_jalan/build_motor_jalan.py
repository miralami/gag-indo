"""Build the rideable motorbike: the village set's motor_bebek without its side stand.

    blender --background --factory-startup --python assets/motor_jalan/build_motor_jalan.py

Writes motor_jalan.glb and preview.jpg, and prints where the stand's hinge and foot are for `stand` in
src/shared/Config/Motor.luau. Mesh, UVs and outer size are motor_bebek's own (assets/village_set), so
src/server/Vehicle/MotorMesh can put it in the parked one's place and give it the parked one's texture. The stand that
folds is made of parts (src/server/Vehicle/MotorStand).
"""

import math
import os

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
SET = os.path.join(HERE, "..", "village_set", "build_village_set.py")
HINGE, FOOT = (0.35, 0.5, 0.8), (0.9, 0.9, 0.05)  # the side stand in motorbike(), before it is fitted

code = open(SET, encoding="utf-8").read().rstrip()
assert code.endswith("\nmain()")
code = code[: -len("main()")]


def swap(old, new):
    global code
    assert code.count(old) == 1, old
    code = code.replace(old, new)


stand = f"    beam(m, {HINGE}, {FOOT}, 0.13, VINYL)  # side stand\n"
swap(stand, "    m.cut = [len(m.v), len(m.f)]\n" + stand + "    m.cut += [len(m.v), len(m.f)]\n")
swap("        p.z -= low\n    return [m]\n\n\ndef angkot", "        p.z -= low\n    m.fit = (mid, s, low)\n    return [m]\n\n\ndef angkot")
S = {"__file__": os.path.abspath(SET), "__name__": "set"}
exec(compile(code, SET, "exec"), S)


def bounds(points):
    return [(min(p[i] for p in points), max(p[i] for p in points)) for i in range(3)]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = S["motorbike"]()[0]
    before = bounds(m.v)
    v0, f0, v1, f1 = m.cut
    m.v = m.v[:v0] + m.v[v1:]
    m.f = [tuple(i - (v1 - v0) if i >= v1 else i for i in f) for f in m.f[:f0] + m.f[f1:]]
    m.uv, m.smooth = m.uv[:f0] + m.uv[f1:], m.smooth[:f0] + m.smooth[f1:]
    after = bounds(m.v)
    print("BOUNDS", before, after, "TRIS", m.tris())
    # the stand reached 0.023 studs below the tyres: too little to see when the game fits this mesh to the old size
    assert all(abs(a - b) < 0.03 for x, y in zip(before, after) for a, b in zip(x, y))
    mid, s, low = m.fit
    for name, (x, y, z) in (("HINGE", HINGE), ("FOOT", FOOT)):
        print(name, "x up ahead", [round(c, 3) for c in (x * s, z * s - low, -(y - mid) * s)])

    mat = bpy.data.materials.new("built")
    mat.use_nodes = True
    me = bpy.data.meshes.new("motor_jalan")
    me.from_pydata(m.v, [], m.f)
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", [c for f in m.uv for uv in f for c in uv])
    me.polygons.foreach_set("use_smooth", m.smooth)
    me.materials.append(mat)
    me.update()
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("motor_jalan", me))
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "motor_jalan.glb"), export_format="GLB",
                              export_cameras=False, export_lights=False)

    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    image = nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(os.path.join(HERE, "..", "village_set", "textures", "built.png"))
    links.new(image.outputs[0], next(n for n in nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    # the stand, down and folded, with the numbers of Config/Motor
    hinge = Vector((HINGE[0] * s, (HINGE[1] - mid) * s, HINGE[2] * s - low))
    for direction, colour in (((0.55, 0.4, -0.75), (0.02, 0.02, 0.02, 1)), ((0.17, 1, -0.02), (0.9, 0.2, 0.9, 1))):
        way = Vector(direction).normalized()
        bpy.ops.mesh.primitive_cube_add(size=1, location=hinge + way * 0.5 * s)
        rod = bpy.context.object
        rod.scale = (0.13, 0.13, s)
        rod.rotation_euler = way.to_track_quat("Z", "Y").to_euler()
        tint = bpy.data.materials.new("rod")
        tint.diffuse_color = colour
        rod.data.materials.append(tint)
    scene = bpy.context.scene
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    scene.collection.objects.link(camera)
    camera.location = (8, 5, 3)
    camera.rotation_euler = (Vector((0, 0.4, 1.9)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    scene.world = bpy.data.worlds.new("w")
    scene.camera = camera
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.view_settings.view_transform = "Standard"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.light = "STUDIO"
    scene.render.resolution_x, scene.render.resolution_y = 1000, 700
    scene.render.image_settings.file_format = "JPEG"
    scene.render.filepath = os.path.join(HERE, "preview.jpg")
    bpy.ops.render.render(write_still=True)


main()
