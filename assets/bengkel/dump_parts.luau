-- Writes the parts of src/shared/Bengkel.luau as JSON for render_preview.py: lune run assets/bengkel/dump_parts.luau <out.json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Bengkel = require("../../src/shared/Bengkel")
fs.writeFile(process.args[1], serde.encode("json", { parts = Bengkel.parts(), bike = Bengkel.BIKE }))
