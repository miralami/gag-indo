"""Asphalt ribbons for map v2, made from a village plan (own work); since 2026-12-24 that is village_plan_d.luau.

    lune run tools/studio/plan_json.luau tools/studio/village_plan_d.luau > <tmp>/plan.json
    blender --background --factory-startup --python assets/village_roads/build_roads.py -- <tmp>/plan.json

1 unit = 1 stud. Roblox (x, y, z) is written as Blender (x, -z, y). The origin of every chunk is the world origin.
"""
import json, math, os, sys
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
plan = json.load(open(sys.argv[sys.argv.index("--") + 1], encoding="utf-8"))
KERB_W, KERB_H, LOW, CROWN = 0.9, 0.34, 0.12, 0.2
GROUND = 0.5
REPEAT = 24.0      # studs of road per texture repeat
CHUNK = 150.0      # studs of road per mesh


def texture(path):
    rng = np.random.default_rng(7)
    w, h = 512, 512
    img = np.zeros((h, w, 3), np.float32)
    noise = rng.normal(0, 1, (h, w))
    big = np.zeros((h, w))
    for s, a in ((4, .5), (16, .8), (64, 1.0)):
        g = rng.normal(0, 1, (h // s + 1, w // s + 1))
        g[-1], g[:, -1] = g[0], g[:, 0]
        ys, xs = np.linspace(0, h // s, h, endpoint=False), np.linspace(0, w // s, w, endpoint=False)
        y0, x0 = ys.astype(int), xs.astype(int)
        fy, fx = (ys - y0)[:, None], (xs - x0)[None]
        fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
        big += a * ((g[y0][:, x0] * (1 - fx) + g[y0][:, x0 + 1] * fx) * (1 - fy)
                    + (g[y0 + 1][:, x0] * (1 - fx) + g[y0 + 1][:, x0 + 1] * fx) * fy)
    base = np.array([104, 104, 108], np.float32)
    img[:] = base + (noise * 7 + big * 5)[..., None]
    u = (np.arange(w) + .5) / w
    # worn wheel tracks and dusty edges, seen from the asphalt part of the strip (u 0.06 .. 0.94)
    for c in (.27, .73):
        img -= (np.exp(-((u - c) / .07) ** 2) * 9)[None, :, None]
    dust = np.clip((np.abs(u - .5) - .33) / .11, 0, 1)[None, :, None]
    img = img * (1 - dust * .55) + np.array([152, 122, 88], np.float32) * dust * .55
    # dashed centre line, half of each repeat
    v = (np.arange(h) + .5) / h
    line = (np.abs(u - .5) < .012)[None, :] & (np.abs(v - .5) < .26)[:, None] & (noise > -1.1)
    img[line] = np.array([226, 222, 206]) + rng.normal(0, 6, (int(line.sum()), 1))
    # kerb: painted black and white blocks, chipped
    kerb = (u < .055) | (u > .945)
    white = (np.floor(v * 8).astype(int) % 2 == 0)[:, None]
    k = np.where(white, 218.0, 62.0) + noise * 9 + big * 5
    img[:, kerb] = np.stack([k, k * .985, k * .95], -1)[:, kerb]
    img = np.clip(img, 0, 255) / 255
    im = bpy.data.images.new("roads_aspal", w, h)
    px = np.ones((h, w, 4), np.float32)
    px[..., :3] = img
    im.pixels.foreach_set(px.ravel())
    im.filepath_raw, im.file_format = path, "PNG"
    im.save()
    return im


def seg_dist(p, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    n = dx * dx + dz * dz
    t = 0 if n == 0 else max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / n))
    return math.hypot(p[0] - a[0] - dx * t, p[1] - a[1] - dz * t)


def line_dist(p, r):
    pts = r["points"]
    d = min(seg_dist(p, pts[i], pts[i + 1]) for i in range(len(pts) - 1))
    return min(d, seg_dist(p, pts[-1], pts[0])) if r.get("closed") else d


def resample(pts, closed, step=6.0):
    """Catmull-Rom through the plan points, then even steps."""
    P = [tuple(p) for p in pts]
    n = len(P)
    if closed and math.dist(P[0], P[-1]) < .5:
        P, n = P[:-1], n - 1
    dense = []
    for i in range(n if closed else n - 1):
        a, b, c, d = (P[(i + k) % n] if closed else P[max(0, min(n - 1, i + k))] for k in (-1, 0, 1, 2))
        for s in range(8):
            t = s / 8
            dense.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t
                                     + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    dense.append(P[0] if closed else P[-1])
    acc = [0.0]
    for i in range(1, len(dense)):
        acc.append(acc[-1] + math.dist(dense[i - 1], dense[i]))
    count = max(2, round(acc[-1] / step))
    out, k = [], 0
    for i in range(count + 1):
        s = acc[-1] * i / count
        while k < len(acc) - 2 and acc[k + 1] < s:
            k += 1
        f = (s - acc[k]) / max(1e-6, acc[k + 1] - acc[k])
        out.append((dense[k][0] + (dense[k + 1][0] - dense[k][0]) * f, dense[k][1] + (dense[k + 1][1] - dense[k][1]) * f))
    return out, acc[-1]


bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(os.path.join(HERE, "textures"), exist_ok=True)
image = texture(os.path.join(HERE, "textures", "roads_aspal.png"))
mat = bpy.data.materials.new("roads_aspal")
mat.use_nodes = True
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Roughness"].default_value = .9
tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
tex.image = image
mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

report = []
for ri, road in enumerate([r for r in plan["roads"] if r["kind"] == "aspal"]):
    hw = road["width"] / 2
    pts, length = resample(road["points"], road.get("closed"))
    # whole repeats round a closed road, so the dashes meet
    reps = max(1, round(length / REPEAT)) if road.get("closed") else length / REPEAT
    others = [r for r in plan["roads"] if r is not road and r["kind"] in ("aspal", "tanah")]
    lift = ri * .015
    rows = []
    n = len(pts)
    for i, p in enumerate(pts):
        if road.get("closed"):
            a, b = pts[(i - 1) % (n - 1)], pts[(i + 1) % (n - 1)]
        else:
            a, b = pts[max(0, i - 1)], pts[min(n - 1, i + 1)]
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        nx, nz = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        v = reps * i / (n - 1)
        row = []
        for side in (-1, 1):
            edge = (p[0] + nx * hw * side, p[1] + nz * hw * side)
            mouth = any(line_dist(edge, o) < o["width"] / 2 + 1.2 for o in others)
            top = LOW if mouth else KERB_H
            u0, u1, u2 = (.07, .08, .09) if mouth else (.004, .05, .06)
            prof = [(hw + KERB_W, -.7, u0), (hw + KERB_W, top, u0), (hw, top, u1), (hw, LOW, u2)]
            if side == 1:
                prof = [(o, y, 1 - u) for o, y, u in reversed(prof)]
            row += [(side * o, y, u) for o, y, u in prof]
            if side == -1:
                row.append((0, CROWN, .5))
        rows.append([((p[0] + nx * o, p[1] + nz * o, GROUND + y + lift), (u, v)) for o, y, u in row])
    per = max(2, round(CHUNK / (length / (n - 1))))
    for c, start in enumerate(range(0, n - 1, per)):
        part = rows[start:min(n, start + per + 1)]
        if len(part) < 2:
            continue
        verts, uvs, faces = [], [], []
        w = len(part[0])
        for row in part:
            for (x, z, y), uv in row:
                verts.append((x, -z, y))
                uvs.append(uv)
        for i in range(len(part) - 1):
            for j in range(w - 1):
                faces.append((i * w + j, i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j))
        name = f"aspal_{road['name']}_{c + 1}"
        me = bpy.data.meshes.new(name)
        me.from_pydata(verts, [], faces)
        layer = me.uv_layers.new(name="UVMap")
        for loop in me.loops:
            layer.data[loop.index].uv = uvs[loop.vertex_index]
        me.materials.append(mat)
        me.update()
        if sum(p.normal.z for p in me.polygons) < 0:
            me.flip_normals()
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        xs, ys, zs = zip(*verts)
        report.append({"name": name, "tris": len(faces) * 2,
                       "centre": [(min(xs) + max(xs)) / 2, (min(zs) + max(zs)) / 2, -(min(ys) + max(ys)) / 2],
                       "size": [max(xs) - min(xs), max(zs) - min(zs), max(ys) - min(ys)]})

json.dump(report, open(os.path.join(HERE, "roads.json"), "w"), indent=1)
bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "roads.glb"), export_format="GLB")
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "roads.blend"))

# preview from above the road
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy, sun.rotation_euler = 3, (.7, .3, 0)
bpy.context.scene.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
bpy.context.scene.collection.objects.link(cam)
bpy.context.scene.camera = cam
from mathutils import Vector
first = report[0]["centre"]
target = Vector((first[0], -first[2], 0))
entry = next((r for r in report if "masuk" in r["name"]), report[0])["centre"]
world = bpy.data.worlds.new("w"); world.use_nodes = True; bpy.context.scene.world = world
world.node_tree.nodes["Background"].inputs[0].default_value = (.35, .5, .3, 1)
sc = bpy.context.scene
sc.view_settings.view_transform = "Standard"
sc.render.resolution_x, sc.render.resolution_y = 1100, 620
sc.render.image_settings.file_format = "JPEG"
for tag, eye, look in (("junction", (entry[0] + 45, -entry[2] - 10, 40), (entry[0], -entry[2] + 60, 0)),):
    cam.location = eye
    cam.rotation_euler = (Vector(look) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = 5000
    sc.render.filepath = os.path.join(HERE, "preview", tag + ".jpg")
    bpy.ops.render.render(write_still=True)
print("ROADS", len(report), sum(r["tris"] for r in report))
