--!strict
-- Preload: art a player meets in the first seconds. The crop atlas loads on the first planting otherwise, and the
-- seedlings stood white until it arrived. IDs: docs/v2/visual/art/ASSET_MANIFEST.md, "Map v2 models".

local ContentProvider = game:GetService("ContentProvider")

local Preload = {}

Preload.IMAGES = {
	"rbxassetid://107320541149278", -- crop atlas (assets/crops)
}

function Preload.start()
	task.spawn(function()
		local pictures = {}
		for _, id in Preload.IMAGES do
			local picture = Instance.new("Decal") -- a bare id is not fetched as a picture
			picture.Texture = id
			table.insert(pictures, picture)
		end
		pcall(function()
			ContentProvider:PreloadAsync(pictures)
		end)
	end)
end

return Preload
