-- Prints tools/studio/village_plan.luau as JSON, for the Python and Blender scripts: lune run tools/studio/plan_json.luau [plan file]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local plan =
	luau.load(fs.readFile(process.args[1] or "tools/studio/village_plan.luau"), { debugName = "village_plan" })()
-- sparse or integer-keyed tables that are not lists become string keys
local function clean(v)
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = clean(x)
	end
	return out
end
print(serde.encode("json", clean(plan)))
