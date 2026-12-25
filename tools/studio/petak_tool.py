"""Pack the swap of the garden beds into one model file for Studio (needs rojo; build assets/kebun first).

    python tools/studio/petak_tool.py      writes tools/studio/petak.rbxm (not committed)

In Studio, Edit mode: right-click ServerStorage > Insert from File > that file. Then see village_petak.luau.
"""
import json
import os
import re
import subprocess
import sys
import tempfile

from alam_desa_tool import HERE, ROOT, meshes, row

sys.path.insert(0, os.path.join(ROOT, "assets", "kebun"))
import layout as K  # noqa: E402

MODULES = {"VillageInstallTool": "village_install", "VillageAlamTool": "village_alam", "VillagePetakTool": "village_petak"}


def data_module():
    found = [m for m in meshes(os.path.join(ROOT, "assets", "kebun", "kebun.glb")) if re.match(r"(petak|liar)_\d|kebun_", m[0])]
    out = ["local kebun = require(script.Parent.KebunData)", "return {", "\tboxes = kebun.boxes,", "\tcentres = {"]
    out += [f"\t\t{k} = kebun.centres.{k}," for k, _, _ in found]  # in the file every mesh lies round its own middle
    out += ["\t},", "\tsizes = {"]
    out += [f"\t\t{k} = {row([b - a for a, b in zip(lo, hi)])}," for k, lo, hi in found]
    out += ["\t},", "\tareas = {"]
    out += [f"\t\tkebun_{k} = {row(s['size'])}," for k, s in K.SECTIONS.items()]
    out += ["\t},", "\twater = {"]
    out += [f"\t\tkebun_{k} = {{ " + ", ".join(row(a[1:]) for a in K.water_areas() if a[0] == k) + " }," for k in K.SECTIONS]
    return "\n".join(out + ["\t},", "}"]) + "\n"


def main():
    with tempfile.TemporaryDirectory(dir=HERE) as tmp:
        with open(os.path.join(tmp, "data.luau"), "w", encoding="utf-8") as f:
            f.write(data_module())
        tree = {"$className": "Folder", "PetakData": {"$path": "data.luau"}, "KebunData": {"$path": "../kebun_data.luau"}}
        tree.update({k: {"$path": f"../{v}.luau"} for k, v in MODULES.items()})
        project = os.path.join(tmp, "default.project.json")
        with open(project, "w", encoding="utf-8") as f:
            json.dump({"name": "PetakTool", "tree": tree}, f)
        subprocess.check_call(["rojo", "build", project, "-o", os.path.join(HERE, "petak.rbxm")])


if __name__ == "__main__":
    main()
