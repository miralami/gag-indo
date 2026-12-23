"""Review renders from player eye height, with a 5.3-stud figure.

    blender --background assets/village_set3/village_set3.blend --python assets/village_set3/render_preview.py [-- shot ...]

Does not save the .blend. Writes preview/*.jpg. Stage helpers come from village_set2/render_preview.py.
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_src = os.path.join(HERE, "..", "village_set2", "render_preview.py")
_code = open(_src, encoding="utf-8").read()
_code = _code[: _code.index("def single(")]
S2 = {"__file__": os.path.abspath(_src), "__name__": "stage"}
exec(compile(_code, _src, "exec"), S2)
place, figure, house, append, slab, flat, lin = (S2[k] for k in ("place", "figure", "house", "append", "slab", "flat", "lin"))
scene, cam, GRASS = S2["scene"], S2["cam"], S2["GRASS"]
ASSETS = os.path.dirname(HERE)
OUT = os.path.join(HERE, "preview")
os.makedirs(OUT, exist_ok=True)
ARGS = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
STAGE = S2["STAGE"]
DIRT, ROAD = flat("dirt", "8a6a48"), flat("road", "6a6a70")
PASAR = os.path.join(ASSETS, "pasar_muka", "pasar_muka.blend")


def s_garden():
    slab(-12, 12, -8, 9, 0.02, DIRT)
    for i in range(3):
        for j in range(2):
            x, y = (i - 1) * 6.6, j * 6.6 - 1
            place("petak", x, y)
            if (i, j) == (1, 0):
                continue
            place("singkong_tumbuh" if i == 2 else "singkong", x, y, z=0.1)
    for s in (-1, 1):
        place("obor", s * 10.6, -6)
        for k in range(2):
            place("pagar_bambu", s * 11.2, k * 8.2 - 1.5, math.pi / 2)
    figure(0, -1)
    place("rumpun_semak", -13, 11)
    place("pohon_kamboja", 13, 11)


def s_tubers():
    slab(-6, 6, -6, 6, 0.01, DIRT)
    place("petak", 0, 0)
    place("singkong", 0, 0, z=0.1)
    figure(-4.6, -1)


def s_petak():
    slab(-8, 8, -8, 8, -0.01, DIRT)
    place("petak", 0, 0)
    place("petak", 6.5, 0)
    figure(-4.4, -1)


def s_props():
    place("drum_biru", -10, 0)
    place("gentong", -6.6, 0)
    place("tumpuk_karung", -2.6, 0)
    place("lapak_bunga", 4, -2)
    place("rumpun_semak", 4.5, 2.5)
    place("pagar_bambu", 13, 0)
    place("obor", 18.5, 0)
    figure(-13, 0)


def s_becak():
    place("becak", 0, 0, -math.pi / 2 + 0.55)
    place("pohon_kamboja", 10, 4)
    figure(-7, 0)


def s_pos():
    place("pos_ronda")
    house(36, 3)
    figure(-4, -14)
    figure(10.4, 4.9, 1.2)
    place("rumpun_semak", -22, -3)
    place("pohon_kamboja", -23, 6)
    place("drum_biru", 18.5, -9)


def s_gapura():
    slab(-7, 7, -60, 60, 0.03, ROAD)
    place("gapura")
    house(34, 8)
    house(-34, 8)
    figure(5, -5)
    for s in (-1, 1):
        for k in range(2):
            place("pagar_bambu", s * (19 + 8.2 * k), -1)
        place("lapak_bunga", s * 12, -5)


def s_side():
    append(PASAR, Matrix.Identity(4))
    place("pasar_samping", 52.0, -1.0)
    place("pasar_samping", -52.0, -1.0, math.pi)
    slab(54.5, 66, -44, 44, 0.02, DIRT)
    figure(59, -30)
    figure(57, -9)
    figure(10, -48)


def s_side_only():
    place("pasar_samping")
    house(2, 58)
    figure(6, -20)
    figure(5, 4)


def s_tree():
    place("pohon_kamboja", 0, 0)
    place("obor", 9, -1)
    figure(-7, -2)


SHOTS = {
    "tree": (s_tree, (2, -27, 6), (1, 0, 6), 50, 900, 700),
    "garden": (s_garden, (2, -23, 12), (0, 1, 1.6), 50, 1200, 700),
    "tubers": (s_tubers, (1.5, -13, 6), (0, 0, 2.0), 40, 800, 700),
    "petak": (s_petak, (3, -12, 9), (1, 0, 0), 45, 1000, 600),
    "props": (s_props, (3, -23, 9), (3, 0, 1.5), 55, 1400, 560),
    "becak": (s_becak, (-3, -18, 7), (1.5, 0, 3.5), 50, 1100, 700),
    "pos": (s_pos, (-9, -43, 9), (7, 0, 8), 60, 1300, 720),
    "pos_front": (s_pos, (1, -30, 7), (0, 0, 7), 65, 1300, 720),
    "pos_cell": (s_pos, (19, -17, 8), (6, 3, 5), 55, 1100, 700),
    "gapura": (s_gapura, (4, -54, 7), (0, 0, 11), 60, 1300, 720),
    "gapura_phone": (s_gapura, (0, -90, 9), (0, 0, 11), 50, 1300, 600),
    "side": (s_side, (92, -52, 10), (48, -2, 9), 65, 1300, 720),
    "market_front": (s_side, (84, -122, 14), (14, -20, 13), 65, 1300, 660),
    "side_close": (s_side_only, (25, -34, 7), (0, -12, 9), 65, 1300, 720),
    "side_mid": (s_side_only, (30, 4, 8), (0, 16, 9), 70, 1300, 720),
}

for name, (fn, eye, target, fov, w, h) in SHOTS.items():
    if ARGS and name not in ARGS:
        continue
    for o in list(STAGE.objects):
        bpy.data.objects.remove(o)
    slab(-300, 300, -300, 300, -0.03, GRASS)
    fn()
    cam.location = eye
    cam.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    cam.data.angle = math.radians(fov)
    cam.data.clip_end = 2000
    scene.render.resolution_x, scene.render.resolution_y = w, h
    scene.render.filepath = os.path.join(OUT, name + ".jpg")
    bpy.ops.render.render(write_still=True)
    print("SHOT", name)
