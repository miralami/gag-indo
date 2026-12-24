--!strict
-- MarketLod: from afar the market is one light mesh in place of its hundred parts (issue #13, PR 4). Only on this client and only
-- looks: nothing moves, and walls stay solid. tools/studio/village_build.luau sets the parts down: "Lapis" = "dalam" marks what
-- stands under the roof, "jauh" the light mesh, which is invisible until it is needed. Without that mesh the outside always stays.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local MarketView = require(ReplicatedStorage:WaitForChild("Shared").World.MarketView)

local MarketLod = {}

local TICK = 0.25

type Group = { parts: { [BasePart]: { transparency: number, shadow: boolean } }, texts: { SurfaceGui }, shown: boolean }

local function group(): Group
	return { parts = {}, texts = {}, shown = true }
end

local function add(to: Group, root: Instance)
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, d in list do
		if d:IsA("BasePart") and d.Transparency < 1 then
			to.parts[d] = { transparency = d.Transparency, shadow = d.CastShadow }
		elseif d:IsA("SurfaceGui") and d.Enabled then
			table.insert(to.texts, d)
		end
	end
end

local function show(what: Group, shown: boolean)
	if what.shown == shown then
		return
	end
	what.shown = shown
	for part, look in what.parts do
		part.Transparency = if shown then look.transparency else 1
		part.CastShadow = shown and look.shadow
	end
	for _, text in what.texts do
		text.Enabled = shown
	end
end

local function run(map: Instance)
	local desa = map:FindFirstChild("Desa")
	local shops = desa and desa:FindFirstChild("RukoPasar")
	local at = shops and shops:GetAttribute("Bingkai")
	if not shops or typeof(at) ~= "CFrame" then
		return -- a market of before the far version
	end
	local inside, outside = group(), group()
	local far: { MeshPart } = {}
	for _, child in shops:GetChildren() do
		local layer = child:GetAttribute("Lapis")
		if layer == "jauh" then
			for _, d in child:GetDescendants() do
				if d:IsA("MeshPart") then
					table.insert(far, d)
				end
			end
		else
			add(if layer == "dalam" then inside else outside, child)
		end
	end
	local hubs = map:FindFirstChild("Hubs")
	for _, hub in hubs and hubs:GetChildren() or {} do
		if hub:GetAttribute("MapHub") == "pasar" then -- the pendopo in the middle
			add(inside, hub)
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(far :: { any })
	end)

	local level: MarketView.Level = "dekat"
	while shops.Parent do
		local camera = Workspace.CurrentCamera
		if camera then
			local eye = at:PointToObjectSpace(camera.CFrame.Position)
			local tier = Players.LocalPlayer:GetAttribute("FidelityTier")
			local new = MarketView.level(MarketView.distance(eye.X, eye.Y, eye.Z), level, tier)
			if new ~= level then
				level = new
				local light = level == "jauh" and #far > 0
				-- what appears comes first and what goes follows a moment later, so there is never a hole
				if light then
					for _, part in far do
						part.Transparency, part.CastShadow = 0, true
					end
				else
					show(outside, true)
				end
				show(inside, level == "dekat")
				task.wait(0.1)
				if light then
					show(outside, false)
				else
					for _, part in far do
						part.Transparency, part.CastShadow = 1, false
					end
				end
			end
		end
		task.wait(TICK)
	end
end

function MarketLod.mount()
	task.spawn(function()
		local map = Workspace:WaitForChild("JuraganMap", 30)
		if not map then
			return -- the greybox fallback
		end
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		run(map)
	end)
end

return MarketLod
