"""Build the far version of the whole market (issue #13, PR 4): one mesh, one texture, shown instead of some 60 meshes from afar.

    blender --background --factory-startup --python assets/pasar_jauh/build_pasar_jauh.py

Its texture is a set of photographs of the real models, taken here without light from the front, the back, both sides and above, so
run it again after a change of pasar_muka, ruko_samping or halaman_pasar. The mesh is the plain shape of the market.
Writes textures/pasar_jauh.png, pasar_jauh.blend, pasar_jauh.glb and boxes.json. Market frame: x right, front -Y, ground z = 0.
src/client/World/MarketLod.luau swaps the two.
"""

import json
import math
import os
import tempfile

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
PX = 4.6  # pixels per stud: about what a screen 1080 high shows at 170 studs
X, Y0, Y1, TOP = 67, -55, 67, 39  # half width, front, back (with the yard), height
YARD, LOW = 43.6, 13.5  # the yard's own photographs start at the back wall and end over its roofs
SIZE = 1024
DEEP, MID = Y1 - Y0, (Y0 + Y1) / 2
# name: turn of the camera, width and height in studs, middle, shows the yard, corner in the texture (from the top), turned a quarter
VIEWS = {
    "atas": ((0, 0, 0), 2 * X, DEEP, (0, MID, 200), True, (0, 0), False),
    "depan": ((90, 0, 0), 2 * X, TOP, (0, -200, TOP / 2), False, (0, 564), False),
    "belakang": ((90, 0, 180), 2 * X, TOP, (0, 200, TOP / 2), False, (0, 746), False),
    "kanan": ((90, 0, 90), DEEP, TOP, (200, MID, TOP / 2), False, (620, 0), True),
    "kiri": ((90, 0, -90), DEEP, TOP, (-200, MID, TOP / 2), False, (802, 0), True),
    "h_belakang": ((90, 0, 180), 2 * X, LOW, (0, 200, LOW / 2), None, (0, 928), False),
    "h_kanan": ((90, 0, 90), Y1 - YARD, LOW, (200, (YARD + Y1) / 2, LOW / 2), None, (620, 564), False),
    "h_kiri": ((90, 0, -90), Y1 - YARD, LOW, (-200, (YARD + Y1) / 2, LOW / 2), None, (740, 564), False),
}


def scene():
    """The market as the builder of the village sets it down, without what stands inside."""
    sc = bpy.context.scene

    def load(folder, pick):
        with bpy.data.libraries.load(os.path.join(HERE, "..", folder, folder + ".blend")) as (a, b):
            b.objects = [n for n in a.objects if pick(n)]
        for o in b.objects:
            sc.collection.objects.link(o)
        return b.objects

    def at(x, y, yaw, z=0.0):
        return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yaw), 4, "Z")

    load("pasar_muka", lambda n: n.startswith("pasar_"))
    ruko = json.load(open(os.path.join(HERE, "..", "ruko_samping", "boxes.json")))
    for o in load("ruko_samping", lambda n: n.startswith(("ruko_", "isi_", "atap_", "pintu_"))):
        kind, name = o.name.split("_", 1)
        if kind == "atap":
            o.matrix_world = at(*ruko["roof_blender_xy"], 0)
        elif kind != "pintu":
            o.matrix_world = at(*ruko["places_blender_xy_yaw"][name])
        else:
            o.hide_render = o["cetakan"] = True
            for shop, door in ruko["closed"].items():
                if door == o.name:
                    d = o.copy()
                    sc.collection.objects.link(d)
                    d.hide_render = d["cetakan"] = False
                    d.matrix_world = at(*ruko["places_blender_xy_yaw"][shop]) @ Matrix.Translation((0, ruko["faces"][shop], 0.5))
    yard = json.load(open(os.path.join(HERE, "..", "halaman_pasar", "boxes.json")))
    turn = at(0, 43.6, 180)
    for o in load("halaman_pasar", lambda n: n in yard["places"]):
        x, y, yaw = yard["places"][o.name]
        o.matrix_world = turn @ at(x, y, yaw, 0.4)
        o["halaman"] = True


def photograph():
    """Take the photographs; returns their folder."""
    scene()
    sc = bpy.context.scene
    for m in bpy.data.materials:  # its colour alone, no light
        if not m.node_tree:
            continue
        nodes = m.node_tree.nodes
        tex, out = next((n for n in nodes if n.type == "TEX_IMAGE"), None), next((n for n in nodes if n.type == "OUTPUT_MATERIAL"), None)
        if tex and out:
            e = nodes.new("ShaderNodeEmission")
            m.node_tree.links.new(tex.outputs["Color"], e.inputs["Color"])
            m.node_tree.links.new(e.outputs["Emission"], out.inputs["Surface"])
    # what is seen through the gate is dark
    dark = bpy.data.materials.new("gelap")
    dark.use_nodes = True
    n = dark.node_tree.nodes
    e = n.new("ShaderNodeEmission")
    e.inputs["Color"].default_value = (0.09, 0.075, 0.06, 1)
    dark.node_tree.links.new(e.outputs["Emission"], next(q for q in n if q.type == "OUTPUT_MATERIAL").inputs["Surface"])
    me = bpy.data.meshes.new("gelap")
    me.from_pydata([(-47, -36, 0), (47, -36, 0), (47, -36, 23), (-47, -36, 23)], [], [(0, 1, 2, 3)])
    me.materials.append(dark)
    sc.collection.objects.link(bpy.data.objects.new("gelap", me))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.clip_end = "ORTHO", 600
    sc.collection.objects.link(cam)
    sc.camera = cam
    try:
        sc.render.engine = "BLENDER_EEVEE"
    except TypeError:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    sc.eevee.taa_render_samples = 16
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = True
    sc.render.image_settings.file_format, sc.render.image_settings.color_mode = "PNG", "RGBA"
    folder = tempfile.mkdtemp()
    for name, (turn, w, h, eye, yard, _, _) in VIEWS.items():
        for o in sc.objects:
            if o.type == "MESH" and not o.get("cetakan"):
                o.hide_render = bool(o.get("halaman")) != (yard is None) and yard is not True
        cam.location, cam.rotation_euler = eye, [math.radians(a) for a in turn]
        cam.data.ortho_scale = max(w, h)
        sc.render.resolution_x, sc.render.resolution_y = round(w * PX), round(h * PX)
        sc.render.filepath = os.path.join(folder, name + ".png")
        bpy.ops.render.render(write_still=True)
    return folder


def spread(px):
    """Colour runs out over the empty pixels, so no edge of the mesh shows what lies outside the market."""
    rgb, full = px[..., :3].copy(), px[..., 3] > 0.5
    while not full.all():
        total, count = np.zeros_like(rgb), np.zeros(full.shape)
        for axis in (0, 1):
            for step in (1, -1):
                near, there = np.roll(rgb, step, axis), np.roll(full, step, axis)
                total += near * there[..., None]
                count += there
        new = ~full & (count > 0)
        rgb[new] = total[new] / count[new][:, None]
        full |= new
    return rgb


def texture(folder):
    """All photographs in one square; returns the image."""
    sheet = np.zeros((SIZE, SIZE, 4), np.float32)
    sheet[..., 3] = 1
    for name, (*_, (u, v), quarter) in VIEWS.items():
        im = bpy.data.images.load(os.path.join(folder, name + ".png"))
        w, h = im.size
        px = spread(np.array(im.pixels[:], np.float32).reshape(h, w, 4)[::-1])
        if quarter:
            px = np.rot90(px)
        assert u + px.shape[1] <= SIZE and v + px.shape[0] <= SIZE, name
        sheet[v : v + px.shape[0], u : u + px.shape[1], :3] = px
    out = bpy.data.images.new("pasar_jauh", SIZE, SIZE)
    out.pixels = sheet[::-1].ravel()
    os.makedirs(os.path.join(HERE, "textures"), exist_ok=True)
    out.filepath_raw, out.file_format = os.path.join(HERE, "textures", "pasar_jauh.png"), "PNG"
    out.save()


class Shape:
    def __init__(self):
        self.v, self.f, self.uv = [], [], []

    def face(self, pts, view=None, yard=False, look=None):
        """One flat face, its picture taken from the side it looks at. Points run against the clock, seen from outside.
        `look`: one spot of the front whose plain colour it gets instead."""
        pts = [Vector(p) for p in pts]
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
        if not view:
            if n.z > 0.3:
                view = "atas"
            elif abs(n.x) > abs(n.y):
                view = "kanan" if n.x > 0 else "kiri"
            else:
                view = "belakang" if n.y > 0 or yard else "depan"
            if yard and view != "atas":
                view = "h_" + view
        if look:
            view = "depan"
        _, w, h, eye, _, (u, v), quarter = VIEWS[view]
        for p in pts:
            p = Vector(look) if look else p
            side = {"atas": p.x, "depan": p.x, "belakang": -p.x, "kanan": p.y - eye[1], "kiri": eye[1] - p.y}[view.replace("h_", "")]
            up = p.y - eye[1] if view == "atas" else p.z - eye[2]
            a, b = min(max(side / w + 0.5, 0.002), 0.998), min(max(0.5 - up / h, 0.004), 0.996)  # from the left, from the top
            if quarter:
                a, b, w2, h2 = b, 1 - a, h, w
            else:
                w2, h2 = w, h
            self.uv.append(((u + a * w2 * PX) / SIZE, 1 - (v + b * h2 * PX) / SIZE))
        self.f.append(list(range(len(self.v), len(self.v) + len(pts))))
        self.v += pts

    def box(self, x0, x1, y0, y1, z0, z1, skip="", **kw):
        for key, q in {"f": ((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)), "b": ((x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1)),
                       "l": ((x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)), "r": ((x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)),
                       "u": ((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1))}.items():
            if key not in skip:
                self.face(q, **kw)

    def wedge(self, x0, x1, ya, za, yb, zb, thick, cut=0, **kw):
        """Roof that leans on a wall at ya and falls to yb; its edge is `thick`, its top `cut` shorter on both sides."""
        s = 1 if yb > ya else -1
        top = [(x0, yb, zb), (x1, yb, zb), (x1 - cut, ya, za), (x0 + cut, ya, za)]
        self.face(top if s < 0 else top[::-1], "atas")
        edge = [(x0, yb, zb - thick), (x1, yb, zb - thick), (x1, yb, zb), (x0, yb, zb)]
        self.face(edge if s < 0 else edge[::-1], **kw)
        for x, side in ((x0, -1), (x1, 1)):
            tri = [(x, yb, zb - thick), (x, ya, zb - thick), (x - side * cut, ya, za), (x, yb, zb)]
            tri = tri if s * side < 0 else tri[::-1]
            self.face(tri, "atas") if cut else self.face(tri, **kw)


def shop(m, s, y0, y1, kind):
    """One shop and its veranda; s: side of the market."""
    def pts(q):
        return q if s > 0 else q[::-1]
    a, b, mid = s * 48, s * 57.3, (y0 + y1) / 2
    if kind == "pelana":  # gable to the street
        m.face(pts([(b, y0, 0), (b, y1, 0), (b, y1, 17.6), (b, mid, 23), (b, y0, 17.6)]))
        m.face(pts([(b, y0, 17.6), (b, mid, 23), (a, mid, 23), (a, y0, 17.6)]))
        m.face(pts([(b, mid, 23), (b, y1, 17.6), (a, y1, 17.6), (a, mid, 23)]))
        h = 17.6
    elif kind == "genteng":
        h = 19.3
        m.face(pts([(b, y0, 0), (b, y1, 0), (b, y1, h), (b, y0, h)]))
        m.face(pts([(b, y0, h), (b, y1, h), (a, y1, 24), (a, y0, 24)]))
    else:  # parapet
        h = 20.6
        m.face(pts([(b, y0, 0), (b, y1, 0), (b, y1, h), (b, y0, h)]))
        m.face(pts([(b, y0, h), (b, y1, h), (a, y1, h), (a, y0, h)]))
    for y, f in ((y0, 1), (y1, -1)):  # the two ends
        q = [(a, y, 0), (b, y, 0), (b, y, h), (a, y, h)]
        m.face(q if s * f > 0 else q[::-1])
    c = s * 65
    m.face(pts([(c, y0, 10.4), (c, y1, 10.4), (b, y1, 13.6), (b, y0, 13.6)]), "atas")
    m.face(pts([(c, y0, 9.7), (c, y1, 9.7), (c, y1, 10.4), (c, y0, 10.4)]))
    m.face(pts([(c, y1, 9.7), (c, y0, 9.7), (b, y0, 12.6), (b, y1, 12.6)]), "atas")  # seen from below
    for y in (y0 + 0.7, mid):
        m.box(c - 0.45 - s * 0.6, c + 0.45 - s * 0.6, y - 0.45, y + 0.45, 0, 9.9, "u")


def shape():
    m = Shape()
    # hall under the one roof, ridge from front to back
    for s in (-1, 1):
        roof = [(s * 49, -40, 23.9), (s * 49, 40, 23.9), (0, 40, 37.6), (0, -40, 37.6)]
        m.face(roof if s > 0 else roof[::-1], "atas")
        wall = [(s * 48, -40, 0), (s * 48, 40, 0), (s * 48, 40, 24.2), (s * 48, -40, 24.2)]
        m.face(wall if s > 0 else wall[::-1])
    m.face([(-49, -40, 23.9), (49, -40, 23.9), (0, -40, 37.6)])
    m.face([(49, 40, 23.9), (-49, 40, 23.9), (0, 40, 37.6)])
    # front row with its awnings and the tower over the gate
    m.box(-51, 51, -50.2, -40, 0, 22.5)
    for x0, x1 in ((-51, -13), (13, 51)):
        m.wedge(x0, x1, -50.2, 14, -54.3, 11.6, 0.8)
    m.wedge(-17, 17, -50.2, 17.6, -54, 15.6, 1.6)
    m.box(-17, 17, -51, -38, 17, 28, "u")
    a, b = (-20, 20, -54, -36.5, 28), (-10, 10, -46.5, -44.5, 37.6)
    m.face([(a[0], a[2], a[4]), (a[1], a[2], a[4]), (b[1], b[2], b[4]), (b[0], b[2], b[4])], "depan")
    m.face([(a[1], a[3], a[4]), (a[0], a[3], a[4]), (b[0], b[3], b[4]), (b[1], b[3], b[4])], "atas")
    m.face([(a[1], a[2], a[4]), (a[1], a[3], a[4]), (b[1], b[3], b[4]), (b[1], b[2], b[4])], "kanan")
    m.face([(a[0], a[3], a[4]), (a[0], a[2], a[4]), (b[0], b[2], b[4]), (b[0], b[3], b[4])], "kiri")
    m.face([(a[0], a[3], a[4]), (a[1], a[3], a[4]), (a[1], a[2], a[4]), (a[0], a[2], a[4])], "depan")
    # back wall, its strip of tiles, porch roof and dormer
    m.box(-51, 51, 40, 43.6, 0, 23, "fu")
    m.wedge(-51, 51, 42.2, 26.4, 45.4, 22.4, 0.6)
    m.face([(51, 40, 23), (51, 42.2, 26.4), (-51, 42.2, 26.4), (-51, 40, 23)], look=(-48.5, 0, 29))
    m.wedge(-22, 22, 43.6, 21, 47.5, 14.6, 0.8, 6)
    m.box(-9.6, 9.6, 40, 44, 24, 30, "fu")
    m.wedge(-12.5, 12.5, 40, 34.6, 45.4, 29.6, 0.5, 2)
    # flag on the tower
    red, white = (0, 0, 20.5), (-16, 0, 26.6)
    m.box(-0.15, 0.15, -45.6, -45.3, 37.4, 45, look=white)
    for a, b in ((0.15, 5), (5, 0.15)):  # both sides
        m.face([(a, -45.45, 41.8), (b, -45.45, 41.8), (b, -45.45, 43.3), (a, -45.45, 43.3)], look=white)
        m.face([(a, -45.45, 43.3), (b, -45.45, 43.3), (b, -45.45, 44.8), (a, -45.45, 44.8)], look=red)
    for i, kind in enumerate(("pelana", "genteng", "datar")):  # right side, from the front
        shop(m, 1, -40 + i * 26.8, -13.2 + i * 26.8, kind)
    for i, kind in enumerate(("genteng", "datar", "pelana")):
        shop(m, -1, -40 + i * 26.8, -13.2 + i * 26.8, kind)
    # the yard, with its own photographs
    y = {"yard": True}
    m.box(-44.5, -24.5, 43.6, 52.1, 0, 2.4, "f", **y)
    m.wedge(-45.1, -23.9, 43.6, 13, 55.1, 11, 0.6, **y)
    m.wedge(20.5, 38.5, 43.6, 10, 53.8, 8.6, 0.6, **y)
    for x in (-43.9, -25.1, 21.1, 29.5, 37.9):
        m.box(x - 0.3, x + 0.3, 52.6 if x > 0 else 53.9, 53.2 if x > 0 else 54.5, 0, 9 if x > 0 else 11, "u", **y)
    m.box(-35.7, -29.3, 52.8, 63.2, 1.4, 6.3, "f", **y)  # truck: bed, then cab
    m.box(-35.5, -29.5, 63.2, 66.8, 0.6, 7.7, "f", **y)
    m.box(45.6, 54.4, 46.5, 51.7, 0, 3.8, "f", **y)
    return m


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    texture(photograph())
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    m = shape()
    me = bpy.data.meshes.new("pasar_jauh")
    me.from_pydata(m.v, [], m.f)
    layer = me.uv_layers.new(name="UVMap")
    for i, uv in enumerate(m.uv):  # every corner has a vertex of its own
        layer.data[i].uv = uv
    mat = bpy.data.materials.new("pasar_jauh")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(HERE, "textures", "pasar_jauh.png"))
    tex.image.pack()
    mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = 0.95
    me.materials.append(mat)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("pasar_jauh", me))
    tris = sum(len(f) - 2 for f in m.f)
    size = [round(max(p[i] for p in m.v) - min(p[i] for p in m.v), 1) for i in range(3)]
    print("ITEM pasar_jauh tris", tris, "size", size)
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from the middle of the market", "colliders": {}, "boards": [],
                   "stats": {"pasar_jauh": {"tris": tris, "size_xyz": size}}}, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "pasar_jauh.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "pasar_jauh.glb"), export_format="GLB", export_cameras=False, export_lights=False)


if __name__ == "__main__":
    main()
