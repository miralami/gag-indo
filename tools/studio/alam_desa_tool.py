"""Pack the installer of issue #30 into one model file for Studio (needs rojo).

    python tools/studio/alam_desa_tool.py      writes tools/studio/alam_desa.rbxm (not committed)

In Studio, Edit mode: right-click ServerStorage > Insert from File > that file. Then see village_alam.luau.
Nothing goes through a Rojo sync, so it does not get in the way of whoever is syncing.
"""
import json
import os
import struct
import subprocess
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FILES = {"alam_desa": "ImportAlam", "pohon_variasi": "ImportPohon", "sawah": "ImportSawah", "halaman": "ImportHalaman",
         "ruko_samping": "ImportRuko", "pasar_dalam": "ImportPasarDalam", "pasar_muka": "ImportPasarMuka",
         "halaman_pasar": "ImportHalamanPasar", "pasar_jauh": "ImportPasarJauh"}
MODULES = {"VillagePlanTool": "village_plan_d", "VillageBuildTool": "village_build", "VillageHorizonTool": "village_horizon",
           "VillageSawahTool": "village_sawah", "VillageInstallTool": "village_install", "VillageAlamTool": "village_alam"}


def meshes(path):
    data = open(path, "rb").read()
    doc = json.loads(data[20 : 20 + struct.unpack("<I", data[12:16])[0]])
    for node in doc["nodes"]:
        if "mesh" in node:
            for i, prim in enumerate(doc["meshes"][node["mesh"]]["primitives"]):
                acc = doc["accessors"][prim["attributes"]["POSITION"]]
                yield node["name"] + ("" if i == 0 else str(i + 1)), acc["min"], acc["max"]


def row(values):
    return "{ " + ", ".join(f"{v:.4f}" for v in values) + " }"


def data_module():
    out = ["return {"]
    for name, slot in FILES.items():
        folder = os.path.join(ROOT, "assets", name)
        found = list(meshes(os.path.join(folder, name + ".glb")))
        boxes = json.load(open(os.path.join(folder, "boxes.json"), encoding="utf-8"))["colliders"]
        if isinstance(boxes, list):  # the market front: one list for all its meshes
            boxes = {found[0][0]: boxes}
        out += [f'\t{name} = {{', f'\t\timport = "{slot}",', "\t\tcentres = {"]
        out += [f"\t\t\t{k} = {row([(a + b) / 2 for a, b in zip(lo, hi)])}," for k, lo, hi in found]
        out += ["\t\t},", "\t\tsizes = {"]
        out += [f"\t\t\t{k} = {row([b - a for a, b in zip(lo, hi)])}," for k, lo, hi in found]
        out += ["\t\t},", "\t\tboxes = {"]
        out += [f"\t\t\t{k} = {{ " + ", ".join(row([*b["size"], *b["centre"]]) for b in v) + " }," for k, v in boxes.items()]
        out += ["\t\t},", "\t},"]
    return "\n".join(out + ["}"]) + "\n"


def main():
    with tempfile.TemporaryDirectory(dir=HERE) as tmp:
        with open(os.path.join(tmp, "data.luau"), "w", encoding="utf-8") as f:
            f.write(data_module())
        tree = {"$className": "Folder", "AlamData": {"$path": "data.luau"}}
        tree.update({k: {"$path": f"../{v}.luau"} for k, v in MODULES.items()})
        project = os.path.join(tmp, "default.project.json")
        json.dump({"name": "AlamDesaTool", "tree": tree}, open(project, "w"))
        subprocess.check_call(["rojo", "build", project, "-o", os.path.join(HERE, "alam_desa.rbxm")])


if __name__ == "__main__":
    main()
