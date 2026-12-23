--!strict
-- CropModels: real meshes for ripe crops, when the place has them. The village tidy tool puts one MeshPart
-- per crop in ServerStorage.CropModels (name = crop id). A crop without one, a crop that is still growing
-- and an oplosan crop (its sick green is a part colour, which a textured mesh cannot show) keep the plain
-- CropShapes look, so a place without the folder still plays.

local CropModels = {}

CropModels.FOLDER = "CropModels"

-- Clumps on the tile: offset x, z from the centre, size factor, turn in degrees.
CropModels.CLUMPS = {
	{ 0, 0, 1.15, 0 },
	{ -1.8, -1.7, 1, 40 },
	{ 0.1, -1.9, 0.92, 110 },
	{ 1.8, -1.6, 1.05, 200 },
	{ -1.9, 0.1, 0.95, 75 },
	{ 1.9, 0.2, 1, 150 },
	{ -1.7, 1.8, 1.05, 260 },
	{ 0, 1.9, 1, 310 },
	{ 1.8, 1.8, 0.94, 20 },
}

function CropModels.usable(stage: string, hot: boolean): boolean
	return stage == "siap" and not hot
end

function CropModels.template(cropId: string, stage: string, hot: boolean): any?
	if not CropModels.usable(stage, hot) then
		return nil
	end
	local ok, found = pcall(function(): any
		local folder = game:GetService("ServerStorage"):FindFirstChild(CropModels.FOLDER)
		return folder and folder:FindFirstChild(cropId)
	end)
	return if ok and found then found else nil
end

-- Plants the clumps on the tile. Returns the first one, which the caller names and owns; the rest hang under it.
function CropModels.plant(tile: any, template: any): any
	local root: any = nil
	for index, clump in CropModels.CLUMPS do
		local part = template:Clone()
		part.Name = if index == 1 then "Crop" else "Piece"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
		part.Size = template.Size * clump[3]
		part.CFrame = tile.CFrame
			* CFrame.new(clump[1], tile.Size.Y / 2 + part.Size.Y / 2 - 0.1, clump[2])
			* CFrame.Angles(0, math.rad(clump[4]), 0)
		if root then
			part.Parent = root
		else
			part.Parent = tile
			root = part
		end
	end
	return root
end

return CropModels
