# Tools in the hand (issue #29, PR 2)
Status: `UNVERIFIED` in Studio: a Blender render with block figures 4.3, 5.3 and 6.2 studs tall. Nothing is uploaded.

- Two hoes matching the tiers in `Config/Tools` (`bambu`, `baja`), a sickle, a watering can, a shouldered sack, and a hand tractor
  whose iron wheels are a separate mesh so they can turn. 68 to 292 triangles for hand tools, 1,148 for the tractor with wheels.
- The origin of each hand tool is the middle of the right-hand grip, but a Roblox MeshPart is
  centred on its own box: set `Tool.Grip` from the mesh middle to that origin.
  `boxes.json` lists the left hand, shoulder and axle points.
- Done before PR 1 (the five characters), which is still open.
- **Next:** upload `alat_tangan.glb` (@miralami); check grips on real R15 avatars; showing the tools and playing animations is
  code for the game-feel issue (Willy). Tiers `sprinkler` and `gerobak` have no model yet.
