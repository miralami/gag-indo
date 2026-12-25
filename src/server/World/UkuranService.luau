--!strict
-- UkuranService: makes each player the size of Config/Ukuran once their looks have loaded. Speed and jump stay as they were.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ukuran = require(Shared.Config.Ukuran)

local UkuranService = {}

local LOOK_AFTER = 12 -- seconds: Roblox dresses a new body in steps, and the last one puts its size back

function UkuranService.apply(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or math.abs(character:GetScale() - Ukuran.PERSON) < 0.001 then
		return
	end
	local speed, height, power = humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.JumpPower
	character:ScaleTo(Ukuran.PERSON)
	humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.JumpPower = speed, height, power
end

function UkuranService.start()
	if Ukuran.PERSON == 1 then
		return
	end
	local function onPlayer(player: Player)
		local function onCharacter(character: Model)
			local deadline = os.clock() + LOOK_AFTER
			while os.clock() < deadline do
				task.wait(0.25)
				if not character.Parent then
					return
				end
				if player:HasAppearanceLoaded() then
					UkuranService.apply(character)
				end
			end
			UkuranService.apply(character)
		end
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then
			task.spawn(onCharacter, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

return UkuranService
