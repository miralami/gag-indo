--!strict
-- Where a player can sit in the village: benches, stools and lesehan (sitting on a mat or a bamboo floor). Plain numbers
-- and no Roblox API, so it runs in Lune. Server World/DudukService puts the seats there, client World/Lesehan crosses
-- the legs of whoever sits on a floor.

local LobbySeats = require(script.Parent.LobbySeats)

export type Spot = { at: { number }, yaw: number, floor: boolean? }

local Duduk = {}

Duduk.ENABLED = true
Duduk.TAG = "Lesehan" -- on a seat that is a floor
Duduk.REACH = 6

-- `at` is the top of the seat in the frame of the model with this name: x right, y up, z towards its front, in studs.
-- `yaw` is where the sitter looks: 0 to the model's front, 90 to its +x. Numbers from the build scripts in assets/.
local SPOTS: { [string]: { Spot } } = {
	pos_ronda = {
		-- the three cushions round the card game
		{ at = { -6.6, 1.75, 1.4 }, yaw = 90, floor = true },
		{ at = { -3.2, 1.75, -0.7 }, yaw = 0, floor = true },
		{ at = { -3, 1.75, 4.2 }, yaw = 180, floor = true },
		-- the bench along the left wall
		{ at = { -13.5, 2.9, -1.2 }, yaw = 90 },
		{ at = { -13.5, 2.9, -3.4 }, yaw = 90 },
		{ at = { -13.5, 2.9, -5.6 }, yaw = 90 },
	},
	saung = {
		-- clear of the villagers who sit at (-1.6, 0) and (0, 2.6), tools/studio/village_plan_d.luau
		{ at = { 3.4, 2.4, -2.2 }, yaw = 270, floor = true }, -- the cushion
		{ at = { 0.6, 1.8, -2.4 }, yaw = 0, floor = true },
		-- on the front edge, legs hanging
		{ at = { -3.2, 1.8, 3.9 }, yaw = 0 },
		{ at = { 3.2, 1.8, 3.9 }, yaw = 0 },
	},
	bangku = {
		{ at = { -2.2, 1.8, 0 }, yaw = 0 },
		{ at = { 0, 1.8, 0 }, yaw = 0 },
		{ at = { 2.2, 1.8, 0 }, yaw = 0 },
	},
	halte = {
		{ at = { -4.8, 2.43, -1.8 }, yaw = 0 },
		{ at = { -2.4, 2.43, -1.8 }, yaw = 0 },
		{ at = { 2.4, 2.43, -1.8 }, yaw = 0 },
		{ at = { 4.8, 2.43, -1.8 }, yaw = 0 },
	},
	meja_warung = {
		{ at = { -2.3, 2.09, 0.95 }, yaw = 90 },
		{ at = { 2.3, 2.09, -0.75 }, yaw = 270 },
	},
	Hub_warung = {
		{ at = { 7.8, 3.1, 3.7 }, yaw = 0 },
		{ at = { 11.4, 3.1, 3.7 }, yaw = 0 },
		-- the three stools, facing the table
		{ at = { 4.6, 3.2, 9.4 }, yaw = 120 },
		{ at = { 7.8, 3.2, 10.4 }, yaw = 169 },
		{ at = { 11.2, 3.2, 9.8 }, yaw = 227 },
	},
	Hub_pakrt = {
		-- sofa
		{ at = { 12.2, 3.1, 4.4 }, yaw = 0 },
		{ at = { 14.1, 3.1, 4.4 }, yaw = 0 },
		-- lesehan with the chess board
		{ at = { 14.2, 1.8, 15.1 }, yaw = 90, floor = true },
		{ at = { 20.2, 1.8, 15.1 }, yaw = 270, floor = true },
	},
	Hub_polsek = {
		{ at = { -3.2, 4, 2.3 }, yaw = 0 }, -- the very comfortable chair
	},
	-- the front of these houses is -Z
	RumahWarga_C = {
		{ at = { 6.46, 3.65, -2.8 }, yaw = 180 },
		{ at = { 2.46, 3.65, -2.8 }, yaw = 180 },
	},
	RumahWarga_E = {
		{ at = { 11.9, 3.65, -2.7 }, yaw = 180 },
		{ at = { 8.7, 3.65, -2.7 }, yaw = 180 },
		{ at = { -5.1, 1.85, -11.3 }, yaw = 180 },
		{ at = { -9.9, 1.85, -11.3 }, yaw = 180 },
	},
}
for name, spots in LobbySeats do -- the lobby's own models
	SPOTS[name] = spots
end
Duduk.SPOTS = SPOTS

-- A model's attribute "Terisi" says which of its places villagers sit on: "1:R7_petani:lesehan+makan;3:...". Those are not for players.
function Duduk.taken(text: any): { [number]: { rig: string, pose: string } }
	local list = {}
	if type(text) == "string" then
		for index, rig, pose in string.gmatch(text, "(%d+):([%w_]+):([%l%+]+)") do
			list[tonumber(index) :: number] = { rig = rig, pose = pose }
		end
	end
	return list
end

return Duduk
