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

-- One plant on a ridge of four studs, not a bush for a whole bed.
CropModels.SCALE = 0.8

-- Stands the mesh on the tile. The caller owns it.
function CropModels.plant(tile: any, template: any): any
	local part = template:Clone()
	local bigger = CropModels.BIGGER[part.Name]
	if bigger then
		part.Size *= bigger
	end
	part.Size *= CropModels.SCALE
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
