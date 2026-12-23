"""Prints the middle of every mesh in a GLB as a Luau table, for tools/studio/village_install.luau.

    python tools/studio/glb_centres.py assets/village_set2/village_set2.glb [boxes.json]

With a boxes.json it also prints the colliders: { width, height, depth, x, y, z } per model.
"""
import json
import struct
import sys

data = open(sys.argv[1], "rb").read()
size = struct.unpack("<I", data[12:16])[0]
doc = json.loads(data[20 : 20 + size])
out = []
for node in doc["nodes"]:
    if "mesh" not in node:
        continue
    # Roblox splits a mesh with two materials into <name> and <name>2, in this order
    for i, prim in enumerate(doc["meshes"][node["mesh"]]["primitives"]):
        acc = doc["accessors"][prim["attributes"]["POSITION"]]
        move = node.get("translation", [0, 0, 0])
        middle = [(a + b) / 2 + m for a, b, m in zip(acc["min"], acc["max"], move)]
        out.append("%s%s={%.3f,%.3f,%.3f}" % (node["name"], "" if i == 0 else i + 1, *middle))
print("{" + ",".join(out) + "}")
if len(sys.argv) > 2:
    boxes = json.load(open(sys.argv[2], encoding="utf-8"))["colliders"]
    rows = []
    for name, items in boxes.items():
        rows.append(name + "={" + ",".join("{%g,%g,%g,%g,%g,%g}" % (*b["size"], *b["centre"]) for b in items) + "}")
    print("{" + ",".join(rows) + "}")
