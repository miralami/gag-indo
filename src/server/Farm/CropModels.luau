--!strict
-- CropModels: real meshes for the crops, when the place has them. ServerStorage.CropModels holds one MeshPart
-- per look, made in assets/crops and sized for a whole 6-stud tile: "<cropId>" (ripe), "<cropId>_tumbuh"
-- (growing), a seedling per family (SEEDLING) and "bibit" (every other seedling). A look without a mesh and an oplosan crop (its sick green is a part
-- colour, which a textured mesh cannot show) keep the plain CropShapes look, so a place without the folder plays.

local CropModels = {}

CropModels.FOLDER = "CropModels"

-- Seedlings by the shape of the plant. A place without the family's mesh shows "bibit".
CropModels.SEEDLING = {
	padi = "bibit_rumput",
	jagung = "bibit_rumput",
	bawang = "bibit_rumput",
	tebu = "bibit_rumput",
	kopi = "bibit_pohon",
	kakao = "bibit_pohon",
	cengkeh = "bibit_pohon",
	durian = "bibit_pohon",
	sawit = "bibit_sawit",
}

-- The first set of young plants was too small to read from the garden gate, so those meshes are drawn larger.
-- The set from issue #14 is already the right size: a mesh at or above READS_FROM keeps its own.
CropModels.READS_FROM = { bibit = 1.4, padi_tumbuh = 2.5, bawang_tumbuh = 2, cabai_tumbuh = 2.3 }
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
		if not folder then
			return nil
		end
		local family = if stage == "bibit" then CropModels.SEEDLING[cropId] else nil
		return (family and folder:FindFirstChild(family)) or folder:FindFirstChild(look)
	end)
	return if ok and found then found else nil
end

-- How much larger than its mesh a look is drawn.
function CropModels.scaleFor(look: string, meshHeight: number): Vector3
	local bigger = CropModels.BIGGER[look]
	if bigger and meshHeight < CropModels.READS_FROM[look] then
		return bigger
	end
	return Vector3.new(1, 1, 1)
end

-- Quarter turns by tile number, so six tiles of one crop do not look stamped.
function CropModels.turn(tileIndex: any): number
	local index = if type(tileIndex) == "number" then tileIndex else 0
	return (index * 90 + (index // 4) * 90) % 360
end

-- Stands the mesh on the tile. The caller owns it.
function CropModels.plant(tile: any, template: any): any
	local part = template:Clone()
	part.Size *= CropModels.scaleFor(part.Name, part.Size.Y)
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
