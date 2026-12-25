-- Writes a workshop's parts as JSON for render_preview.py: lune run assets/bengkel/dump_parts.luau <out.json> [Bengkel|BengkelJadul]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")

local function load(name: string)
	-- the modules require each other the Roblox way
	return luau.load(fs.readFile(`src/shared/{name}.luau`), {
		debugName = name,
		environment = {
			script = { Parent = setmetatable({}, {
				__index = function(_, key)
					return key
				end,
			}) },
			require = load,
		},
	})()
end

local shop = load(process.args[2] or "Bengkel")
fs.writeFile(process.args[1], serde.encode("json", { parts = shop.parts(), bike = shop.BIKE, name = shop.MODEL }))
