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
		pcall(function()
			ContentProvider:PreloadAsync(Preload.IMAGES)
		end)
	end)
end

return Preload
