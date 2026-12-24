--!strict
-- Where the pieces of a walking chicken go: assets/ayam_jalan/parts.json, written by its build script (the spec checks
-- they agree). Studs at scale 1; y up, front +Z, origin = centre of the base. Meshes are named <kind>_badan and
-- <kind>_kaki. `centre` of a leg is counted from its hip.

export type Box = { size: { number }, centre: { number } }
export type Hip = { at: { number }, yaw: number, side: number }
export type Parts = { badan: Box, kaki: Box, pinggul: { Hip } }

local ChickenParts: { [string]: Parts } = {
	ayam_jago = {
		badan = { size = { 0.9983, 1.7277, 2.2305 }, centre = { 0, 1.2361, -0.246 } },
		kaki = { size = { 0.3119, 0.539, 0.4297 }, centre = { 0, -0.2618, 0.1314 } },
		pinggul = {
			{ at = { -0.2089, 0.545, -0.0272 }, yaw = 0, side = -1 },
			{ at = { 0.2089, 0.545, -0.0272 }, yaw = 0, side = 1 },
		},
	},
	ayam_betina = {
		badan = { size = { 1.2385, 1.3271, 1.8816 }, centre = { 0, 0.9364, -0.0277 } },
		kaki = { size = { 0.3604, 0.358, 0.4965 }, centre = { 0, -0.1621, 0.1519 } },
		pinggul = {
			{ at = { -0.2099, 0.3568, -0.0525 }, yaw = 0, side = -1 },
			{ at = { 0.2099, 0.3568, -0.0525 }, yaw = 0, side = 1 },
		},
	},
	-- one body mesh with two chicks, each turned its own way
	anak_ayam = {
		badan = { size = { 1.5044, 0.7, 0.9992 }, centre = { -0.0105, 0.45, 0.064 } },
		kaki = { size = { 0.05, 0.1441, 0.1847 }, centre = { 0, -0.0679, 0.0677 } },
		pinggul = {
			{ at = { -0.5829, 0.14, -0.155 }, yaw = -0.4, side = -1 },
			{ at = { -0.4171, 0.14, -0.085 }, yaw = -0.4, side = 1 },
			{ at = { 0.3733, 0.14, 0.227 }, yaw = 0.55, side = -1 },
			{ at = { 0.5267, 0.14, 0.133 }, yaw = 0.55, side = 1 },
		},
	},
}

return ChickenParts
