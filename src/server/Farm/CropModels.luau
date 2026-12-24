--!strict
-- CropModels: real meshes for the crops, when the place has them. ServerStorage.CropModels holds one MeshPart
-- per look, made in assets/crops and sized for a whole 6-stud tile: "<cropId>" (ripe), "<cropId>_tumbuh"
-- (growing) and "bibit" (every seedling). A look without a mesh and an oplosan crop (its sick green is a part
-- colour, which a textured mesh cannot show) keep the plain CropShapes look, so a place without the folder plays.

local CropModels = {}

CropModels.FOLDER = "CropModels"

-- Young plants are drawn larger than their meshes, so a planted tile reads from the garden gate.
CropModels.BIGGER = {
	bibit = Vector3.new(1.1, 1.7, 1.1),
	padi_tumbuh = Vector3.new(1.3, 1.4, 1.3),
	bawang_tumbuh = Vector3.new(1.25, 1.5, 1.25),
	cabai_tumbuh = Vector3.new(1.35, 1.2, 1.35),
}

-- The mesh a crop needs at a stage, or nil when it must keep its part-built look.
function CropModels.lookName(cropId: string, stage: string, hot: boolean): string?
	if hot then
		return nil
	elseif stage == "bibit" then
		return "bibit"
	elseif stage == "tumbuh" then
		return cropId .. "_tumbuh"
	elseif stage == "siap" then
		return cropId
	end
	return nil
end

function CropModels.template(cropId: string, stage: string, hot: boolean): any?
	local look = CropModels.lookName(cropId, stage, hot)
	if not look then
		return nil
	end
	local ok, found = pcall(function(): any
		local folder = game:GetService("ServerStorage"):FindFirstChild(CropModels.FOLDER)
		return folder and folder:FindFirstChild(look)
	end)
	return if ok and found then found else nil
end

-- Quarter turns by tile number, so six tiles of one crop do not look stamped.
function CropModels.turn(tileIndex: any): number
	local index = if type(tileIndex) == "number" then tileIndex else 0
	return (index * 90 + (index // 4) * 90) % 360
end

-- Trees need more room than a clump of rice, so fewer of them stand in a bed.
CropModels.TREES = { sawit = true, durian = true, kakao = true, cengkeh = true }
CropModels.TREE_SCALE = 1.15
CropModels.ROW = 3 -- never more than 3 x 3 plants, for the phones

-- Where the plants of one bed stand, from its middle: { x, z } in rows, at least one.
function CropModels.spots(wide: number, deep: number, cropId: string?): { { number } }
	local room = if cropId and CropModels.TREES[cropId] then 7.2 else 4.1
	local columns, rows =
		math.clamp(math.floor((wide - 0.6) / room), 1, CropModels.ROW),
		math.clamp(math.floor((deep - 0.6) / room), 1, CropModels.ROW)
	local stepX, stepZ = math.min(room * 1.25, wide / columns), math.min(room * 1.25, deep / rows)
	local out = {}
	for row = 1, rows do
		for column = 1, columns do
			table.insert(out, { (column - (columns + 1) / 2) * stepX, (row - (rows + 1) / 2) * stepZ })
		end
	end
	return out
end

-- Fills the bed: `part` (from plant) moves to the first spot, and copies of it hang under it on the others.
function CropModels.fill(tile: any, part: any, cropId: string)
	if CropModels.TREES[cropId] then
		part.CFrame += Vector3.new(0, part.Size.Y * (CropModels.TREE_SCALE - 1) / 2, 0)
		part.Size *= CropModels.TREE_SCALE
	end
	local middle, turn = part.CFrame, CropModels.turn(tile:GetAttribute("TileIndex"))
	local copies = {}
	for index, spot in CropModels.spots(tile.Size.X, tile.Size.Z, cropId) do
		local plant = if index == 1 then part else part:Clone()
		plant.CFrame = (tile.CFrame * CFrame.new(spot[1], 0, spot[2])).Rotation
				* CFrame.Angles(0, math.rad(turn + index * 90), 0)
			+ middle.Position
			+ tile.CFrame:VectorToWorldSpace(Vector3.new(spot[1], 0, spot[2]))
		if index > 1 then
			plant.Name = "Rumpun"
			table.insert(copies, plant)
		end
	end
	for _, plant in copies do
		plant.Parent = part
	end
end

-- Stands the mesh on the tile. The caller owns it.
function CropModels.plant(tile: any, template: any): any
	local part = template:Clone()
	local bigger = CropModels.BIGGER[part.Name]
	if bigger then
		part.Size *= bigger
	end
	part.Name = "Crop"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = true
	part.CFrame = tile.CFrame
		* CFrame.new(0, tile.Size.Y / 2 + part.Size.Y / 2 - 0.05, 0)
		* CFrame.Angles(0, math.rad(CropModels.turn(tile:GetAttribute("TileIndex"))), 0)
	part.Parent = tile
	return part
end

return CropModels
