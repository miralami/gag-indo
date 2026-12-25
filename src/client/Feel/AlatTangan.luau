--!strict
-- AlatTangan: a hoe or a bucket in a villager's right hand for the length of one swing. Only on this client, first version
-- out of parts. The arm hangs along -Y of the hand; `tilt` turns the tool forward from there.

local AlatTangan = {}

type Piece = { size: Vector3, at: CFrame, color: Color3, round: boolean? }

-- `at` is measured from the hand. A cylinder's axis is X.
type Tool = { tilt: number, pieces: { Piece } }
local function tools(): { [string]: Tool }
	local WOOD, STEEL, RED = Color3.fromRGB(150, 104, 62), Color3.fromRGB(150, 156, 160), Color3.fromRGB(178, 58, 46)
	local WATER = Color3.fromRGB(110, 178, 214)
	return {
		hoe = {
			tilt = 20,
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
			tilt = 90, -- its mouth looks up while the arm is held out in front, and pours when the arm comes down
			pieces = {
				{
					size = Vector3.new(1.1, 1.2, 1.2),
					at = CFrame.new(0, -0.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
					color = RED,
					round = true,
				},
				{
					size = Vector3.new(0.1, 1, 1),
					at = CFrame.new(0, -0.93, 0) * CFrame.Angles(0, 0, math.rad(90)),
					color = WATER,
					round = true,
				},
			},
		},
	}
end

function AlatTangan.hold(character: Model, action: string, seconds: number)
	local tool = tools()[action]
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not tool or not hand or not hand:IsA("BasePart") then
		return
	end
	local old = character:FindFirstChild("AlatTani")
	if old then
		old:Destroy()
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
		weld.C0 = CFrame.Angles(math.rad(tool.tilt), 0, 0) * (at.Rotation + at.Position * size)
		weld.Parent = part
		part.Parent = model
	end
	model.Parent = character
	task.delay(seconds, function()
		model:Destroy()
	end)
end

return AlatTangan
