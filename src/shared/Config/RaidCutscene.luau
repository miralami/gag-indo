--!strict
-- Sinetron raid cutscene timeline (v2 PLAN sections 2 and 4: establishing shot, three zooms, police
-- walk-in, a letter slapped on screen with the choices). Pure data, played by
-- client/Feel/CutsceneSequencer. No player-facing text here: the "BREAKING NEWS" lower third and the
-- letter copy live in Strings and RaidOverlay.
--
-- Shot kinds: "establish" | "zoom" | "walkin" | "letter". Everything besides id/kind/duration is a
-- free parameter for the camera/overlay wiring (seconds, studs, degrees). Starting points for the
-- designer to tune. Total is about 7 s; the letter shot ends where the RaidOverlay choice UI takes
-- over, so its `holdsChoices` flag means "leave the choices up when this shot ends".

local RaidCutscene = {}

-- A timeline row. id/kind/duration exist on every shot; the rest are per-kind parameters, so they
-- are optional to let strict mode accept the heterogeneous rows as one list type. The cursor only
-- reads id/kind/duration, so widening the extras does not change playback.
type Shot = {
	id: string,
	kind: string,
	duration: number,
	fov: number?,
	focus: string?,
	dolly: number?,
	lights: boolean?,
	slam: boolean?,
	holdsChoices: boolean?,
}

type Anchor = { x: number, y: number, z: number, facing: { x: number, z: number }? }

-- Client attribute set on the local Player once the cutscene has finished playing to the end.
-- The value is the number of completed viewings. Not saved: it resets each session.
RaidCutscene.seenAttribute = "RaidCutsceneSeen"

RaidCutscene.shots = {
	{ id = "establish", kind = "establish", duration = 1.6, fov = 70, focus = "plot", dolly = -6 },
	{ id = "zoom1", kind = "zoom", duration = 0.8, fov = 42, focus = "player" },
	{ id = "zoom2", kind = "zoom", duration = 0.8, fov = 34, focus = "kades" },
	{ id = "zoom3", kind = "zoom", duration = 0.8, fov = 26, focus = "police_chief" },
	{ id = "walkin", kind = "walkin", duration = 1.8, fov = 60, focus = "road", lights = true },
	{ id = "letter", kind = "letter", duration = 1.2, slam = true, holdsChoices = true },
} :: { Shot }

RaidCutscene.kinds = { "establish", "zoom", "walkin", "letter" }

-- World anchors for the cutscene's focus labels. Values are the NPC front spots of the designer map
-- (src/server/World/MapSpec.luau V1_NPC_SPOTS, map v2) and the path in front of the market, in studs, as plain
-- {x, y, z} tables so this stays pure and Lune-testable. A shot's `focus` names one of these; the client looks at
-- it instead of framing the local player. `nil` means no anchor, and the client keeps its player-relative
-- fallback. `facing` is the unit {x, z} direction the NPC faces and the camera eye stands on (before the shot's
-- yaw offset); it defaults to north (0, -1). The eye must not sit behind the building. The anchor is at head
-- height (about 5.7 above the feet) so the camera frames the person, not the roof behind them.
RaidCutscene.focusAnchors = {
	kades = { x = 68.5, y = 5.7, z = 208, facing = { x = 0, z = 1 } }, -- MapSpec.V1_NPC_SPOTS pakrt
	police_chief = { x = 147.5, y = 5.7, z = 155.5, facing = { x = 1, z = 0 } }, -- MapSpec.V1_NPC_SPOTS polisi
	road = { x = 0, y = 2, z = -28 }, -- where the lobby's path meets the market front
}

-- Who is in the picture (the `Npc` attribute of a villager).
RaidCutscene.focusNpc = { kades = "pakrt", police_chief = "polisi", road = "polisi" } :: { [string]: string }

-- Pure resolver: the anchor for a focus label, or nil (no anchor -> caller's fallback).
function RaidCutscene.anchorFor(focus: any): { x: number, y: number, z: number, facing: { x: number, z: number }? }?
	if type(focus) ~= "string" then
		return nil
	end
	return RaidCutscene.focusAnchors[focus]
end

-- Pure camera geometry for an anchored shot: returns { eye, target } as plain {x,y,z} tables so it
-- is Lune-testable (no Vector3/CFrame). The client converts them to Vector3 and assigns
-- CFrame.lookAt(eye, target). The eye stands `standOff` studs from the anchor along its `facing`
-- (default -z, the side the NPC fronts) and yaws around the anchor by `yawDegrees` — for the default
-- facing that matches the client's old `yaw * Vector3.new(0, 0, -standOff)`. Target is the anchor
-- itself (head height).
-- `live` is where the person of this shot stands now, when the client can see them (UI/RaidOverlay); it goes before the
-- anchor in this file, which is only right until somebody moves the map.
-- Returns nil when the focus has no anchor, the shot kind has no camera ("letter", "establish"),
-- or the shot is not a table, so the caller keeps its player-relative fallback.
function RaidCutscene.cameraFor(
	shot: any,
	progress: number?,
	yawDegrees: number?,
	live: Anchor?
): { eye: { x: number, y: number, z: number }, target: { x: number, y: number, z: number } }?
	if type(shot) ~= "table" then
		return nil
	end
	local anchor = live or RaidCutscene.anchorFor(shot.focus)
	if not anchor then
		return nil
	end
	local standOff: number
	local lift: number
	if shot.kind == "zoom" then
		-- 14, not 18: a Studio raycast against the built world (2026-11-19) found that at standOff
		-- 16+ the police_chief shot's eye→head line passes through Tree_12.Canopy_2 (near -68/28),
		-- while 10/12/14 are clear. The kades shot is clear at every standoff. 14 keeps the most
		-- distance while giving both NPC shots an unobstructed line of sight.
		standOff, lift = 14, 5
	elseif shot.kind == "walkin" then
		local p = if type(progress) == "number" then progress else 0
		if p < 0 then
			p = 0
		elseif p > 1 then
			p = 1
		end
		-- the officers themselves fill the picture; an empty road needs the long way in
		standOff, lift = if live then 20 - 8 * p else 40 - 22 * p, if live then 2 else 4
	else
		return nil
	end
	local yaw = math.rad(if type(yawDegrees) == "number" then yawDegrees else 0)
	local facing = anchor.facing
	local fx = if facing then facing.x else 0
	local fz = if facing then facing.z else -1
	-- Roblox Y-rotation by yaw of the offset (fx, fz) * standOff: x' = x*cos + z*sin, z' = -x*sin + z*cos.
	-- For the default facing (0, -1) this is x' = -d*sin(yaw), z' = -d*cos(yaw).
	local dx = standOff * (fx * math.cos(yaw) + fz * math.sin(yaw))
	local dz = standOff * (-fx * math.sin(yaw) + fz * math.cos(yaw))
	return {
		eye = { x = anchor.x + dx, y = anchor.y + lift, z = anchor.z + dz },
		target = { x = anchor.x, y = anchor.y, z = anchor.z },
	}
end

function RaidCutscene.totalDuration(): number
	local total = 0
	for _, shot in RaidCutscene.shots do
		total += shot.duration
	end
	return total
end

-- Seconds from the start until the named shot is over (the whole timeline for an unknown id).
function RaidCutscene.endOf(id: string): number
	local total = 0
	for _, shot in RaidCutscene.shots do
		total += shot.duration
		if shot.id == id then
			return total
		end
	end
	return total
end

return RaidCutscene
