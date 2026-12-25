--!strict
-- GarasiVisual: how a player's own vehicle looks: its paint, the parts one can see, and sacks for what lies on it. The models
-- come from ServerStorage.VillageSet (assets/bengkel, tools/studio/bengkel_build.luau); without them the vehicle stays plain.

local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Garasi = require(Shared.Config.Garasi)

local GarasiVisual = {}

local PIECE = "Pasangan"
local SACK = "Karung"

local function template(name: string): Instance?
	local set = ServerStorage:FindFirstChild("VillageSet")
	return set and set:FindFirstChild(name)
end

-- A fresh copy of the vehicle, standing with the middle of its base at `base`.
function GarasiVisual.build(id: string, scale: number, base: CFrame): Model?
	local source = template(Garasi.list[id].kind)
	if not source or not source:IsA("Model") then
		return nil
	end
	local model = source:Clone()
	local solid = model:FindFirstChild("Tabrak")
	if solid then
		solid:Destroy()
	end
	for _, piece in model:GetDescendants() do
		if piece:IsA("ProximityPrompt") or piece:IsA("Seat") then
			piece:Destroy()
		end
	end
	model:ScaleTo(scale)
	model:PivotTo(base)
	return model
end

function GarasiVisual.paint(model: Model, id: string, paint: string)
	local source = template(Garasi.list[id].kind)
	local own = source and source:FindFirstChildWhichIsA("MeshPart", true)
	local wanted = Garasi.list[id].paints[paint]
	local texture = if wanted and wanted ~= "" then wanted elseif own then own.TextureID else nil
	for _, piece in model:GetChildren() do
		if texture and piece:IsA("MeshPart") and piece.Name ~= PIECE and piece.Name ~= SACK then
			piece.TextureID = texture
		end
	end
end

local function clear(model: Model, name: string)
	for _, piece in model:GetChildren() do
		if piece.Name == name then
			piece:Destroy()
		end
	end
end

-- Hang a copy of a model on the vehicle; `at` is measured from the middle of its base, before scaling.
local function hang(
	model: Model,
	root: BasePart,
	base: CFrame,
	scale: number,
	what: string,
	name: string,
	at: CFrame,
	size: Vector3?
)
	local source = template(what)
	for _, mesh in if source then source:GetChildren() else {} do
		if mesh:IsA("MeshPart") then
			local grow = size or Vector3.one
			local piece = mesh:Clone()
			piece.Name = name
			piece.Size = mesh.Size * grow * scale
			local home = (source :: Model):GetPivot():ToObjectSpace(mesh.CFrame)
			piece.CFrame = base
				* CFrame.new(at.Position * scale)
				* at.Rotation
				* CFrame.new(home.Position * grow * scale)
				* home.Rotation
			piece.CanCollide, piece.CanTouch, piece.CanQuery, piece.Massless = false, false, false, true
			local hold = Instance.new("WeldConstraint")
			hold.Part0, hold.Part1 = root, piece
			hold.Parent = piece
			piece.Anchored = false
			piece.Parent = model
		end
	end
end

-- The parts one can see: baskets or higher sides, and the pipe.
function GarasiVisual.fit(model: Model, root: BasePart, base: CFrame, scale: number, id: string, own: Garasi.Own)
	clear(model, PIECE)
	if own.bak > 0 then
		if id == "motor" then
			local grow = if own.bak > 1 then Vector3.new(1.12, 1.25, 1.2) else Vector3.one
			hang(
				model,
				root,
				base,
				scale,
				"bronjong",
				PIECE,
				CFrame.new(0, if own.bak > 1 then -0.55 else 0, if own.bak > 1 then 0.45 else 0),
				grow
			)
		else
			hang(
				model,
				root,
				base,
				scale,
				"bak_kayu",
				PIECE,
				CFrame.new(0, 5, 0),
				Vector3.new(1, if own.bak > 1 then 1.35 else 1, 1)
			)
		end
	end
	if own.knalpot then
		local at = Garasi.list[id].pipe
		hang(model, root, base, scale, "knalpot_brong", PIECE, CFrame.new(at[1], at[2], at[3]))
	end
end

function GarasiVisual.load(model: Model, root: BasePart, base: CFrame, scale: number, id: string, sacks: number)
	if model:GetAttribute("Karung") == sacks then
		return
	end
	model:SetAttribute("Karung", sacks)
	clear(model, SACK)
	for index = 1, sacks do
		local at = Garasi.list[id].sacks[index]
		local grow = if id == "motor" then 0.8 else 1.15
		hang(
			model,
			root,
			base,
			scale,
			"karung_muat",
			SACK,
			CFrame.new(at[1], at[2], at[3]) * CFrame.Angles(0, index * 1.3, 0),
			Vector3.one * grow
		)
	end
end

return GarasiVisual
