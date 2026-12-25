"""Build the walking chickens: the village set's chickens without legs, a foot per kind and one bone for every leg.

    blender --background --factory-startup --python assets/ayam_jalan/build_ayam_jalan.py

Writes src/shared/ChickenMesh.luau (the meshes as text, which the game builds itself), ayam_jalan.glb (the same, to import
by hand), parts.json (sizes and joints for src/shared/ChickenParts.luau) and preview.jpg. Shapes and UVs are
assets/village_set2's own, so src/client/World/ChickenBody can give the new meshes the texture of the old one.
1 unit = 1 stud. parts.json is in the game's frame: y up, front +Z, origin = centre of the base.
"""

import json
import math
import os

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
SET = os.path.join(HERE, "..", "village_set2", "build_village_set2.py")
CHICKS = ((-0.5, 0.12, -0.4), (0.45, -0.18, 0.55))  # x, y, turn of the two chicks in ayam_betina()
CHICK_HIP, CHICK_ANKLE = (0.09, 0.0, 0.14), 0.025
BONE = "ayam_tulang"
# as in ChickenWalk
STRIDE = {"ayam_jago": 0.8 / 1.33, "ayam_betina": 0.55 / 1.375, "anak_ayam": 0.16}
LONGER, RAISE = 1.18, 0.45

code = open(SET, encoding="utf-8").read().rstrip()
assert code.endswith("\nmain()")
code = code[: -len("main()")]
assert repr(CHICKS)[1:-1] in code


def load(source):
    space = {"__file__": os.path.abspath(SET), "__name__": "set"}
    exec(compile(source, SET, "exec"), space)
    return space


ORIGINAL = load(code)
chick_legs = """            t.beam((s * 0.09, 0, 0.14), (s * 0.09, -0.02, 0.02), 0.05, F_BEAK)
            t.beam((s * 0.09, -0.02, 0.025), (s * 0.09, -0.16, 0.025), 0.05, F_BEAK)
"""
assert code.count(chick_legs) == 1
S = load(code.replace(chick_legs, ""))
V, Mesh, BEAK = S["V"], S["Mesh"], S["F_BEAK"]


def highest(mesh):
    return max(p.z for p in mesh.v)


def grown(name, builder, index=0):
    """The body without legs, where its hips are, one foot with the ankle at its origin, ankle height, bone width."""
    seen = {}

    def note(m, x, y, top):
        seen.update(x=x, y=y, top=top, high=highest(m))

    S["legs"] = note
    body = S[builder]()[index][1]
    s = highest(body) / seen["high"]
    foot = Mesh()
    ORIGINAL["legs"](foot, 0, seen["y"], seen["top"])
    # legs() makes a pair of five beams each, the shin first: keep the toes of one
    v, f = len(foot.v) // 10, len(foot.f) // 10
    foot.v = foot.v[v : 5 * v]
    foot.f = [[i - v for i in face] for face in foot.f[f : 5 * f]]
    foot.uv, foot.mat = foot.uv[f : 5 * f], foot.mat[f : 5 * f]
    ankle = V(0, seen["y"] - 0.05, 0.06)
    foot.v = [(p - ankle) * s for p in foot.v]
    hips = [((side * seen["x"] * s, (seen["y"] + 0.05) * s, seen["top"] * s), 0.0, side) for side in (-1, 1)]
    return name, body, foot, hips, ankle.z * s, 0.09 * s


def chicks():
    S["legs"] = lambda *_: None
    body, whole = S["ayam_betina"]()[1][1], ORIGINAL["ayam_betina"]()[1][1]
    drop = highest(whole) - highest(body)  # each was set down on its own lowest point
    body.v = [p + V(0, 0, drop) for p in body.v]
    foot = Mesh()
    x, _, z = CHICK_HIP
    foot.beam((0, 0.02, 0), (0, -0.14, 0), 0.05, BEAK)
    hips = []
    for cx, cy, a in CHICKS:
        for side in (-1, 1):
            hx = side * x
            hips.append(((hx * math.cos(a) + cx, hx * math.sin(a) + cy, z), a, side))
    return "anak_ayam", body, foot, hips, CHICK_ANKLE, 0.05


def game(p):
    return [round(c, 4) for c in (p[0], p[2], -p[1])]


def box(mesh):
    lo = V(*(min(p[i] for p in mesh.v) for i in range(3)))
    hi = V(*(max(p[i] for p in mesh.v) for i in range(3)))
    size = hi - lo
    return {"size": [round(c, 4) for c in (size.x, size.z, size.y)], "centre": game((lo + hi) / 2)}


def as_text(mesh):
    """Positions from the middle of the box in 1/10000 stud, UVs (v down) in 1/10000, and corners as position, UV pairs."""
    lo, hi = (V(*(pick(p[i] for p in mesh.v) for i in range(3))) for pick in (min, max))
    points, uvs, corners = {}, {}, []
    for face, uv in zip(mesh.f, mesh.uv):
        for k in range(1, len(face) - 1):
            for c in (0, k, k + 1):
                p = tuple(round(a * 10000) for a in game(mesh.v[face[c]] - (lo + hi) / 2))
                t = (round(uv[c][0] * 10000), round((1 - uv[c][1]) * 10000))
                corners += [points.setdefault(p, len(points) + 1), uvs.setdefault(t, len(uvs) + 1)]
    return [" ".join(str(n) for row in rows for n in row) for rows in (points, uvs, [corners])]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    mat = bpy.data.materials.new("alam")
    mat.use_nodes = True
    mat.use_backface_culling = True
    bone = Mesh()
    bone.beam((0, 0, 0.5), (0, 0, -0.5), 1, BEAK)
    parts, objects, meshes = {}, {}, {BONE: bone}
    for name, body, foot, hips, ankle, width in (grown("ayam_jago", "ayam_jago"), grown("ayam_betina", "ayam_betina"), chicks()):
        meshes[name + "_badan"], meshes[name + "_telapak"] = body, foot
        parts[name] = {"badan": box(body), "telapak": box(foot), "mata_kaki": round(ankle, 4), "tulang": round(width, 4),
                       "pinggul": [{"at": game(at), "yaw": round(yaw, 4), "side": side} for at, yaw, side in hips]}
        low = ankle + min(p.z for p in foot.v)
        print(name, "tris", body.tris(), foot.tris(), "sole at", round(low, 4))
        assert abs(low) < 0.02
    for name, mesh in meshes.items():
        objects[name] = S["make_object"](name, mesh, [mat, mat], scene.collection)
    with open(os.path.join(HERE, "parts.json"), "w") as f:
        json.dump(parts, f, indent=1)
    with open(os.path.join(HERE, "..", "..", "src", "shared", "ChickenMesh.luau"), "w", newline="\n") as f:
        f.write("--!strict\n-- Written by assets/ayam_jalan/build_ayam_jalan.py: do not edit. The pieces of the walking chickens, each\n"
                "-- around the middle of its own box, front +Z. points: x y z and uvs: u v, in 1/10000. corners: point, uv; three to a\n"
                "-- triangle, counted from 1.\n\nreturn {\n")
        for name, mesh in meshes.items():
            points, uvs, corners = as_text(mesh)
            f.write(f'\t{name} = {{\n\t\tpoints = "{points}",\n\t\tuvs = "{uvs}",\n\t\tcorners = "{corners}",\n\t}},\n')
        f.write("} :: { [string]: { points: string, uvs: string, corners: string } }\n")
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "ayam_jalan.glb"), export_format="GLB",
                              export_cameras=False, export_lights=False)
    preview(scene, mat, parts, objects)


def leg_pose(phase, side, hip, ankle, stride):
    """ChickenWalk.leg: foot ahead and up, its droop, and the turn of the upper and lower bone."""
    t = (phase / math.tau + (0.5 if side > 0 else 0)) % 1
    if t < 0.5:
        ahead, up, droop = stride * (0.5 - 2 * t), 0, 0
    else:
        q = 2 * t - 1
        ahead = stride * (-0.5 * math.cos(math.pi * q))
        up, droop = math.sin(math.pi * q) * RAISE * hip, math.sin(math.pi * q) * (1 - q) * 1.4
    tall = hip - ankle
    bone = tall * LONGER / 2
    down = tall - up
    far = min(math.hypot(ahead, down), 2 * bone)
    aim, bend = math.atan2(ahead, down), math.acos(far / (2 * bone))
    return ahead, up, droop, aim - bend, aim + bend, bone


def preview(scene, mat, parts, objects):
    """Five moments of one stride per kind, from the side, then standing."""
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    image = nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(os.path.join(HERE, "..", "village_set2", "textures", "alam.png"))
    links.new(image.outputs[0], next(n for n in nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    for ob in objects.values():
        ob.hide_render = True

    def show(ob, matrix):
        copy = ob.copy()
        copy.hide_render = False
        copy.matrix_world = matrix
        scene.collection.objects.link(copy)

    for row, name in enumerate(parts):
        data = parts[name]
        big = 2.4 if name == "anak_ayam" else 1
        for column in range(6):
            stand = (Matrix.Translation((column * 2.7, -row * 0.01, (2 - row) * 2.7))
                     @ Matrix.Rotation(math.radians(-68), 4, "Z") @ Matrix.Scale(big, 4))
            show(objects[name + "_badan"], stand)
            for h in data["pinggul"]:
                x, y, z = h["at"]
                stride = STRIDE[name] if column < 5 else 0
                phase = column * math.pi / 5 if column < 5 else 0
                ahead, up, droop, upper, lower, bone = leg_pose(phase, h["side"], y, data["mata_kaki"], stride)
                if column == 5:
                    up = droop = 0
                hip = stand @ Matrix.Translation((x, -z, y)) @ Matrix.Rotation(h["yaw"], 4, "Z")
                joint = Vector((0, -math.sin(upper) * bone, -math.cos(upper) * bone))
                width = data["tulang"]
                for start, turn in ((Vector((0, 0, 0)), upper), (joint, lower)):
                    middle = start + Vector((0, -math.sin(turn), -math.cos(turn))) * bone / 2
                    show(objects[BONE], hip @ Matrix.Translation(middle) @ Matrix.Rotation(-turn, 4, "X")
                         @ Matrix.Diagonal((width, width, bone + width * 0.6, 1)))
                show(objects[name + "_telapak"], hip @ Matrix.Translation((0, -ahead, data["mata_kaki"] + up - y))
                     @ Matrix.Rotation(droop, 4, "X"))
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    scene.collection.objects.link(camera)
    camera.location = (6.7, -30, 5.5)
    camera.rotation_euler = (Vector((6.7, 0, 3.7)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 17
    scene.world = bpy.data.worlds.new("w")
    scene.camera = camera
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.view_settings.view_transform = "Standard"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.light = "STUDIO"
    scene.render.resolution_x, scene.render.resolution_y = 1700, 900
    scene.render.image_settings.file_format = "JPEG"
    scene.render.filepath = os.path.join(HERE, "preview.jpg")
    bpy.ops.render.render(write_still=True)


main()
