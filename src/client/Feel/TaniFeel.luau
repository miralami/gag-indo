-- TaniFeel: how a villager's body works the field: bends down and pokes a seedling in, or takes hold of a plant and pulls.
-- Only the look, on this client. The player's own hands start at the press (Minigames/Cabut calls `play`); everybody
-- else's start when the server says so (attribute `Tani`). R6 bodies stay upright.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Tani = require(Shared.Config.Tani)

local TaniFeel = {}

TaniFeel.PLANT_SECONDS = 0.6
local PULL_SECONDS = Tani.cabut.tarik[2] + Tani.cabut.pas -- for others, whose hand we do not feel
local LET_GO = 0.18 -- straightening up again

type Work = { action: string, at: number, still: number, ends: number }
local working: { [Model]: Work } = {}

-- Pure: how deep the body bends (0 to 1), how far down the hands reach (0 to 1) and how it rocks (-1 to 1).
function TaniFeel.pose(action: string, elapsed: number, still: number, ends: number): (number, number, number)
	if elapsed <= 0 or elapsed >= ends + LET_GO then
		return 0, 0, 0
	end
	if action == "plant" then
		local share = math.clamp(elapsed / TaniFeel.PLANT_SECONDS, 0, 1)
		local bend = math.sin(share * math.pi)
		return bend, math.clamp(bend * 1.25, 0, 1), 0
	end
	local down = math.min(1, elapsed / 0.12) * (1 - math.clamp((elapsed - ends) / LET_GO, 0, 1))
	return down * 0.8, down, if elapsed < ends then Tani.goyang(elapsed, still) else 0
end

local function turn(character: Model, part: string, joint: string, by: CFrame)
	local holder = character:FindFirstChild(part)
	local motor = holder and holder:FindFirstChild(joint)
	if motor and (motor:IsA("Motor6D") or motor:IsA("AnimationConstraint")) then
		(motor :: any).Transform *= by
	end
end

local function step()
	local now = os.clock()
	for character, work in working do
		local elapsed = now - work.at
		if not character.Parent or elapsed > work.ends + LET_GO then
			working[character] = nil
			continue
		end
		local bend, reach, rock = TaniFeel.pose(work.action, elapsed, work.still, work.ends)
		turn(character, "UpperTorso", "Waist", CFrame.Angles(math.rad(-62 * bend), 0, math.rad(5 * rock)))
		turn(character, "Head", "Neck", CFrame.Angles(math.rad(22 * bend), 0, 0))
		-- the arms hang from the bent back: forward again, and down to the ground
		turn(character, "RightUpperArm", "RightShoulder", CFrame.Angles(math.rad(78 * reach), 0, math.rad(6 * rock)))
		if work.action == "harvest" then
			turn(character, "LeftUpperArm", "LeftShoulder", CFrame.Angles(math.rad(78 * reach), 0, math.rad(6 * rock)))
		end
	end
end

-- Starts the work; `still` and `ends` are seconds from now (a pull only).
function TaniFeel.play(character: Model?, action: string, still: number?, ends: number?)
	if character then
		local last = if action == "plant" then TaniFeel.PLANT_SECONDS else ends or PULL_SECONDS
		working[character] = { action = action, at = os.clock(), still = still or Tani.cabut.tarik[2], ends = last }
	end
end

-- The hands let go now.
function TaniFeel.stop(character: Model?)
	local work = character and working[character]
	if work then
		work.ends = math.min(work.ends, os.clock() - work.at)
	end
end

function TaniFeel.start()
	-- Stepped runs after the animations have set the joints, so this has the last word
	RunService.Stepped:Connect(step)
	local function watch(player: Player)
		if player == Players.LocalPlayer then
			return
		end
		player:GetAttributeChangedSignal("Tani"):Connect(function()
			local work = player:GetAttribute("Tani")
			if type(work) == "string" then
				TaniFeel.play(player.Character, string.split(work, " ")[1])
			end
		end)
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
end

return TaniFeel
