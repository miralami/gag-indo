--!strict
-- Where the pieces of a walking chicken go: assets/ayam_jalan/parts.json, written by its build script (the spec checks
-- they agree). Studs at scale 1; y up, front +Z, origin = centre of the base. The meshes are in ChickenMesh, named
-- <kind>_badan (body) and <kind>_telapak (foot); every leg is made of ayam_tulang (bone). The `centre` of a foot is counted
-- from its ankle, `mata_kaki` is the ankle's height, `tulang` a bone's width, `pinggul` the hips.

export type Box = { size: { number }, centre: { number } }
export type Hip = { at: { number }, yaw: number, side: number }
export type Parts = { badan: Box, telapak: Box, mata_kaki: number, tulang: number, pinggul: { Hip } }

local ChickenParts: { [string]: Parts } = {
	ayam_jago = {
		badan = { size = { 0.9983, 1.7277, 2.2305 }, centre = { 0, 1.2361, -0.246 } },
		telapak = { size = { 0.3119, 0.0726, 0.4297 }, centre = { 0, -0.0045, 0.0406 } },
		mata_kaki = 0.0545,
		tulang = 0.0817,
		pinggul = {
			{ at = { -0.2089, 0.545, -0.0272 }, yaw = 0, side = -1 },
			{ at = { 0.2089, 0.545, -0.0272 }, yaw = 0, side = 1 },
		},
	},
	ayam_betina = {
		badan = { size = { 1.2385, 1.3271, 1.8816 }, centre = { 0, 0.9364, -0.0277 } },
		telapak = { size = { 0.3604, 0.0839, 0.4965 }, centre = { 0, -0.0052, 0.0469 } },
		mata_kaki = 0.063,
		tulang = 0.0945,
		pinggul = {
			{ at = { -0.2099, 0.3568, -0.0525 }, yaw = 0, side = -1 },
			{ at = { 0.2099, 0.3568, -0.0525 }, yaw = 0, side = 1 },
		},
	},
	-- one body mesh with two chicks, each turned its own way
	anak_ayam = {
		badan = { size = { 1.5044, 0.7, 0.9992 }, centre = { -0.0105, 0.45, 0.064 } },
		telapak = { size = { 0.05, 0.05, 0.16 }, centre = { 0, 0, 0.06 } },
		mata_kaki = 0.025,
		tulang = 0.05,
		pinggul = {
			{ at = { -0.5829, 0.14, -0.155 }, yaw = -0.4, side = -1 },
			{ at = { -0.4171, 0.14, -0.085 }, yaw = -0.4, side = 1 },
			{ at = { 0.3733, 0.14, 0.227 }, yaw = 0.55, side = -1 },
			{ at = { 0.5267, 0.14, 0.133 }, yaw = 0.55, side = 1 },
		},
	},
}

return ChickenParts
