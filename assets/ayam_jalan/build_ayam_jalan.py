"""Build the walking chickens: the village set's chickens with the legs as a mesh of their own.

    blender --background --factory-startup --python assets/ayam_jalan/build_ayam_jalan.py

Writes ayam_jalan.glb, parts.json (sizes and hinges for src/shared/ChickenParts.luau) and preview.jpg. Shapes and UVs are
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
CHICK_HIP = (0.09, 0.0, 0.14)
SWING = 0.6  # radians, as in ChickenWalk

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
    """The body without legs, where its hips are, and one leg with the hip at its origin."""
    seen = {}

    def note(m, x, y, top):
        seen.update(x=x, y=y, top=top, high=highest(m))

    S["legs"] = note
    body = S[builder]()[index][1]
    s = highest(body) / seen["high"]
    leg = Mesh()
    ORIGINAL["legs"](leg, 0, seen["y"], seen["top"])
    # legs() makes the pair; at x = 0 both lie on top of each other, so keep the first half
    half_v, half_f = len(leg.v) // 2, len(leg.f) // 2
    leg.v, leg.f, leg.uv, leg.mat = leg.v[:half_v], leg.f[:half_f], leg.uv[:half_f], leg.mat[:half_f]
    hip = V(0, seen["y"] + 0.05, seen["top"])
    leg.v = [(p - hip) * s for p in leg.v]
    hips = [((side * seen["x"] * s, hip.y * s, hip.z * s), 0.0, side) for side in (-1, 1)]
    return name, body, leg, hips


def chicks():
    S["legs"] = lambda *_: None
    body, whole = S["ayam_betina"]()[1][1], ORIGINAL["ayam_betina"]()[1][1]
    drop = highest(whole) - highest(body)  # each was set down on its own lowest point
    body.v = [p + V(0, 0, drop) for p in body.v]
    leg = Mesh()
    x, y, z = CHICK_HIP
    leg.beam((0, 0, 0), (0, -0.02, 0.02 - z), 0.05, BEAK)
    leg.beam((0, -0.02, 0.025 - z), (0, -0.16, 0.025 - z), 0.05, BEAK)
    foot = min(p.z for p in leg.v)
    hips = []
    for cx, cy, a in CHICKS:
        for side in (-1, 1):
            hx = side * x
            hips.append(((hx * math.cos(a) + cx, hx * math.sin(a) + cy, -foot), a, side))
    return "anak_ayam", body, leg, hips


def game(p):
    return [round(c, 4) for c in (p[0], p[2], -p[1])]


def box(mesh):
    lo = V(*(min(p[i] for p in mesh.v) for i in range(3)))
    hi = V(*(max(p[i] for p in mesh.v) for i in range(3)))
    size = hi - lo
    return {"size": [round(c, 4) for c in (size.x, size.z, size.y)], "centre": game((lo + hi) / 2)}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    mat = bpy.data.materials.new("alam")
    mat.use_nodes = True
    mat.use_backface_culling = True
    parts, objects = {}, {}
    for name, body, leg, hips in (grown("ayam_jago", "ayam_jago"), grown("ayam_betina", "ayam_betina"), chicks()):
        objects[name] = [S["make_object"](f"{name}_{part}", mesh, [mat, mat], scene.collection)
                         for part, mesh in (("badan", body), ("kaki", leg))]
        parts[name] = {"badan": box(body), "kaki": box(leg),
                       "pinggul": [{"at": game(at), "yaw": round(yaw, 4), "side": side} for at, yaw, side in hips]}
        whole = next(m for n, m in ORIGINAL[name if name != "anak_ayam" else "ayam_betina"]() if n == name)
        was, now = box(whole), min(at[2] for at, _, _ in hips) + min(p.z for p in leg.v)
        print(name, "tris", body.tris(), leg.tris(), "of", whole.tris(), "foot at", round(now, 4),
              "was", round(min(p.z for p in whole.v), 4), "old size", was["size"])
        assert abs(now - min(p.z for p in whole.v)) < 0.02
        assert body.tris() + len(hips) * leg.tris() == whole.tris()
    with open(os.path.join(HERE, "parts.json"), "w") as f:
        json.dump(parts, f, indent=1)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "ayam_jalan.glb"), export_format="GLB",
                              export_cameras=False, export_lights=False)
    preview(scene, mat, parts, objects)


def preview(scene, mat, parts, objects):
    """Four moments of one stride per kind, posed the way ChickenWalk does it; the last column pecks."""
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    image = nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(os.path.join(HERE, "..", "village_set2", "textures", "alam.png"))
    links.new(image.outputs[0], next(n for n in nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"])
    for row, name in enumerate(parts):
        body, leg = objects[name]
        body.hide_render = leg.hide_render = True
        hips = parts[name]["pinggul"]
        high = hips[0]["at"][1]
        back = sum(-h["at"][2] for h in hips) / len(hips)
        for column in range(5):
            p = column * math.pi / 2
            walk = column < 4
            stand = Matrix.Translation((column * 2.6, row * 4, 0)) @ Matrix.Rotation(math.radians(-50), 4, "Z")
            swing = SWING * math.sin(p) if walk else 0
            tilt = 0 if walk else (0.2 if name == "anak_ayam" else 0.6)
            hip = Matrix.Translation((0, back, high))
            sink = Matrix.Translation((0, 0, high * (math.cos(swing) - 1)))
            copy = body.copy()
            copy.hide_render = False
            copy.matrix_world = stand @ sink @ hip @ Matrix.Rotation(tilt, 4, "X") @ hip.inverted()
            scene.collection.objects.link(copy)
            for h in hips:
                x, y, z = h["at"]
                lifted = max(0, h["side"] * math.cos(p)) * 0.25 * high if walk else 0
                copy = leg.copy()
                copy.hide_render = False
                copy.matrix_world = (stand @ sink @ Matrix.Translation((x, -z, y + lifted))
                                     @ Matrix.Rotation(h["yaw"], 4, "Z") @ Matrix.Rotation(-h["side"] * swing, 4, "X"))
                scene.collection.objects.link(copy)
    bpy.ops.mesh.primitive_plane_add(size=60, location=(5, 4, 0))
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    scene.collection.objects.link(camera)
    camera.location = (4.6, -18, 10)
    camera.rotation_euler = (Vector((4.6, 3.4, 0.9)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 48
    scene.world = bpy.data.worlds.new("w")
    scene.camera = camera
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.view_settings.view_transform = "Standard"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.light = "STUDIO"
    scene.render.resolution_x, scene.render.resolution_y = 1500, 1000
    scene.render.image_settings.file_format = "JPEG"
    scene.render.filepath = os.path.join(HERE, "preview.jpg")
    bpy.ops.render.render(write_still=True)


main()
