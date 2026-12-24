--!strict
-- The kentongan (slit drum) of the pos ronda: where it hangs and how one knock sounds. Plain numbers and no Roblox API,
-- so it runs in Lune. Server World/KentonganService puts the prompt there, client World/KentonganSound makes the noise.

local Kentongan = {}

Kentongan.ENABLED = true

-- Place in the frame of the model with this name (x right, y up, z towards its front), in studs; from pos_ronda() in
-- assets/village_set3/build_village_set3.py.
Kentongan.SPOTS = {
	pos_ronda = { -12.3, 5.6, 8.2 },
}

Kentongan.TAG = "Kentongan" -- on the part that sounds
Kentongan.HITS = "Pukulan" -- its attribute: how often it has been hit; every change is one knock
Kentongan.REACH = 9
Kentongan.PER_SECOND = 5 -- per player

-- The uploaded sound is a 24 second bed, so one knock is a cut from it: { from, to } in seconds. Each starts just
-- before a clean hit and stops before the next one (measured on assets/audio/out/kentongan.ogg).
Kentongan.SOUND = "kentongan" -- key in Config/Audio
Kentongan.KNOCKS = { { 0.79, 1.13 }, { 1.73, 2.14 }, { 9.92, 10.28 }, { 10.93, 11.24 } }
Kentongan.VOLUME = 1.6
Kentongan.HEARD_FULL, Kentongan.HEARD_UNTIL = 18, 220

-- The knock for hit number `count`: neighbouring hits differ, and every player hears the same one.
function Kentongan.knock(count: number): (number, number)
	local cut = Kentongan.KNOCKS[count % #Kentongan.KNOCKS + 1]
	return cut[1], cut[2]
end

return Kentongan
