--!strict
-- KentonganService: the pos ronda's kentongan can be hit (place and sound in Shared/Kentongan). The server only counts the
-- hits; every client plays the knock itself. Off: Kentongan.ENABLED.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Kentongan = require(Shared.Kentongan)

local RaidService = require(script.Parent.Parent.Law.RaidService)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Props = require(script.Parent.Props)

local KentonganService = {}

local SWING_ANIMATION = "rbxassetid://522635514" -- Roblox's own R15 tool slash
local swings: { [Animator]: AnimationTrack } = {}

local function swing(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator or (humanoid :: Humanoid).RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	local track = swings[animator]
	if not track then
		local animation = Instance.new("Animation")
		animation.AnimationId = SWING_ANIMATION
		track = animator:LoadAnimation(animation)
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = false
		swings[animator] = track
		animator.Destroying:Once(function()
			swings[animator] = nil
		end)
	end
	track:Play(0.05, 1, 1.6)
end

local function addDrum(model: Model, at: { number })
	local drum = Instance.new("Part")
	drum.Name = "KentonganPukul"
	drum.Anchored = true
	drum.Transparency = 1
	drum.CastShadow = false
	drum.CanCollide, drum.CanTouch, drum.CanQuery = false, false, false
	drum.Size = Vector3.one
	drum.CFrame = model:GetPivot() * CFrame.new(Vector3.new(at[1], at[2], at[3]) * model:GetScale())
	drum:SetAttribute(Kentongan.HITS, 0)
	local prompt = Props.prompt(drum, "Kentongan", "Pukul")
	prompt.MaxActivationDistance = Kentongan.REACH
	CollectionService:AddTag(prompt, "KentonganPrompt") -- client/UI/Tiles puts it in the player's language
	prompt.Triggered:Connect(function(player)
		if RaidService.isBusy(player) or not RateLimit.allow(player, "Kentongan", Kentongan.PER_SECOND) then
			return
		end
		drum:SetAttribute(Kentongan.HITS, (drum:GetAttribute(Kentongan.HITS) :: number) + 1)
		swing(player)
	end)
	CollectionService:AddTag(drum, Kentongan.TAG)
	drum.Parent = model
end

function KentonganService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has only a small dummy
	if not Kentongan.ENABLED or not map then
		return
	end
	local count = 0
	for name, at in Kentongan.SPOTS do
		local model = map:FindFirstChild(name, true)
		if model and model:IsA("Model") then
			addDrum(model, at)
			count += 1
		end
	end
	print(`[Kentongan] {count} ready`)
end

return KentonganService
