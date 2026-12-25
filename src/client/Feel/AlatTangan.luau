--!strict
-- AlatTangan: a hoe or a watering can (gembor) in a villager's right hand: for the length of a swing (everybody sees that),
-- and on this screen also while the slot in reach asks for it (`carry`). First version out of parts. The arm hangs along -Y
-- of the hand, forward is -Z; `carry` and `work` turn the tool about the hand, positive lifts its front.

local Players = game:GetService("Players")

local AlatTangan = {}

type Piece = { size: Vector3, at: CFrame, color: Color3, round: boolean? }

-- `at` is measured from the hand. A cylinder's axis is X.
type Tool = { carry: number, work: number, pieces: { Piece } }
local function tools(): { [string]: Tool }
	local WOOD, STEEL = Color3.fromRGB(150, 104, 62), Color3.fromRGB(150, 156, 160)
	local CAN, DARK, ROSE = Color3.fromRGB(52, 142, 128), Color3.fromRGB(38, 104, 96), Color3.fromRGB(232, 188, 72)
	local WATER = Color3.fromRGB(110, 178, 214)
	local upright = CFrame.Angles(0, 0, math.rad(90))
	-- the spout goes from low on the can's front to its mouth
	local spout = CFrame.lookAt(Vector3.new(0, -1.25, -0.5), Vector3.new(0, -0.45, -1.5))
	return {
		hoe = {
			carry = 20,
			work = 20,
			pieces = {
				{ size = Vector3.new(0.2, 4, 0.2), at = CFrame.new(0, -1.3, 0), color = WOOD },
				{
					size = Vector3.new(0.9, 0.12, 1.1),
					at = CFrame.new(0, -3.2, 0.5) * CFrame.Angles(0.25, 0, 0),
					color = STEEL,
				},
			},
		},
		water = {
			carry = 0,
			work = -108, -- the arm is half raised then: the mouth points down at the plant
			pieces = {
				{
					size = Vector3.new(0.95, 1.15, 1.15),
					at = CFrame.new(0, -1.1, 0) * upright,
					color = CAN,
					round = true,
				},
				{
					size = Vector3.new(0.12, 1.25, 1.25),
					at = CFrame.new(0, -1.5, 0) * upright,
					color = DARK,
					round = true,
				},
				{
					size = Vector3.new(0.12, 1.25, 1.25),
					at = CFrame.new(0, -0.68, 0) * upright,
					color = DARK,
					round = true,
				},
				{
					size = Vector3.new(0.1, 0.95, 0.95),
					at = CFrame.new(0, -0.64, 0) * upright,
					color = WATER,
					round = true,
				},
				{ size = Vector3.new(0.16, 0.14, 1.1), at = CFrame.new(0, -0.1, 0), color = DARK },
				{ size = Vector3.new(0.16, 0.6, 0.14), at = CFrame.new(0, -0.38, 0.5), color = DARK },
				{ size = Vector3.new(0.16, 0.6, 0.14), at = CFrame.new(0, -0.38, -0.5), color = DARK },
				{ size = Vector3.new(0.24, 0.24, 1.3), at = spout * CFrame.new(0, 0, -0.62), color = CAN },
				{
					size = Vector3.new(0.2, 0.62, 0.62),
					at = spout * CFrame.new(0, 0, -1.3) * CFrame.Angles(0, math.rad(90), 0),
					color = ROSE,
					round = true,
				},
			},
		},
	}
end

local carrying: string? = nil -- by this player, between swings

local function put(character: Model, action: string, swinging: boolean): Model?
	local tool = tools()[action]
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local old = character:FindFirstChild("AlatTani")
	if old then
		old:Destroy()
	end
	if not tool or not hand or not hand:IsA("BasePart") then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "AlatTani"
	-- villagers are smaller than a Roblox body (Config/Ukuran)
	local size = character:GetScale()
	for _, piece in tool.pieces do
		local part = Instance.new("Part")
		part.Size, part.Color = piece.size * size, piece.color
		part.Material = Enum.Material.SmoothPlastic
		part.Shape = if piece.round then Enum.PartType.Cylinder else Enum.PartType.Block
		part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, true
		local weld = Instance.new("Weld")
		local at = piece.at
		weld.Part0, weld.Part1 = hand, part
		weld.C0 = CFrame.Angles(math.rad(if swinging then tool.work else tool.carry), 0, 0)
			* (at.Rotation + at.Position * size)
		weld.Parent = part
		part.Parent = model
	end
	model.Parent = character
	return model
end

-- The tool for one swing; afterwards the hand has again what it carries.
function AlatTangan.hold(character: Model, action: string, seconds: number)
	local model = put(character, action, true)
	if model then
		model:SetAttribute("Ayun", true)
		task.delay(seconds, function()
			if model.Parent then
				model:Destroy()
				if carrying and character == Players.LocalPlayer.Character then
					put(character, carrying, false)
				end
			end
		end)
	end
end

-- What this player's hand has between swings; nil: nothing.
function AlatTangan.carry(character: Model?, action: string?)
	if carrying == action then
		return
	end
	carrying = action
	local old = character and character:FindFirstChild("AlatTani")
	if not character or (old and old:GetAttribute("Ayun")) then
		return -- the swing ends first
	end
	if action then
		put(character, action, false)
	elseif old then
		old:Destroy()
	end
end

return AlatTangan
