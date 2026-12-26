"""Build the angkot (old Carry style minibus), the pickup and the motor bebek, after the owner's reference photos in refs/.

    blender --background --factory-startup --python assets/kendaraan/build_kendaraan.py -- [angkot] [motor] [pikap]

Per vehicle: one body mesh and separate wheel meshes, sharing one painted 1024 px atlas. Writes <name>.glb,
textures/<name>.png and parts.json (where every mesh's middle is, for tools/studio/kendaraan_install.luau).
1 unit = 1 stud, ground z = 0, front faces -Y, left side is +X. The motorbike's shapes come from the owner's
refs/motor_base.fbx; its colours, stickers, mirrors, lamps and proportions are ours.

How the paint works: Blender bakes position, normal, material number and occlusion into the atlas; paint.py
then colours every pixel from those (numpy), so a line or sticker is placed in studs, not in UVs.
"""

import json
import math
import os
import subprocess
import sys
import tempfile

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
BAKE = 2048
V = Vector


class Kit:
    """Collects finished pieces; every face carries the number of its paint name."""

    def __init__(self, names):
        self.names = names
        self.pieces = {}

    def materials(self, me):
        for name in self.names:
            me.materials.append(bpy.data.materials.get(name) or bpy.data.materials.new(name))

    def add(self, bm, part="badan"):
        me = bpy.data.meshes.new("piece")
        bm.to_mesh(me)
        bm.free()
        self.materials(me)
        ob = bpy.data.objects.new("piece", me)
        bpy.context.scene.collection.objects.link(ob)
        self.pieces.setdefault(part, []).append(ob)
        return ob

    def tag(self, bm, name):
        for f in bm.faces:
            f.material_index = self.names.index(name)
        return bm

    def box(self, c, size, name, bevel=0.0, seg=2, rot=None, part="badan", taper=None):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            v.co = V(v.co[i] * size[i] for i in range(3))
            if taper and v.co.z > 0:
                v.co.x *= taper
                v.co.y *= taper
        if bevel:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=seg, profile=0.5, affect="EDGES", clamp_overlap=True)
        m = Matrix.Translation(V(c)) @ (rot.to_4x4() if rot else Matrix())
        bm.transform(m)
        return self.add(self.tag(bm, name), part)

    def rod(self, a, b, r, name, sides=6, part="badan", r2=None):
        a, b = V(a), V(b)
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r, radius2=r if r2 is None else r2, depth=(b - a).length)
        bm.transform(Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4())
        return self.add(self.tag(bm, name), part)

    def path(self, pts, r, name, sides=6, part="badan"):
        pts = [V(p) for p in pts]
        bm = bmesh.new()
        rings = []
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            s = d.cross(V((0, 0, 1)) if abs(d.z) < 0.95 else V((1, 0, 0))).normalized()
            o = s.cross(d)
            rings.append([bm.verts.new(p + (s * math.cos(t) + o * math.sin(t)) * r) for t in [math.tau * k / sides for k in range(sides)]])
        for a, b in zip(rings, rings[1:]):
            for k in range(sides):
                bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        return self.add(self.tag(bm, name), part)

    def lathe(self, centre, profile, sides, part):
        """profile: (x, radius, paint name of the band that starts here), turned around the x axis."""
        bm = bmesh.new()
        rings = []
        for x, r, _ in profile:
            if r < 1e-4:
                rings.append([bm.verts.new((x, 0, 0))])
            else:
                rings.append([bm.verts.new((x, math.cos(t) * r, math.sin(t) * r)) for t in [math.tau * k / sides for k in range(sides)]])
        for (a, b), (_, _, name) in zip(zip(rings, rings[1:]), profile):
            for k in range(sides):
                j = (k + 1) % sides
                pts = [a[k], a[j], b[j], b[k]] if len(a) > 1 and len(b) > 1 else [a[k], a[j], b[0]] if len(a) > 1 else [a[0], b[j], b[k]]
                bm.faces.new(pts).material_index = self.names.index(name)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bm.transform(Matrix.Translation(V(centre)))
        return self.add(bm, part)

    def prism(self, outline, x0, x1, wall, floor=None, axis="x"):
        """An outline of (y, z) pulled along x (or (x, z) along y). The end at x0 gets the paint `floor`."""
        bm = bmesh.new()

        def at(t, p):
            return (t, p[0], p[1]) if axis == "x" else (p[0], t, p[1])

        a = [bm.verts.new(at(x0, p)) for p in outline]
        b = [bm.verts.new(at(x1, p)) for p in outline]
        n = len(a)
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])).material_index = self.names.index(wall)
        bm.faces.new(a[::-1]).material_index = self.names.index(floor or wall)
        bm.faces.new(b).material_index = self.names.index(wall)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        me = bpy.data.meshes.new("cut")
        bm.to_mesh(me)
        bm.free()
        self.materials(me)
        ob = bpy.data.objects.new("cut", me)
        bpy.context.scene.collection.objects.link(ob)
        return ob

    def join(self, part, name):
        bpy.ops.object.select_all(action="DESELECT")
        for ob in self.pieces[part]:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = self.pieces[part][0]
        bpy.ops.object.join()
        ob = bpy.context.object
        ob.name = ob.data.name = name
        return ob


def rounded(points, r, seg=3):
    """Round the corners of a 2D outline. r: one radius, or one per corner."""
    out = []
    n = len(points)
    for i, p in enumerate(points):
        rr = r[i] if isinstance(r, (list, tuple)) else r
        p, a, b = V(p), V(points[i - 1]), V(points[(i + 1) % n])
        if rr <= 0:
            out.append(tuple(p))
            continue
        da, db = (a - p), (b - p)
        k = min(rr, da.length * 0.45, db.length * 0.45)
        s, e = p + da.normalized() * k, p + db.normalized() * k
        for j in range(seg + 1):
            t = j / seg
            out.append(tuple(s * (1 - t) ** 2 + p * 2 * t * (1 - t) + e * t * t))
    return out


def cut(ob, cutters):
    for number, c in enumerate(cutters):
        keep, before = ob.data.copy(), len(ob.data.polygons)
        for attempt in range(6):  # faces that almost touch can make the solver give up: nudge the cutter and try again
            m = ob.modifiers.new("cut", "BOOLEAN")
            m.operation, m.object, m.solver = "DIFFERENCE", c, "EXACT" if attempt < 4 else "MANIFOLD"
            m.material_mode = "TRANSFER"
            bpy.context.view_layer.objects.active = ob
            bpy.ops.object.modifier_apply(modifier=m.name)
            if len(ob.data.polygons) > before * 0.6:
                break
            ob.data = keep.copy()
            for v in c.data.vertices:
                v.co += V((0.007, 0.011, 0.005))
        assert len(ob.data.polygons) > before * 0.6, f"cut {number} ate the body"
        bpy.data.objects.remove(c)


# ============================================================================================= angkot
ANGKOT = ["cat", "karet", "kaca", "kaca_depan", "gelap", "krom", "gril", "lampu", "sein", "lampu_rem", "dalam", "jok", "ban", "velg", "pelat", "bumper"]
WHEEL_R = 1.42
AXLES = (-5.2, 4.75)
WHEEL_X = 3.05


def half_width(z):
    """The sides lean in above the waist line."""
    if z < 4.7:
        return 3.62 + 0.1 * (z - 1.3) / 3.4
    return 3.72 - 0.42 * (z - 4.7) / 4.3


def angkot():
    k = Kit(ANGKOT)
    outline = rounded(
        [(-8.32, 1.25), (-8.22, 4.75), (-6.45, 8.55), (-5.5, 9.0), (0.5, 9.18), (7.3, 9.0), (8.15, 8.3), (8.4, 4.7), (8.3, 1.25)],
        [0.6, 0.6, 0.7, 0.7, 1, 0.8, 0.8, 0.6, 0.6],
    )
    bm = bmesh.new()
    a = [bm.verts.new((-1, y, z)) for y, z in outline]
    b = [bm.verts.new((1, y, z)) for y, z in outline]
    n = len(a)
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    for i in range(n):
        bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 4.7), plane_no=(0, 0, 1))
    for v in bm.verts:
        v.co.x *= half_width(v.co.z)
    rim = [e for e in bm.edges if e.verts[0].co.x * e.verts[1].co.x > 0 and len({f.normal.x > 0.7 or f.normal.x < -0.7 for f in e.link_faces}) == 2]
    bmesh.ops.bevel(bm, geom=rim, offset=0.34, segments=4, profile=0.5, affect="EDGES")
    bm.normal_update()
    for f in bm.faces:
        f.material_index = ANGKOT.index("gelap" if f.normal.z < -0.8 else "cat")
    body = k.add(bm)

    cutters, panes = [], []  # panes: the glass, a mesh of its own so that Studio can make it clear

    def lean(ob, side=0):
        """Give a cutter the lean of the walls: x is counted from the wall on one side, or as a share of the width."""
        for v in ob.data.vertices:
            v.co.x = side * (v.co.x + half_width(v.co.z)) if side else v.co.x * (half_width(v.co.z) - 0.32)
        if side < 0:
            ob.data.flip_normals()
        return ob

    # the room first, then openings into it. What is left standing beside the aisle carries the benches and hides the wheels
    room = [(-7.7, 2.92), (-7.75, 4.7), (-6.15, 8.3), (-5.4, 8.68), (0.5, 8.84), (7.2, 8.68), (7.8, 8.15), (8.05, 4.7), (8.0, 2.92)]
    for side in (-1, 1):
        for y in AXLES:
            ring = [(y + math.cos(t) * 1.82, WHEEL_R + math.sin(t) * 1.45) for t in [math.tau * i / 24 for i in range(24)]]
            cutters.append(k.prism(ring, side * 2.2, side * 4.5, "gelap"))
    cutters.append(lean(k.prism(room, -1, 1, "dalam")))
    cutters.append(k.prism([(-2.7, 1.75), (7.9, 1.75), (7.9, 3.4), (-2.7, 3.4)], -1.85, 1.85, "dalam"))
    cutters.append(k.prism([(-7.3, 1.77), (-5.0, 1.77), (-5.0, 3.5), (-7.3, 3.5)], -2.12, 2.12, "dalam"))

    def window(side, outline2, corner=0.28):
        cutters.append(lean(k.prism(rounded(outline2, corner), -0.9, 1.2, "karet"), side))
        panes.append(lean(k.prism(rounded(outline2, corner), -0.2, -0.14, "kaca"), side))

    for side in (-1, 1):
        window(side, [(-7.35, 5.0), (-6.1, 7.85), (-3.35, 7.95), (-3.35, 5.0)])
        if side < 0:
            window(side, [(-2.75, 5.0), (-2.75, 7.95), (0.75, 7.95), (0.75, 5.0)])
        window(side, [(1.5, 5.0), (1.5, 7.95), (4.35, 7.95), (4.35, 5.0)])
        window(side, [(4.7, 5.0), (4.7, 7.95), (7.35, 7.85), (7.6, 5.0)])
    # the door on the left stands open
    cutters.append(k.prism(rounded([(-2.62, 1.55), (-2.62, 8.05), (0.95, 8.05), (0.95, 1.55)], 0.35), 1.6, 5, "karet"))

    def slope(ob):
        for v in ob.data.vertices:
            v.co.y += -8.22 + (v.co.z - 4.75) * (1.77 / 3.8)
        return ob

    screen = [(-3.25, 5.05), (-2.95, 8.2), (2.95, 8.2), (3.25, 5.05)]
    cutters.append(slope(k.prism(rounded(screen, 0.4), 1.6, -3, "karet", axis="y")))
    panes.append(slope(k.prism(rounded(screen, 0.4), 0.2, 0.26, "kaca", axis="y")))
    # what is written over the windscreen is a sticker of its own
    k.pieces["badan"].append(slope(k.prism(rounded([(-3.04, 7.24), (-2.95, 8.2), (2.95, 8.2), (3.04, 7.24)], [0.02, 0.4, 0.4, 0.02]), 0.1, 0.16, "kaca_depan", axis="y")))
    rear = rounded([(-2.7, 5.1), (-2.55, 7.9), (2.55, 7.9), (2.7, 5.1)], 0.35)
    cutters.append(k.prism(rear, 7.2, 10, "karet", axis="y"))
    panes.append(k.prism(rear, 8.02, 8.08, "kaca", axis="y"))
    # the band with the headlamps and grille
    cutters.append(k.prism(rounded([(-3.2, 2.5), (-3.2, 3.65), (3.2, 3.65), (3.2, 2.5)], 0.15), -8.12, -10, "krom", "gril", axis="y"))
    cut(body, cutters)

    # rear window glass leans a little; lamps, grille bars
    for side in (-1, 1):
        k.box((side * 2.5, -8.2, 3.07), (1.2, 0.3, 0.92), "lampu", 0.1)
        k.box((side * 1.82, -8.22, 3.07), (0.1, 0.26, 1.05), "krom")
        k.box((side * 2.75, -8.7, 1.72), (0.95, 0.2, 0.34), "sein", 0.06)
        k.box((side * 3.15, 8.36, 3.4), (0.62, 0.22, 1.7), "lampu_rem", 0.08)
        # mirrors
        k.rod((side * 3.6, -7.2, 5.2), (side * 4.25, -7.55, 5.75), 0.08, "gelap", 5)
        k.box((side * 4.32, -7.6, 6.0), (0.62, 0.28, 0.95), "gelap", 0.12)
        # rain gutter, door handles
        k.path([(side * (half_width(z) + 0.02), y, z) for y, z in ((-6.15, 8.2), (-5.6, 8.5), (0, 8.6), (7.2, 8.45), (7.75, 8.1))], 0.09, "cat", 5)
        k.box((side * 3.76, -3.75, 4.35), (0.14, 0.6, 0.18), "krom", 0.05)
        for y in AXLES:  # wheel arch lips
            arc = [math.radians(a) for a in range(-2, 183, 23)]
            k.path([(side * (half_width(2) + 0.02), y + math.cos(t) * 1.9, WHEEL_R + math.sin(t) * 1.9) for t in arc], 0.15, "cat", 6)
        k.box((side * 3.1, AXLES[1] + 2.0, 1.15), (1.1, 0.08, 1.3), "gelap")
    k.box((-3.78, 0.35, 4.35), (0.14, 0.6, 0.18), "krom", 0.05)
    k.box((3.76, 4.3, 4.72), (0.12, 6.0, 0.14), "krom")  # sliding door rail
    for i in range(4):
        k.box((0, -8.2, 2.68 + 0.26 * i), (3.5, 0.18, 0.1), "krom")
    k.box((0, -8.24, 3.07), (0.62, 0.2, 0.5), "krom", 0.12)
    # bumpers, plates, wipers, step, exhaust
    k.box((0, -8.45, 1.68), (7.35, 0.55, 0.78), "bumper", 0.16)
    k.box((0, 8.5, 1.68), (7.3, 0.45, 0.72), "bumper", 0.14)
    k.box((0, -8.76, 1.7), (1.9, 0.08, 0.62), "pelat")
    k.box((0, 8.42, 2.75), (1.9, 0.1, 0.62), "pelat")
    k.box((0, 8.44, 4.45), (1.1, 0.16, 0.2), "krom", 0.05)
    for x in (-2.0, 0.5):
        k.rod((x, -8.16, 5.02), (x + 1.6, -7.92, 5.42), 0.055, "gelap", 4)
    k.box((3.55, -0.9, 1.3), (0.8, 3.4, 0.16), "krom", 0.04)
    k.rod((3.55, -2.45, 3.3), (3.55, -2.45, 6.6), 0.08, "krom", 6)
    k.rod((-1.8, 7.0, 1.0), (-1.8, 8.75, 0.95), 0.17, "krom", 8)
    # inside: a bench along each side, two seats in front, dashboard, steering wheel, a rail to hold on to, the mirror and its ball
    for x, y0, y1 in ((-2.58, -2.45, 7.7), (2.58, 1.2, 7.7)):
        k.box((x, (y0 + y1) / 2, 3.03), (1.5, y1 - y0, 0.34), "jok", 0.1)
        k.box((x * 1.24, (y0 + y1) / 2, 4.0), (0.26, y1 - y0, 1.5), "jok", 0.09)
    for x in (-1.8, 1.8):
        k.box((x, -4.05, 3.03), (2.2, 1.9, 0.34), "jok", 0.1)
        k.box((x, -3.05, 4.25), (2.2, 0.36, 2.2), "jok", 0.12)
    k.box((0, -7.2, 3.95), (6.5, 1.1, 1.3), "gelap", 0.18)
    ring = [V((-1.9 + math.cos(t) * 0.85, -6.0 + math.sin(t) * 0.42, 4.75 + math.sin(t) * 0.7)) for t in [math.tau * i / 16 for i in range(17)]]
    k.path(ring, 0.09, "karet", 5)
    k.rod((-1.9, -6.0, 4.75), (-1.9, -6.75, 4.2), 0.1, "gelap", 5)
    k.rod((-2.7, -6.0, 4.75), (-1.1, -6.0, 4.75), 0.07, "gelap", 4)
    k.rod((0, -1.9, 8.3), (0, 7.2, 8.3), 0.08, "krom", 6)
    for y in (-1.9, 2.6, 7.2):
        k.rod((0, y, 8.25), (0, y, 8.8), 0.07, "krom", 5)
    k.box((0, -6.05, 7.62), (1.7, 0.12, 0.5), "gelap", 0.05)

    # one wheel, used four times; its outside is +x
    r = WHEEL_R
    k.lathe(
        (0, 0, 0),
        [(-0.45, 0, "gelap"), (-0.45, r * 0.62, "ban"), (-0.45, r * 0.9, "ban"), (-0.3, r, "ban"), (0.3, r, "ban"), (0.45, r * 0.9, "ban"),
         (0.42, r * 0.66, "velg"), (0.34, r * 0.6, "velg"), (0.2, r * 0.5, "velg"), (0.3, r * 0.34, "velg"), (0.38, r * 0.2, "krom"), (0.5, r * 0.15, "krom"), (0.52, 0, "krom")],
        20, "roda",
    )
    wheel = k.join("roda", "angkot_roda")
    body = k.join("badan", "angkot_badan")
    boost = {"kaca_depan": 1.5, "pelat": 2.6, "gelap": 0.5, "dalam": 0.6, "jok": 0.6, "krom": 0.7}
    bpy.ops.object.select_all(action="DESELECT")
    for ob in panes:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = panes[0]
    bpy.ops.object.join()
    panes[0].name = panes[0].data.name = "angkot_kaca"
    finish("angkot", k, [body, wheel], boost, [panes[0]])


# ============================================================================================= pickup
PIKAP = ["cat", "karet", "gelap", "krom", "gril", "lampu", "sein", "lampu_rem", "dalam", "jok", "ban", "velg", "pelat", "bumper", "bak"]


def pikap():
    """The angkot's little brother: a cab one can look into, and an open bed with drop sides."""
    k = Kit(PIKAP)
    outline = rounded(
        [(-8.32, 1.25), (-8.22, 4.75), (-6.45, 8.45), (-5.6, 8.85), (-2.45, 8.85), (-1.95, 8.4), (-1.95, 1.25)],
        [0.6, 0.6, 0.7, 0.6, 0.6, 0.5, 0.3],
    )
    bm = bmesh.new()
    a = [bm.verts.new((-1, y, z)) for y, z in outline]
    b = [bm.verts.new((1, y, z)) for y, z in outline]
    n = len(a)
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    for i in range(n):
        bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 4.7), plane_no=(0, 0, 1))
    for v in bm.verts:
        v.co.x *= half_width(v.co.z)
    rim = [e for e in bm.edges if e.verts[0].co.x * e.verts[1].co.x > 0 and len({f.normal.x > 0.7 or f.normal.x < -0.7 for f in e.link_faces}) == 2]
    bmesh.ops.bevel(bm, geom=rim, offset=0.34, segments=4, profile=0.5, affect="EDGES")
    bm.normal_update()
    for f in bm.faces:
        f.material_index = PIKAP.index("gelap" if f.normal.z < -0.8 else "cat")
    body = k.add(bm)

    cutters = []
    # the room first, then openings into it: no glass, so the driver can be seen
    cutters.append(k.prism([(-7.75, 3.0), (-7.75, 4.9), (-6.25, 8.3), (-5.6, 8.55), (-2.5, 8.55), (-2.3, 8.3), (-2.3, 3.0)], -3.15, 3.15, "dalam"))
    for side in (-1, 1):
        cutters.append(k.prism(rounded([(-7.15, 5.0), (-5.95, 7.95), (-2.95, 7.95), (-2.95, 5.0)], 0.28), side * 2.6, side * 4.6, "karet"))
        ring = [(AXLES[0] + math.cos(t) * 1.82, WHEEL_R + math.sin(t) * 1.45) for t in [math.tau * i / 24 for i in range(24)]]
        cutters.insert(0, k.prism(ring, side * 2.2, side * 4.5, "gelap"))
    cutters.append(k.prism(rounded([(-3.05, 5.15), (-2.8, 8.0), (2.8, 8.0), (3.05, 5.15)], 0.4), -9.5, -5.9, "karet", axis="y"))
    cutters.append(k.prism(rounded([(-2.5, 5.6), (-2.4, 7.8), (2.4, 7.8), (2.5, 5.6)], 0.3), -2.6, -1.0, "karet", axis="y"))
    cutters.append(k.prism(rounded([(-3.2, 2.5), (-3.2, 3.65), (3.2, 3.65), (3.2, 2.5)], 0.15), -8.12, -10, "krom", "gril", axis="y"))
    cut(body, cutters)

    # inside: bench, dashboard, wheel
    k.box((0, -3.55, 3.35), (6.0, 2.0, 0.7), "jok", 0.15)
    k.box((0, -2.65, 4.75), (6.0, 0.5, 2.3), "jok", 0.15)
    k.box((0, -7.1, 4.3), (6.2, 1.0, 0.9), "gelap", 0.15)
    ring = [V((-1.55 + math.cos(t) * 0.75, -6.05 + math.sin(t) * 0.35, 5.0 + math.sin(t) * 0.62)) for t in [math.tau * i / 14 for i in range(15)]]
    k.path(ring, 0.09, "karet", 5)
    k.rod((-1.55, -6.05, 5.0), (-1.55, -6.8, 4.5), 0.1, "gelap", 5)
    for side in (-1, 1):
        k.box((side * 2.5, -8.2, 3.07), (1.2, 0.3, 0.92), "lampu", 0.1)
        k.box((side * 1.82, -8.22, 3.07), (0.1, 0.26, 1.05), "krom")
        k.box((side * 2.75, -8.7, 1.72), (0.95, 0.2, 0.34), "sein", 0.06)
        k.rod((side * 3.6, -7.2, 5.2), (side * 4.25, -7.55, 5.75), 0.08, "gelap", 5)
        k.box((side * 4.32, -7.6, 6.0), (0.62, 0.28, 0.95), "gelap", 0.12)
        k.box((side * 3.74, -3.2, 4.35), (0.14, 0.6, 0.18), "krom", 0.05)
        arc = [math.radians(a) for a in range(-2, 183, 23)]
        k.path([(side * (half_width(2) + 0.02), AXLES[0] + math.cos(t) * 1.9, WHEEL_R + math.sin(t) * 1.53) for t in arc], 0.15, "cat", 6)
        k.box((side * 3.05, 8.5, 2.35), (0.95, 0.2, 0.55), "lampu_rem", 0.08)
        k.box((side * 3.05, AXLES[1] + 2.0, 1.4), (1.1, 0.08, 1.3), "gelap")  # mud flaps
        k.box((side * 1.5, 3.2, 2.35), (0.45, 10.6, 0.6), "gelap")  # frame rails
    for i in range(4):
        k.box((0, -8.2, 2.68 + 0.26 * i), (3.5, 0.18, 0.1), "krom")
    k.box((0, -8.24, 3.07), (0.62, 0.2, 0.5), "krom", 0.12)
    k.box((0, -8.45, 1.68), (7.35, 0.55, 0.78), "bumper", 0.16)
    k.box((0, -8.76, 1.7), (1.9, 0.08, 0.62), "pelat")
    k.box((0, 8.5, 1.55), (6.9, 0.3, 0.5), "bumper", 0.1)
    k.box((0, 8.7, 2.25), (1.9, 0.08, 0.62), "pelat")
    k.rod((0, AXLES[1], WHEEL_R), (2.7, AXLES[1], WHEEL_R), 0.24, "gelap", 6)
    k.rod((0, AXLES[1], WHEEL_R), (-2.7, AXLES[1], WHEEL_R), 0.24, "gelap", 6)
    k.rod((-1.0, 0, 1.75), (-1.0, 8.75, 1.7), 0.17, "krom", 8)
    for x in (-1.9, 0.4):
        k.rod((x, -8.16, 5.02), (x + 1.6, -7.9, 5.45), 0.055, "gelap", 4)

    # the bed: floor, two sides and the tail that fold down, a rack against the cab
    y0, y1, floor, top = -1.6, 8.35, 3.0, 4.95
    k.box((0, (y0 + y1) / 2, floor), (7.3, y1 - y0, 0.3), "bak", 0.05)
    for side in (-1, 1):
        x = side * 3.6
        k.box((x, (y0 + y1) / 2, (floor + top) / 2), (0.24, y1 - y0, top - floor), "cat", 0.07)
        k.box((x, (y0 + y1) / 2, top + 0.02), (0.36, y1 - y0 + 0.1, 0.2), "cat", 0.08)
        for i in range(6):  # pressed ribs
            k.box((side * 3.76, y0 + 0.8 + i * 1.68, (floor + top) / 2), (0.14, 0.26, 1.4), "cat", 0.05)
        for y in (1.6, 5.2):
            k.box((side * 3.78, y, floor + 0.12), (0.18, 0.5, 0.3), "krom", 0.04)
            k.box((side * 3.78, y - 1.75, top - 0.1), (0.14, 0.2, 0.42), "krom", 0.04)
    k.box((0, y1, (floor + top) / 2), (7.3, 0.24, top - floor), "cat", 0.07)
    k.box((0, y1, top + 0.02), (7.4, 0.36, 0.2), "cat", 0.08)
    k.box((0, y0, (floor + top) / 2), (7.3, 0.22, top - floor), "cat", 0.06)
    k.path([(-3.4, y0, top), (-3.4, y0, 8.3), (-3.1, y0, 8.75), (3.1, y0, 8.75), (3.4, y0, 8.3), (3.4, y0, top)], 0.13, "krom", 7)
    k.path([(-3.4, y0, 6.8), (3.4, y0, 6.8)], 0.1, "krom", 6)

    r = WHEEL_R
    k.lathe(
        (0, 0, 0),
        [(-0.45, 0, "gelap"), (-0.45, r * 0.62, "ban"), (-0.45, r * 0.9, "ban"), (-0.3, r, "ban"), (0.3, r, "ban"), (0.45, r * 0.9, "ban"),
         (0.42, r * 0.66, "velg"), (0.34, r * 0.6, "velg"), (0.2, r * 0.5, "velg"), (0.3, r * 0.34, "velg"), (0.38, r * 0.2, "krom"), (0.5, r * 0.15, "krom"), (0.52, 0, "krom")],
        20, "roda",
    )
    wheel = k.join("roda", "pikap_roda")
    body = k.join("badan", "pikap_badan")
    boost = {"pelat": 2.6, "gelap": 0.5, "dalam": 0.6, "jok": 0.6, "krom": 0.7, "bak": 0.7}
    finish("pikap", k, [body, wheel], boost)


# ============================================================================================= motorbike
MOTOR = ["hitam", "merah", "panel", "plastik", "abu", "jok", "mesin", "besi", "krom", "knalpot", "peredam", "lampu", "lampu_rem", "sein", "karet", "ban", "velg", "cakram", "kaca", "pelat"]
K = 3.6  # studs per metre of the base file
MIDDLE = (1.055, 0.0357)
FRONT, REAR = (1.803, 0.305), (0.409, 0.3165)
GROUPS = {
    "hitam": "46 71 72 29 31 43 38 61",
    "merah": "32 44 48 68",
    "panel": "25 42",
    "plastik": "15 34 16 65 73 57 62 28 55 6 26 35 58 64",
    "abu": "51 66 12 21 77 78 79 27 22 63",
    "jok": "60 74",
    "mesin": "11 24 39 7 37",
    "besi": "10 30 53 14 36 59 69",
    "krom": "13 41 18 3 45",
    "knalpot": "40 8",
    "peredam": "20 52",
    "lampu": "50",
    "lampu_rem": "49 67 75",
    "karet": "19 4 23 5",
}
NARROW = set("14 36 46 71 72 51 66 12 21 10 30 53 45 59 69 20 52".split())  # moved outwards to clear a fatter tyre


def outward(bm):
    """The base is loose single-sided sheets: turn each to the side that can be seen, and double the ones seen from both."""
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0004 * K)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.faces.ensure_lookup_table()
    tree = BVHTree.FromBMesh(bm)
    rays = []
    for i in range(40):
        z = 1 - (i + 0.5) / 40
        t = i * 2.39996
        rays.append(V((math.cos(t) * math.sqrt(1 - z * z), math.sin(t) * math.sqrt(1 - z * z), z)))

    def seen(f, sign):
        nrm = f.normal * sign
        q = nrm.to_track_quat("Z", "Y")
        p = f.calc_center_median() + nrm * 0.004
        return sum(tree.ray_cast(p, q @ r)[0] is None for r in rays) / len(rays)

    score = {f: (seen(f, 1), seen(f, -1)) for f in bm.faces}
    done, twice = set(), []
    for f in bm.faces:
        if f in done:
            continue
        island, stack = [], [f]
        done.add(f)
        while stack:
            g = stack.pop()
            island.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in done:
                        done.add(h)
                        stack.append(h)
        plus = sum(score[g][0] * g.calc_area() for g in island)
        minus = sum(score[g][1] * g.calc_area() for g in island)
        if minus > plus:
            bmesh.ops.reverse_faces(bm, faces=island)
        twice += [g for g in island if min(score[g]) > 0.12]
    copy = bmesh.ops.duplicate(bm, geom=twice)["geom"]
    bmesh.ops.reverse_faces(bm, faces=[g for g in copy if isinstance(g, bmesh.types.BMFace)])
    print("DOUBLED", len(twice), "of", len(score))


def motor():
    bpy.ops.import_scene.fbx(filepath=os.path.join(HERE, "refs", "motor_base.fbx"))
    k = Kit(MOTOR)
    paint_of = {g: name for name, gs in GROUPS.items() for g in gs.split()}
    parts = {"badan": bmesh.new(), "depan": bmesh.new(), "belakang": bmesh.new()}
    for ob in [o for o in bpy.data.objects if o.type == "MESH"]:
        if not ob.name.startswith("Group_"):  # a person for scale
            continue
        g = ob.name.split("_")[1]
        if g in ("9", "56"):  # paper-thin brake discs: ours are below
            continue
        part = {"47": "depan", "54": "depan", "33": "belakang", "70": "belakang"}.get(g, "badan")
        bm = parts[part]
        verts = []
        for v in ob.data.vertices:
            p = ob.matrix_world @ v.co
            wide = 1.9 if part != "badan" else 2.0 if g in NARROW else 1.25
            verts.append(bm.verts.new(((p.y - MIDDLE[1]) * K * wide, -(p.x - MIDDLE[0]) * K, p.z * K)))
        for f in ob.data.polygons:
            if len(set(f.vertices)) < 3:
                continue
            try:
                face = bm.faces.new([verts[i] for i in f.vertices])
            except ValueError:
                continue
            name = paint_of.get(g)
            if part != "badan":
                hub = FRONT if part == "depan" else REAR
                c = ob.matrix_world @ f.center
                r = math.hypot(c.x - hub[0], c.z - hub[1])
                name = "ban" if r > 0.232 else "velg"
            face.material_index = MOTOR.index(name)
    for ob in [o for o in bpy.data.objects]:
        bpy.data.objects.remove(ob)
    for name, bm in parts.items():
        outward(bm)
        k.add(bm, name)

    # what the base lacks
    for s in (-1, 1):
        k.path([(s * 0.62, -1.32, 4.05), (s * 0.85, -1.2, 4.6), (s * 1.12, -1.22, 4.86)], 0.045, "plastik", 6)
        k.box((s * 1.2, -1.24, 5.02), (0.56, 0.15, 0.36), "plastik", 0.075, 3)
        k.box((s * 1.2, -1.15, 5.02), (0.45, 0.03, 0.26), "kaca", 0.012, 1)
        k.box((s * 0.6, -2.13, 3.28), (0.2, 0.3, 0.16), "sein", 0.05, 2, Matrix.Rotation(-0.5, 3, "X"))
        k.box((s * 0.36, 3.3, 2.68), (0.16, 0.3, 0.16), "sein", 0.05)
        k.rod((s * 0.3, 0.95, 1.22), (s * 1.0, 0.95, 1.22), 0.07, "karet", 6)  # passenger pegs
        k.path([(s * 0.44, 1.75, 3.0), (s * 0.5, 2.2, 3.3), (s * 0.4, 3.1, 3.48), (0, 3.25, 3.5)], 0.06, "krom", 6)
    k.box((0, 3.62, 2.2), (0.95, 0.05, 0.46), "pelat", 0, rot=Matrix.Rotation(0.35, 3, "X"))
    k.box((0, -2.12, 3.5), (0.8, 0.05, 0.27), "pelat", 0, rot=Matrix.Rotation(-0.35, 3, "X"))
    for part, hub in (("depan", FRONT), ("belakang", REAR)):  # axle ends
        y, z = -(hub[0] - MIDDLE[0]) * K, hub[1] * K
        k.rod((-0.34, y, z), (0.34, y, z), 0.13, "krom", 10, part)
        k.lathe((-0.2, y, z), [(-0.03, 0, "cakram"), (-0.03, 0.42, "cakram"), (0.03, 0.42, "cakram"), (0.03, 0, "cakram")], 18, part)
    objects = [k.join("badan", "motor_badan"), k.join("depan", "motor_roda_depan"), k.join("belakang", "motor_roda_belakang")]
    boost = {"panel": 1.5, "pelat": 2.2, "merah": 1.2, "ban": 0.6, "plastik": 0.7, "abu": 0.7, "besi": 0.7}
    finish("motor", k, objects, boost)


# ============================================================================================= atlas and export
def bake_pass(objects, image, build):
    for m in {s.material for o in objects for s in o.material_slots}:
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        em = nt.nodes.new("ShaderNodeEmission")
        nt.links.new(em.outputs[0], out.inputs[0])
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image
        nt.nodes.active = tex
        build(nt, em, m)
    bpy.ops.object.bake(type="EMIT", margin=12, margin_type="EXTEND", use_clear=True)
    px = np.empty(BAKE * BAKE * 4, np.float32)
    image.pixels.foreach_get(px)
    return px.reshape(BAKE, BAKE, 4)


def finish(name, kit, objects, boost, plain=()):
    for ob in objects:
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        m = ob.modifiers.new("t", "TRIANGULATE")
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(32))
        w = ob.modifiers.new("w", "WEIGHTED_NORMAL")
        w.keep_sharp = True
        ob.modifiers.move(len(ob.modifiers) - 1, 0)
        for m in list(ob.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
        while ob.data.uv_layers:
            ob.data.uv_layers.remove(ob.data.uv_layers[0])
        ob.data.uv_layers.new(name="UVMap")
    for ob in objects:
        ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=0.0)
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    for ob in objects:
        uv = ob.data.uv_layers[0].data
        for f in ob.data.polygons:
            s = boost.get(kit.names[f.material_index], 1)
            if name != "motor" and kit.names[f.material_index] == "cat" and f.normal.y < -0.9:
                s = 1.4
            for i in f.loop_indices:
                uv[i].uv = uv[i].uv * s  # islands never mix paints here except where the scale is equal enough
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=0.004, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")

    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    image = bpy.data.images.new("pass", BAKE, BAKE, alpha=True, float_buffer=True)
    image.colorspace_settings.name = "Non-Color"

    def position(nt, em, _):
        g = nt.nodes.new("ShaderNodeNewGeometry")
        nt.links.new(g.outputs["Position"], em.inputs[0])

    def normal(nt, em, _):
        g = nt.nodes.new("ShaderNodeNewGeometry")
        nt.links.new(g.outputs["Normal"], em.inputs[0])

    def number(nt, em, m):
        em.inputs[0].default_value = ((kit.names.index(m.name) + 1) / 64, 0, 0, 1)

    def shade(nt, em, _):
        ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
        ao.only_local = True
        ao.samples = 16
        ao.inputs["Distance"].default_value = 1.6 if name != "motor" else 0.7
        nt.links.new(ao.outputs["AO"], em.inputs[0])

    sc.cycles.samples = 1
    p = bake_pass(objects, image, position)[..., :3].copy()
    n = bake_pass(objects, image, normal)[..., :3].copy()
    i = np.rint(bake_pass(objects, image, number)[..., 0] * 64).astype(int) - 1
    sc.cycles.samples = 12
    ao = bake_pass(objects, image, shade)[..., 0].copy()
    passes = os.path.join(os.environ.get("KENDARAAN_PASSES") or tempfile.gettempdir(), f"kendaraan_{name}.npz")
    np.savez(passes, p=p, n=n, i=i, ao=ao, names=kit.names)
    file = os.path.join(HERE, "textures", name + ".png")
    for colour in [None, "biru", "hijau", "kuning", "putih", "ungu"] if name != "angkot" else [None]:  # Config/Garasi, `cat`
        target = file if colour is None else file.replace(".png", f"_{colour}.png")
        subprocess.run(["python", os.path.join(HERE, "paint.py"), name, passes, target] + ([colour] if colour else []), check=True)

    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = True
    nt = mat.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(file)
    bsdf = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.45
    nt.links.new(tex.outputs[0], bsdf.inputs["Base Color"])
    table_file = os.path.join(HERE, "parts.json")
    table = json.load(open(table_file)) if os.path.exists(table_file) else {}
    clear = bpy.data.materials.new("kaca")  # no picture: Studio gives it its colour and makes it see-through
    for ob in plain:
        bpy.context.view_layer.objects.active = ob
        ob.modifiers.new("t", "TRIANGULATE")
        bpy.ops.object.modifier_apply(modifier="t")
        ob.select_set(True)
    for ob in [*objects, *plain]:
        ob.data.materials.clear()
        ob.data.materials.append(clear if ob in plain else mat)
        ob.data.polygons.foreach_set("material_index", [0] * len(ob.data.polygons))
        co = [v.co for v in ob.data.vertices]
        lo, hi = [[f(c[a] for c in co) for a in range(3)] for f in (min, max)]
        mid = [(a + b) / 2 for a, b in zip(lo, hi)]
        # Studio axes: x, up, ahead
        table[ob.name] = {
            "centre": [round(c, 4) for c in (mid[0], mid[2], -mid[1])],
            "size": [round(c, 4) for c in (hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1])],
            "tris": len(ob.data.polygons),
        }
        print("PART", ob.name, table[ob.name])
    json.dump(table, open(table_file, "w"), indent=1)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, name + ".glb"), export_format="GLB", use_selection=True)


if __name__ == "__main__":
    wanted = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else ["angkot", "motor"]
    for name in wanted:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        {"angkot": angkot, "motor": motor, "pikap": pikap}[name]()
