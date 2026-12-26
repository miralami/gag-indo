"""The far world around the village, painted once into the sky: a giant volcano, ranges, wooded ridges, rice terraces and mist.

    blender --background --factory-startup --python assets/langit/build_langit.py -- <out folder>     (the land, about a minute)
    python assets/langit/paint_langit.py <out folder>                                                 (air, mist, sky, six faces)

Real land in kilometres around an eye at 0,0: north is +Y, east is +X. It is drawn as a full circle, so nothing has an edge, and
it costs a phone nothing: a sky is never left out on low graphics (parts further than about 1400 studs are).
Azimuth is counted from north over east. The land of the game itself hides the lowest 4 to 7 degrees.
"""

import math
import os
import sys

import bpy
import numpy as np

OUT = sys.argv[sys.argv.index("--") + 1]
DRAFT = "draft" in sys.argv
AZ, RAD = (2304, 460) if DRAFT else (5120, 860)
WIDTH = 3072 if DRAFT else 8192
LOW, HIGH = -4.0, 26.0  # degrees of the picture
rng = np.random.default_rng(7)
PERM = np.concatenate([rng.permutation(256)] * 3)
GRAD = np.stack([np.cos(np.arange(256) * math.tau / 256), np.sin(np.arange(256) * math.tau / 256)], -1).astype(np.float32)


def noise(x, y, seed=0):
    x, y = np.asarray(x, np.float32) + seed * 17.31, np.asarray(y, np.float32) - seed * 9.77
    xi, yi = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32)
    xf, yf = x - xi, y - yi
    u, v = xf * xf * xf * (xf * (xf * 6 - 15) + 10), yf * yf * yf * (yf * (yf * 6 - 15) + 10)

    def corner(i, j):
        g = GRAD[PERM[PERM[(xi + i) & 255] + ((yi + j) & 255)] & 255]
        return g[..., 0] * (xf - i) + g[..., 1] * (yf - j)

    a, b = corner(0, 0) * (1 - u) + corner(1, 0) * u, corner(0, 1) * (1 - u) + corner(1, 1) * u
    return (a * (1 - v) + b * v) * 1.5


def fbm(x, y, octaves=6, seed=0, gain=0.5):
    out, amp, f = 0, 1, 1
    for o in range(octaves):
        out = out + amp * noise(x * f, y * f, seed + o)
        amp *= gain
        f *= 2.03
    return out


def ridged(x, y, octaves=7, seed=0, gain=0.52):
    """Sharp crests and valleys between them, as rain makes them."""
    out, amp, f, weight = 0, 1, 1, 1
    for o in range(octaves):
        n = (1 - np.abs(noise(x * f, y * f, seed + o) * 1.25)).clip(0, 1) ** 2
        out = out + n * amp * weight
        weight = (n * 1.7).clip(0, 1)
        amp *= gain
        f *= 2.07
    return out


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def place(azimuth, km):
    a = math.radians(azimuth)
    return math.sin(a) * km, math.cos(a) * km


# azimuth, distance, degrees over the horizon, foot radius (keep it well under the distance), crater, seed
VOLCANOES = [
    (17, 46, 20.5, 38, 2.6, 3),  # the giant
    (166, 40, 12.2, 25, 0.9, 11),  # two sisters in the south
    (188, 46, 11.0, 24, 0.0, 23),
    (282, 52, 11.0, 29, 1.2, 31),  # a far one in the west
]


def volcano(x, y, v):
    azimuth, km, degrees, foot, crater, seed = v
    cx, cy = place(azimuth, km)
    dx, dy = x - cx, y - cy
    r = np.hypot(dx, dy)
    ang = np.arctan2(dy, dx)
    h = km * math.tan(math.radians(degrees))
    q = r / (foot * (1 + 0.10 * noise(np.cos(ang) * 1.3, np.sin(ang) * 1.3, seed)))
    # steep on top, a long run-out at the foot
    body = h * (0.74 * np.exp(-2.55 * q) + 0.26 * (1 - q).clip(0, 1) ** 1.6) * smooth(1.06, 0.8, q)
    # barrancos: gullies that branch on the way down
    gully = 0
    for f, a, near, far in ((9, 1.0, 0.0, 0.5), (19, 0.8, 0.08, 0.75), (41, 0.55, 0.2, 1.0), (83, 0.35, 0.33, 1.1)):
        wob = 0.35 * noise(r * 0.35, ang * 3, seed + f)
        n = np.abs(noise(np.cos(ang + wob * 0.2) * f * 0.55, np.sin(ang + wob * 0.2) * f * 0.55, seed + f)) * 1.6
        gully = gully + a * (1 - n.clip(0, 1)) ** 1.6 * smooth(near, near + 0.12, q) * smooth(far, far * 0.55, q)
    body = body - h * 0.085 * gully * smooth(0.0, 0.1, q) * (1 - q).clip(0, 1)
    body = body + h * 0.018 * fbm(x * 0.9, y * 0.9, 5, seed) * smooth(1, 0.3, q)
    if crater:
        rim = crater * (1 + 0.25 * noise(np.cos(ang) * 2, np.sin(ang) * 2, seed + 5))
        top = h * (1 - 1.7 * crater / foot)
        body = np.minimum(body, top + 0.10 * h * noise(np.cos(ang) * 1.7, np.sin(ang) * 1.7, seed + 8) * 0.5)
        body = body - (1 - r / rim).clip(0, 1) * crater * 0.35
    return body.clip(0, None), q


def land():
    az = np.linspace(0, math.tau, AZ, endpoint=False, dtype=np.float32)
    rad = np.geomspace(3.2, 78, RAD).astype(np.float32)
    a, r = np.meshgrid(az, rad)
    x, y = np.sin(a) * r, np.cos(a) * r
    deg = np.degrees(a)
    wx, wy = x + 1.5 * fbm(x * 0.12, y * 0.12, 3, 51), y + 1.5 * fbm(x * 0.12, y * 0.12, 3, 52)

    def band(centre, half, wob=0.0, seed=0):
        c = centre * (1 + wob * noise(np.sin(a) * 2.2, np.cos(a) * 2.2, seed))
        return np.exp(-(((r - c) / half) ** 2))

    def up(low, high, seed, f=2.6):  # a height in degrees that wanders around the circle
        n = 0.5 + 0.5 * np.tanh(1.5 * noise(np.sin(a) * f, np.cos(a) * f, seed) + 0.35 * noise(np.sin(a) * f * 3, np.cos(a) * f * 3, seed + 1))
        return np.tan(np.radians(low + (high - low) * n)) * r

    crest = ridged(wx * 0.10, wy * 0.10, 7, 5, 0.46)
    fine = ridged(wx * 0.20, wy * 0.20, 7, 9, 0.44)
    # no thorns: a crest that wants to be much higher than its neighbours is worn down
    crest, fine = (1.15 * np.tanh(n / 1.15) for n in (crest, fine))
    z = 0.10 + 0.10 * fbm(x * 0.3, y * 0.3, 5, 2)
    # wooded ridges, close to far; the mist lies between them
    near = up(4.6, 7.6, 61, 1.6) * band(6.4, 1.5, 0.10, 71) * (0.72 + 0.20 * fine)
    mid = up(5.6, 9.2, 62, 1.8) * band(12.5, 2.6, 0.12, 72) * (0.66 + 0.24 * fine)
    back = up(6.4, 10.6, 63, 1.7) * band(21, 3.6, 0.10, 73) * (0.60 + 0.32 * crest)
    # the last ranges, blue
    far = up(7.4, 12.0, 64, 1.5) * band(40, 8, 0.08, 74) * (0.50 + 0.40 * crest)
    far = np.maximum(far, up(7.0, 11.0, 65, 2.2) * band(62, 9, 0.05, 75) * (0.52 + 0.38 * crest))
    # open country where a volcano wants to be seen down to its foot
    gap = np.ones_like(r)
    for v, wide in ((VOLCANOES[0], 26), (VOLCANOES[1], 17), (VOLCANOES[2], 12)):
        off = np.abs((deg - v[0] + 180) % 360 - 180)
        gap = gap * (0.42 + 0.58 * smooth(wide * 0.55, wide * 1.3, off))
    hills = np.maximum.reduce([near * (0.55 + 0.45 * gap), mid * gap, back * gap, far * gap])
    z = z + hills
    kind = np.zeros_like(r)  # 0 land, 1 volcano
    for v in VOLCANOES:
        body, q = volcano(x, y, v)
        soft = np.log(np.exp((z - body) * 3).clip(None, 1e30) + 1) / 3 + body
        z = np.where(z - body > 20, z, soft)
        kind = np.maximum(kind, smooth(0.75, 0.35, q) * (body > hills * 0.9))
    return x, y, z.astype(np.float32), r, kind, fine


def colours(x, y, z, r, kind, fine):
    gx = np.gradient(z, axis=1) / (r * math.tau / AZ)
    gy = np.gradient(z, axis=0) / np.gradient(r, axis=0)
    slope = np.hypot(gx, gy)

    def rgb(h):
        c = np.array([int(h[i : i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
        return c**2.2

    def mix(p, q, t):
        return p * (1 - t[..., None]) + q * t[..., None]

    blot = 0.5 + 0.5 * np.clip(fbm(x * 1.6, y * 1.6, 5, 33) * 1.4, -1, 1)
    wood = mix(rgb("2f5a24") + 0 * x[..., None], rgb("4f7f2c"), blot)
    # terraces: strips along the height lines, in every green and gold of rice
    step = z * 14 + 0.9 * fbm(x * 0.7, y * 0.7, 3, 35)
    field = np.floor(step) * 7.13 + np.floor(np.arctan2(x, y) * r * 1.7 + 0.6 * noise(x, y, 36)) * 3.7
    pick = (np.sin(field * 12.9898) * 43758.5453) % 1
    rice = mix(mix(rgb("7fae3a") + 0 * x[..., None], rgb("b9c04a"), smooth(0.35, 0.75, pick)), rgb("d3b45a"), smooth(0.8, 0.95, pick))
    rice = rice * (0.72 + 0.28 * smooth(0.0, 0.25, step % 1))[..., None]
    open_land = smooth(0.42, 0.16, slope) * smooth(-0.05, 0.25, fbm(x * 0.22, y * 0.22, 4, 37) + 0.12) * smooth(17, 11, r)
    col = mix(wood, rice, open_land)
    # a volcano: forest at the foot, then grass, then bare rock and ash with pale runnels
    top = z / (r * math.tan(math.radians(9)))
    grass = mix(rgb("55803a") + 0 * x[..., None], rgb("7b9150"), blot)
    rock = mix(rgb("6b625c") + 0 * x[..., None], rgb("9a8d80"), 0.5 + 0.5 * np.clip(fbm(x * 2.2, y * 2.2, 5, 39) * 1.6, -1, 1))
    lava = mix(wood, grass, smooth(0.45, 0.85, top + 0.25 * (blot - 0.5)))
    lava = mix(lava, rock, smooth(0.95, 1.30, top + 0.45 * (blot - 0.5) + 0.12 * slope))
    col = mix(col, lava, kind)
    return col, (1 - open_land) * (1 - smooth(0.8, 1.2, top) * kind)


def main():
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    x, y, z, r, kind, fine = land()
    col, woods = colours(x, y, z, r, kind, fine)
    # treetops: a rough edge on every wooded crest
    z = z + woods * r * math.radians(0.10) * (rng.random(z.shape, np.float32) ** 2) * smooth(24, 9, r)
    verts = np.stack([x, y, z], -1).reshape(-1, 3)
    i = np.arange(AZ * (RAD - 1), dtype=np.int32).reshape(RAD - 1, AZ)
    j = np.roll(i, -1, axis=1)
    quads = np.stack([i, j, j + AZ, i + AZ], -1).reshape(-1, 4)
    me = bpy.data.meshes.new("land")
    me.vertices.add(len(verts))
    me.vertices.foreach_set("co", verts.ravel())
    me.loops.add(quads.size)
    me.loops.foreach_set("vertex_index", quads[:, ::-1].ravel())
    me.polygons.add(len(quads))
    me.polygons.foreach_set("loop_start", np.arange(0, quads.size, 4, dtype=np.int32))
    me.update(calc_edges=True)
    me.polygons.foreach_set("use_smooth", np.ones(len(quads), bool))
    layer = me.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
    layer.data.foreach_set("color", np.concatenate([col, np.ones((*col.shape[:2], 1))], -1).astype(np.float32).ravel())
    ob = bpy.data.objects.new("land", me)
    sc = bpy.context.scene
    sc.collection.objects.link(ob)
    mat = bpy.data.materials.new("land")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out, dif, att = (nt.nodes.new(n) for n in ("ShaderNodeOutputMaterial", "ShaderNodeBsdfDiffuse", "ShaderNodeAttribute"))
    att.attribute_name = "paint"
    nt.links.new(att.outputs["Color"], dif.inputs["Color"])
    nt.links.new(dif.outputs[0], out.inputs[0])
    me.materials.append(mat)

    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle, sun.data.color = 4.2, 0.02, (1, 0.90, 0.74)
    from mathutils import Vector

    a, e = math.radians(108), math.radians(30)  # from the right when one looks at the giant
    sun.rotation_euler = Vector((-math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), -math.sin(e))).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (0.42, 0.62, 1.0, 1), 0.75

    cam = bpy.data.objects.new("eye", bpy.data.cameras.new("eye"))
    cam.data.type = "PANO"
    cam.data.panorama_type = "EQUIRECTANGULAR"
    cam.data.latitude_min, cam.data.latitude_max = math.radians(LOW), math.radians(HIGH)
    cam.data.longitude_min, cam.data.longitude_max = -math.pi, math.pi
    cam.data.clip_end = 500
    cam.location = (0, 0, 0.35)
    cam.rotation_euler = (math.pi / 2, 0, 0)  # the middle of the picture is north, east is to the right
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for kind_ in ("OPTIX", "CUDA", "HIP", "ONEAPI"):
        try:
            prefs.compute_device_type = kind_
            prefs.get_devices()
            if any(d.type == kind_ for d in prefs.devices):
                for d in prefs.devices:
                    d.use = d.type == kind_
                sc.cycles.device = "GPU"
                print("DEVICE", kind_)
                break
        except TypeError:
            continue
    sc.cycles.samples = 24 if DRAFT else 64
    sc.cycles.max_bounces = 2
    sc.cycles.use_denoising = False
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = WIDTH, round(WIDTH * (HIGH - LOW) / 360)
    sc.view_settings.view_transform = "Raw"
    sc.render.image_settings.file_format = "OPEN_EXR"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.image_settings.color_depth = "32"
    sc.render.filepath = os.path.join(OUT, "warna.exr")
    bpy.ops.render.render(write_still=True)
    # the same view once more, with the place of every point in it as its colour: paint_langit.py hangs the mist by it
    geo, em = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeEmission")
    nt.links.new(geo.outputs["Position"], em.inputs[0])
    nt.links.new(em.outputs[0], out.inputs[0])
    sc.cycles.samples = 1
    sc.cycles.pixel_filter_type = "BOX"
    sc.cycles.filter_width = 0.01
    sc.render.filepath = os.path.join(OUT, "tempat.exr")
    bpy.ops.render.render(write_still=True)
    for name in ("warna", "tempat"):  # numpy reads these without any help
        image = bpy.data.images.load(os.path.join(OUT, name + ".exr"))
        image.colorspace_settings.name = "Non-Color"
        px = np.empty(image.size[0] * image.size[1] * 4, np.float32)
        image.pixels.foreach_get(px)
        np.save(os.path.join(OUT, name + ".npy"), px.reshape(image.size[1], image.size[0], 4)[::-1].astype(np.float32))


main()
