--!strict
-- RelKamera: the rail a film camera runs on (Config/Pembukaan). Pure numbers, no Instances: give it the keys of a shot and a
-- moment, and it says where the camera is, what it looks at, how wide the lens is and how far the camera leans over.
--
-- A key: `s` seconds from the start, or `t` as a share of the shot's length; `from`, `look`, `fov`, `roll` (degrees). What a key
-- leaves out stays as it was in the key before. `flow` runs through the keys without stopping at each (a flight).

export type Point = { number }
export type Key = { s: number?, t: number?, from: any?, look: any?, fov: number?, roll: number? }
export type View = { from: Point, look: Point, fov: number, roll: number }

local RelKamera = {}

local FOV = 55

local function when(key: Key, stay: number): number
	return key.s or (key.t or 0) * stay
end

-- Every key with everything filled in. `resolve` turns a name ("sopir") into a point, for keys that follow somebody.
local function full(keys: { Key }, index: number, resolve: (any) -> Point): View
	local from: any, look: any, fov: number?, roll: number? = nil, nil, nil, nil
	for i = index, 1, -1 do
		local key = keys[i]
		from, look = from or key.from, look or key.look
		fov, roll = fov or key.fov, roll or key.roll
	end
	return { from = resolve(from), look = resolve(look), fov = fov or FOV, roll = roll or 0 }
end

local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end

-- Catmull-Rom: through b and c, with a and d deciding the bend
local function bend(a: number, b: number, c: number, d: number, k: number): number
	return 0.5 * (2 * b + (c - a) * k + (2 * a - 5 * b + 4 * c - d) * k ^ 2 + (3 * b - a - 3 * c + d) * k ^ 3)
end

function RelKamera.at(keys: { Key }, seconds: number, stay: number, flow: boolean?, resolve: (any) -> Point): View
	local index = 1
	while index < #keys and when(keys[index + 1], stay) <= seconds do
		index += 1
	end
	local a = full(keys, index, resolve)
	if index == #keys then
		return a
	end
	local b = full(keys, index + 1, resolve)
	local start, stop = when(keys[index], stay), when(keys[index + 1], stay)
	local k = math.clamp((seconds - start) / math.max(stop - start, 1e-3), 0, 1)
	if not flow then
		k = k * k * (3 - 2 * k)
	end
	local out: View = { from = {}, look = {}, fov = mix(a.fov, b.fov, k), roll = mix(a.roll, b.roll, k) }
	local before = if flow and index > 1 then full(keys, index - 1, resolve) else a
	local after = if flow and index + 2 <= #keys then full(keys, index + 2, resolve) else b
	for axis = 1, 3 do
		if flow then
			out.from[axis] = bend(before.from[axis], a.from[axis], b.from[axis], after.from[axis], k)
			out.look[axis] = bend(before.look[axis], a.look[axis], b.look[axis], after.look[axis], k)
		else
			out.from[axis] = mix(a.from[axis], b.from[axis], k)
			out.look[axis] = mix(a.look[axis], b.look[axis], k)
		end
	end
	return out
end

-- The lens that keeps a subject `width` studs wide filling the picture from `distance`: the room stretches, the person does not.
function RelKamera.hold(width: number, distance: number): number
	return math.clamp(math.deg(2 * math.atan(width / 2 / math.max(distance, 0.1))), 5, 110)
end

return RelKamera
