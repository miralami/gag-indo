# `rumah_warga`: five village filler houses (own work, Blender)

**Status: `SEEN-IN-STUDIO`.** Uploaded as asset 76238953970050 (2026-12-24) and set up as templates in
`ServerStorage.WargaModels`; not placed in the map. `refs/` holds the owner's Gemini concept images that the
models follow.

![sheet](preview/sheet.jpg)

| Key | House | Size w x h x d (studs) | Triangles | MeshParts |
|---|---|---|---|---|
| A | rumah lama on stilts, lime wash, blue timber | 31 x 22 x 27 | 12.8k | 16 |
| B | green house, brick gable, round columns, pink kiosk | 31 x 22 x 27 | 12.7k | 27 |
| C | white house, two red gables, glossy red porch | 32 x 22 x 29 | 10.9k | 19 |
| D | unplastered brick, concrete canopy, lean-to, water tank | 36 x 22 x 26 | 13.2k | 16 |
| E | blue warung house, rusty red awning | 36 x 23 x 27 | 13.8k | 23 |

Sizes include yard details. The largest single mesh is under 8k triangles. All five are over the
2,000-triangle kit budget in `VISUAL_MASTER_PLAN.md`, mostly the 3D roof tiles; measure fps before
placing all 17.

Rebuild from the repository root (on the owner's machine Blender is the Steam copy):

```powershell
blender --background --factory-startup --python assets/rumah_warga/build_rumah_warga.py
blender --background assets/rumah_warga/rumah_warga.blend --python assets/rumah_warga/render_preview.py
```

## Studio import

1. `python tools/model_upload.py assets/rumah_warga/rumah_warga.glb jd_rumah_warga "..."` makes a new
   permanent asset: only after the models change.
2. Insert it into `ServerStorage` as `ImportWarga` and run `tools/studio/warga_install.luau` in Edit.
   It sets colours, materials, pivots (front faces -Z) and the collider boxes.

The motorbike in reference E is not part of the model: park the game's own there.
