"""Build the yard behind the Pasar Desa (issue #13, PR 3): loading dock, vegetable truck, motorbike parking, rubbish bin, handcart.

    blender --background --factory-startup --python assets/halaman_pasar/build_halaman_pasar.py

Writes halaman_pasar.blend, halaman_pasar.glb and boxes.json. 1 Blender unit = 1 stud, ground z = 0, front -Y.
The dock and the parking roof stand against the market's back wall: their origin is on the wall, y = 0. The rest has its origin in
the middle. One material: the atlas of assets/pasar_dalam, with the pieces of assets/ruko_samping. PLACES says where each one goes,
in the yard's frame: x as seen from behind the market, y away from the wall (negative).
"""

import json
import math
import os
import random

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))


def kit():
    path = os.path.join(HERE, "..", "ruko_samping", "build_ruko_samping.py")
    code = open(path, encoding="utf-8").read().rstrip()
    space = {"__file__": os.path.abspath(path), "__name__": "ruko_samping"}
    exec(compile(code[: -len("main()")], path, "exec"), space)
    return space


K = kit()
I, V = K["I"], K["V"]
(WOOD, DARK, ZINC, TILES, GREENS, HEAP, RED, WHITE, YELLOW, GREEN, BLUE, GREY, STEEL, CREAM, BLACK, ORANGE, BROWN, TAN, TEAL, CABBAGE, TOMATO, CARROT,
 EGGPLANT) = [K[k] for k in ("WOOD GDARK ZINC TILES GREENS HEAP RED WHITE YELLOW GREEN BLUE GREY STEEL CREAM BLACK ORANGE BROWN TAN TEAL CABBAGE TOMATO "
                             "CARROT EGGPLANT").split()]
CEMENT = I["WETFLOOR"]
COLLIDERS, BOARDS = {}, []
DOCK = 2.0  # height of the loading platform


def collide(item, x0, x1, y0, y1, z0, z1, name):
    COLLIDERS.setdefault(item, []).append({
        "name": name, "centre": [round((x0 + x1) / 2, 2), round((z0 + z1) / 2, 2), round(-(y0 + y1) / 2, 2)],
        "size": [round(x1 - x0, 2), round(z1 - z0, 2), round(y1 - y0, 2)]})


def board(item, x, y, z, w, h, tilt=0):
    """`tilt`: degrees the face leans back, as a windshield does."""
    BOARDS.append({"item": item, "centre": [round(x, 2), round(z, 2), round(-y, 2)], "size": [w, h], "facing": "+Z", "tilt": tilt})


def zinc_roof(m, x0, x1, zw, ze, reach, posts, item):
    """Lean-to of corrugated zinc from the wall, on timber posts."""
    n = 3
    for i in range(n):  # sheets, each a little lower than the last, so the edge is not one straight line
        a, b, d = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n, 0.1 * (i % 2)
        top = [V(a, -reach - d, ze + d), V(b, -reach - d, ze + d), V(b, -0.1, zw + d), V(a, -0.1, zw + d)]
        m.poly(top, ZINC, 8)
        m.poly([p - V(0, 0, 0.12) for p in reversed(top)], ZINC, 8)
    y = -reach + 0.9
    z = ze + 0.9 * (zw - ze) / reach - 0.15
    m.box(x0, x1, y - 0.2, y + 0.2, z - 0.55, z, DARK)
    m.box(x0, x1, -0.45, -0.1, zw - 0.75, zw - 0.2, DARK, skip="b")
    for k in range(5):
        x = x0 + 0.3 + (x1 - x0 - 0.6) * k / 4
        m.beam((x, -0.3, zw - 0.35), (x, -reach + 0.1, ze - 0.2), 0.25, WOOD)
    for x in posts:
        m.box(x - 0.55, x + 0.55, y - 0.55, y + 0.55, 0, 1.0, CEMENT, skip="d")
        m.box(x - 0.28, x + 0.28, y - 0.28, y + 0.28, 1.0, z - 0.55, WOOD, skip="du")
        for s in (-1, 1):
            if x0 < x + s * 1.5 < x1:
                m.beam((x, y, z - 2.0), (x + s * 1.4, y, z - 0.55), 0.2, WOOD)
        collide(item, x - 0.55, x + 0.55, y - 0.55, y + 0.55, 0, z, "tiang")


def cabbages(m, x, y, z, rng, tile=CABBAGE):
    K["tray"](m, x, y, z, 2.6, 1.9, WOOD, 1.1)
    K["pile"](m, x, y, z + 0.75, 2.3, 1.6, 0.8, tile, rng, 5, 0.45)


def bongkar_muat():
    m, rng, item = I["Mesh"](), random.Random(71), "bongkar_muat"
    x0, x1, deep = -10.0, 10.0, 8.5
    m.box(x0, x1, -deep, -0.05, 0, DOCK, CEMENT, skip="db", cell=16)
    collide(item, x0, x1, -deep, 0, 0, DOCK, "peron")
    for i in range(20):  # worn yellow and black edge
        a = x0 + i
        m.box(a, a + 1, -deep - 0.06, -deep + 0.35, DOCK - 0.45, DOCK + 0.03, YELLOW if i % 2 else BLACK, skip="dlrb")
    for x in (-4.2, 0.2):  # old tyres to park against
        m.torus((x, -deep - 0.25, 1.05), 0.62, 0.26, BLACK, axis="y", n=12)
    for k in range(4):  # steps on the side of the lane
        h = DOCK * (4 - k) / 4 - 0.02
        m.box(x1 + k * 0.9, x1 + (k + 1) * 0.9, -6.4, -2.0, 0, h, CEMENT, skip="d", cell=16)
        collide(item, x1 + k * 0.9, x1 + (k + 1) * 0.9, -6.4, -2.0, 0, h, "tangga")
    zinc_roof(m, x0 - 0.6, x1 + 0.6, 12.6, 10.6, 11.5, (-9.4, 9.4), item)
    # goods: one tidy stack of sacks, two trays, the big scale; the middle stays free to walk
    for row, (n, z) in enumerate(((3, 0), (2, 1), (1, 2))):
        for k in range(n):
            K["bag"](m, 6.6, -1.6 - (k + row * 0.5) * 1.75, DOCK + z * 0.82, (GREEN, BLUE, RED)[(k + row) % 3], lie=True)
    collide(item, 5.2, 8.0, -6.2, -0.7, DOCK, DOCK + 2.4, "karung")
    cabbages(m, -7.9, -1.7, DOCK, rng)
    cabbages(m, -7.9, -1.7, DOCK + 1.15, rng, CABBAGE)
    cabbages(m, -7.9, -4.0, DOCK, rng, TOMATO)
    collide(item, -9.3, -6.5, -5.1, -0.7, DOCK, DOCK + 2.2, "peti")
    m.box(2.2, 3.8, -2.4, -0.9, DOCK, DOCK + 0.35, BLUE)  # platform scale
    m.box(2.75, 3.25, -1.1, -0.8, DOCK + 0.35, DOCK + 3.6, BLUE, skip="d")
    m.tube([(3.0, -1.05, DOCK + 4.2), (3.0, -1.35, DOCK + 4.2)], 0.72, WHITE, 12)
    m.beam((3.0, -1.4, DOCK + 4.2), (3.35, -1.4, DOCK + 4.6), 0.08, RED)
    m.box(-5.2, 0.8, -0.35, -0.12, 0, 0.01, BLACK)
    # lamp under the roof
    m.beam((0, -5.0, 11.4), (0, -5.0, 9.7), 0.07, BLACK, skip="du")
    m.lathe((0, -5.0, 9.2), [(0, 0.95), (0.35, 0.5), (0.6, 0.12)], WHITE, 10, cap=False)
    # name board on the edge of the roof
    m.box(-4.6, 4.6, -11.75, -11.5, 10.2, 12.0, WOOD, cell=5)
    m.box(-4.4, 4.4, -11.8, -11.75, 10.35, 11.85, CREAM, skip="b")
    board(item, 0, -11.85, 11.1, 8.4, 1.3)
    return m


def wheel(m, x, y, r, w):
    m.tube([(x - w / 2, y, r), (x + w / 2, y, r)], r, BLACK, 14)
    s = 1 if x > 0 else -1
    m.tube([(x + s * w * 0.5, y, r), (x + s * (w * 0.5 + 0.05), y, r)], r * 0.55, STEEL, 10)
    m.tube([(x + s * w * 0.5, y, r), (x + s * (w * 0.5 + 0.18), y, r)], r * 0.18, GREY, 6)


def truk_sayur():
    """Small open truck, loaded with cabbages; its planks are painted, as every truck here."""
    m, rng, item = I["Mesh"](), random.Random(72), "truk_sayur"
    m.box(-2.4, 2.4, -7.4, 7.0, 1.5, 2.0, BLACK)  # frame
    for y in (-5.3, 4.2):
        for s in (-1, 1):
            wheel(m, s * 2.65, y, 1.3, 0.95)
    # cab
    m.box(-3.0, 3.0, -8.0, -3.3, 1.9, 4.6, YELLOW, skip="d")
    m.hexa([(-3.0, -7.7, 4.6), (3.0, -7.7, 4.6), (3.0, -3.3, 4.6), (-3.0, -3.3, 4.6),
            (-2.75, -6.7, 7.4), (2.75, -6.7, 7.4), (2.75, -3.4, 7.4), (-2.75, -3.4, 7.4)], YELLOW, skip="d")
    m.poly([(-2.65, -7.62, 4.85), (2.65, -7.62, 4.85), (2.5, -6.88, 7.05), (-2.5, -6.88, 7.05)], BLACK)  # dark glass, for the white letters
    for s in (-1, 1):
        q = [(s * 3.0, -7.0, 4.85), (s * 3.0, -3.9, 4.85), (s * 2.82, -3.9, 6.95), (s * 2.82, -6.3, 6.95)]
        m.poly(q if s > 0 else q[::-1], BLACK)
        m.box(s * 3.02 - 0.03, s * 3.02 + 0.03, -5.0, -4.3, 4.0, 4.2, BLACK)
        m.box(s * 2.1 - 0.5, s * 2.1 + 0.5, -8.12, -8.0, 3.0, 3.8, CREAM, skip="b")
        m.box(s * 2.75 - 0.18, s * 2.75 + 0.18, -8.12, -8.0, 3.0, 3.8, ORANGE, skip="b")
        m.beam((s * 3.0, -7.2, 5.4), (s * 3.7, -7.6, 5.6), 0.1, BLACK)
        m.box(s * 3.75 - 0.25, s * 3.75 + 0.25, -7.75, -7.6, 5.0, 6.1, BLACK)
    m.box(-1.4, 1.4, -8.1, -8.0, 3.0, 3.8, BLACK, skip="b")
    m.box(-3.1, 3.1, -8.35, -7.95, 1.6, 2.3, WHITE)
    m.box(-0.9, 0.9, -8.42, -8.35, 1.75, 2.2, BLACK, skip="b")  # number plate, blank
    # the game writes on the upper half of the windshield, as a sticker there
    board(item, 0, -7.18, 6.4, 4.4, 1.0, 18.6)
    # bed: floor, posts and painted planks
    m.box(-3.2, 3.2, -2.9, 7.4, 2.0, 2.4, WOOD)
    for s in (-1, 1):
        for y in (-2.7, 0.7, 4.0, 7.2):
            m.box(s * 3.2 - 0.14, s * 3.2 + 0.14, y - 0.16, y + 0.16, 2.0, 6.0, DARK, skip="d")
        for z, t in ((2.45, BLUE), (3.6, YELLOW), (4.75, RED)):
            m.box(s * 3.12 - 0.1, s * 3.12 + 0.1, -2.8, 7.3, z, z + 1.0, t, cell=14)
        for y in (-1.0, 2.35, 5.6):  # painted diamonds
            q = [(s * 3.24, y - 0.8, 4.1), (s * 3.24, y, 3.3), (s * 3.24, y + 0.8, 4.1), (s * 3.24, y, 4.9)]
            m.poly(q if s > 0 else q[::-1], WHITE)
    for z, t in ((2.45, BLUE), (3.6, YELLOW), (4.75, RED)):
        m.box(-3.1, 3.1, -2.85, -2.65, z, z + 1.0, t, cell=14)
    m.box(-3.1, 3.1, 7.4, 7.6, 1.0, 2.3, BLUE)  # tailgate, let down
    m.box(-3.0, 3.0, -2.6, 4.4, 2.4, 4.6, GREENS, skip="d")
    for i in range(4):
        for j in range(5):
            m.blob((-2.2 + i * 1.45 + rng.uniform(-0.15, 0.15), -2.0 + j * 1.45, 4.8 + rng.uniform(0, 0.35)), 0.85, CABBAGE if (i + j) % 3 else GREEN,
                   (1, 1, 0.85), 0.07, rng, 1)
    cabbages(m, -1.5, 6.0, 2.4, rng, CARROT)
    cabbages(m, 1.5, 6.0, 2.4, rng, EGGPLANT)
    collide(item, -3.2, 3.2, -8.3, -3.0, 0, 7.4, "kabin")
    collide(item, -3.3, 3.3, -3.0, 7.5, 0, 5.8, "bak")
    return m


def parkir_pasar():
    """Roof for five motorbikes, their bays painted on the floor, and the attendant's table."""
    m, item = I["Mesh"](), "parkir_pasar"
    x0, x1 = -9.0, 9.0
    zinc_roof(m, x0, x1, 9.6, 8.2, 10.2, (-8.4, 0, 8.4), item)
    for k in range(6):
        x = -8.5 + k * 3.4
        m.box(x - 0.1, x + 0.1, -9.0, -1.4, 0, 0.2, WHITE, skip="d")
    m.box(-4.4, 4.4, -10.5, -10.25, 7.9, 9.5, WOOD, cell=5)
    m.box(-4.2, 4.2, -10.55, -10.5, 8.05, 9.35, YELLOW, skip="b")
    board(item, 0, -10.6, 8.7, 8.0, 1.1)
    # attendant: parasol, table with the tin for the money, stool
    px, py = 12.2, -9.6
    m.lathe((px, py, 0), [(0, 0.9), (0.3, 0.8), (0.4, 0.12), (8.3, 0.1)], STEEL, 8)
    n = 8
    for i in range(n):
        a, b = i * math.tau / n, (i + 1) * math.tau / n
        p, q, top = V(px + 3.3 * math.cos(a), py + 3.3 * math.sin(a), 7.2), V(px + 3.3 * math.cos(b), py + 3.3 * math.sin(b), 7.2), V(px, py, 8.6)
        m.tri2(p, q, top, RED if i % 2 else WHITE)
    m.box(px - 1.3, px + 1.3, py + 0.6, py + 2.2, 2.6, 2.8, WOOD, cell=5)
    for dx in (-1.1, 1.1):
        for dy in (0.8, 2.0):
            m.box(px + dx - 0.1, px + dx + 0.1, py + dy - 0.1, py + dy + 0.1, 0, 2.6, WOOD, skip="du")
    m.lathe((px + 0.6, py + 1.4, 2.8), [(0, 0.3), (0.6, 0.3)], RED, 8)
    m.lathe((px - 0.3, py + 3.2, 0), [(0, 0.75), (1.45, 0.55), (1.6, 0.5)], BLUE, 7)
    collide(item, px - 1.3, px + 1.3, py - 0.4, py + 2.2, 0, 3, "meja parkir")
    return m


def bak_sampah():
    """Brick bin of the market, as full as they always are, and two drums. Its warning is written by the game."""
    m, rng, item = I["Mesh"](), random.Random(73), "bak_sampah"
    w, d, h = 4.4, 2.6, 3.4
    m.box(-w, w, d - 0.5, d, 0, h + 1.2, CEMENT, skip="d", cell=16)
    for s in (-1, 1):
        m.box(s * (w - 0.25) - 0.25, s * (w - 0.25) + 0.25, -d, d - 0.5, 0, h, CEMENT, skip="d", cell=16)
    m.box(-w, w, -d, -d + 0.45, 0, 1.5, CEMENT, skip="d", cell=16)
    m.hexa([(-w + 0.5, -d + 0.45, 0.1), (w - 0.5, -d + 0.45, 0.1), (w - 0.5, d - 0.5, 0.1), (-w + 0.5, d - 0.5, 0.1),
            (-w + 0.5, -d + 0.45, 1.5), (w - 0.5, -d + 0.45, 1.5), (w - 0.5, d - 0.5, 2.8), (-w + 0.5, d - 0.5, 2.8)], GREENS, skip="d")
    for i, (x, y, t) in enumerate(((-2.8, 0.9, BLACK), (-1.0, 1.2, BLUE), (0.9, 0.7, BLACK), (2.7, 1.1, WHITE), (-1.9, -0.8, WHITE), (0.1, -0.9, RED), (2.0, -0.8, BLACK))):
        z = 2.3 + (y + 1) * 0.35
        m.blob((x, y, z), 0.95, t, (1.05, 0.9, 0.8), 0.13, rng, 1)
        m.lathe((x, y, z + 0.6), [(0, 0.2), (0.35, 0.1), (0.55, 0.28)], t, 6)
    m.rbox((3.0, -0.9, 2.2), (1.7, 1.1, 1.0), TAN, 0.5)
    m.box(-3.2, 3.2, d - 0.62, d - 0.5, h - 0.35, h + 1.0, WHITE, skip="b")
    board(item, 0, d - 0.68, h + 0.33, 6.0, 1.1)
    for x, t in ((-6.0, BLUE), (-7.9, ORANGE)):
        m.lathe((x, 0.6, 0), [(0, 0.85), (1.1, 0.88), (1.2, 0.95), (1.3, 0.88), (2.7, 0.88)], t, 11, cap=False)
        m.lathe((x, 0.6, 2.3), [(0, 0.82), (0.5, 0.3)], GREENS, 8, cap=False)
        collide(item, x - 0.85, x + 0.85, -0.25, 1.45, 0, 2.7, "tong")
    collide(item, -w, w, -d, d, 0, h, "bak")
    return m


def gerobak_dorong():
    """Porter's handcart with three sacks."""
    m, item = I["Mesh"](), "gerobak_dorong"
    m.box(-1.8, 1.8, -2.6, 2.6, 1.75, 2.0, WOOD, cell=5)
    for s in (-1, 1):
        m.box(s * 1.75 - 0.08, s * 1.75 + 0.08, -2.6, 2.6, 2.0, 2.6, RED)
        m.beam((s * 1.5, 2.4, 1.85), (s * 1.3, 5.6, 2.9), 0.2, WOOD)
        wheel(m, s * 2.1, -0.3, 1.25, 0.35)
        m.beam((s * 1.4, 2.2, 1.75), (s * 1.4, 2.3, 0), 0.18, DARK)
    m.beam((-1.4, 5.5, 2.87), (1.4, 5.5, 2.87), 0.2, DARK)
    m.beam((-2.1, -0.3, 1.25), (2.1, -0.3, 1.25), 0.2, STEEL)
    for y, t in ((-1.5, GREEN), (0.4, BLUE)):
        K["bag"](m, 0, y, 2.0, t, lie=True)
    K["bag"](m, 0, -0.6, 2.8, RED, lie=True)
    collide(item, -2.3, 2.3, -2.7, 2.7, 0, 3.6, "gerobak")
    return m


ITEMS = [(bongkar_muat, 2600), (truk_sayur, 3600), (parkir_pasar, 900), (bak_sampah, 1500), (gerobak_dorong, 700)]
# x, y and turn in the yard's frame (seen from behind the market, the wall at y = 0)
PLACES = {"bongkar_muat": [34.5, 0, 0], "truk_sayur": [32.5, -16.6, 0], "parkir_pasar": [-29.5, 0, 0], "bak_sampah": [-50, -5.5, 0],
          "gerobak_dorong": [47.5, -11.5, 65]}
MOTORS = [[-29.5 - 6.8 + i * 3.4, -5.2, (0, 180, 0, 0, 180)[i]] for i in range(5) if i != 3]  # one bay is free
SLABS = [[-59.5, -40.5, -9.5, 0.4], [-40.5, 58.5, -18.5, 0.4], [20, 58.5, -27.5, -18.5]]  # cement: x0, x1, y0, y1
LAMPS = [[34.5, -5, 9.4], [-29.5, -5, 8.3]]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    stock, stats = K["atlas"]("pasar_dalam", "pasar_dalam"), {}
    for fn, limit in ITEMS:
        mesh = fn()
        I["make_object"](fn.__name__, mesh, [stock], bpy.context.scene.collection)
        size = [round(max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v), 1) for i in range(3)]
        stats[fn.__name__] = {"tris": mesh.tris(), "size_xyz": size}
        print(f"ITEM {fn.__name__} tris={mesh.tris()} {'OVER' if mesh.tris() > limit else 'ok'} size={size}")
    print("TOTAL", sum(s["tris"] for s in stats.values()))
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin", "colliders": COLLIDERS, "boards": BOARDS, "stats": stats,
                   "places": PLACES, "motors": MOTORS, "slabs": SLABS, "lamps": LAMPS}, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "halaman_pasar.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "halaman_pasar.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
