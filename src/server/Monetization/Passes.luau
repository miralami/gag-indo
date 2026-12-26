-- Passes: game-pass benefits become server-owned attributes (TECH.md §7).
-- Other services read only the attributes, never MarketplaceService.

local MarketplaceService = game:GetService("MarketplaceService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Products = require(Shared.Config.Products)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local Notify = require(script.Parent.Parent.Net.Notify)
local FarmService = require(script.Parent.Parent.Farm.FarmService)
local StorageService = require(script.Parent.Parent.Farm.StorageService)
local WorkerService = require(script.Parent.Parent.Farm.WorkerService)

local Passes = {}

local TRIES = 4 -- 2, 4 and 8 seconds apart

-- Attributes the rest of the server reads are set above; re-publish the mirrored values so
-- the HUD shows the new capacity/wage immediately instead of after the next action.
local function publishEffects(player: Player, passKey: string)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	if passKey == "gudangBesar" then
		StorageService.publish(player, data)
	elseif passKey == "autoPanen" then
		WorkerService.publish(player, data)
	end
end

local function grant(player: Player, passKey: string)
	local pass = Products.passes[passKey]
	if not pass then
		return
	end
	player:SetAttribute(pass.attribute, true)
	if passKey == "extraPlot" then
		FarmService.refresh(player)
	end
	publishEffects(player, passKey)
	Notify.send(player, "n_purchase", "@pass_" .. passKey)
end

function Passes.has(player: Player, passKey: string): boolean
	local pass = Products.passes[passKey]
	return pass ~= nil and player:GetAttribute(pass.attribute) == true
end

-- Asks Roblox, again after a pause when the call fails: a paid pass must not go missing over one hiccup.
local function owns(player: Player, passId: number): boolean
	for attempt = 1, TRIES do
		local ok, answer = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
		end)
		if ok then
			return answer == true
		end
		if attempt < TRIES then
			task.wait(2 ^ attempt)
		end
		if not player.Parent then
			return false
		end
	end
	warn("[Passes] Could not check pass", passId)
	return false
end

local function checkPasses(player: Player)
	for _, pass in Products.passes do
		if pass.id > 0 and owns(player, pass.id) then
			player:SetAttribute(pass.attribute, true)
		end
	end
	if player:GetAttribute("Pass_ExtraPlot") then
		FarmService.refresh(player)
	end
	if player:GetAttribute("Pass_GudangBesar") then
		publishEffects(player, "gudangBesar")
	end
	if player:GetAttribute("Pass_AutoPanen") then
		publishEffects(player, "autoPanen")
	end
end

function Passes.start()
	PlayerData.onLoaded(function(player)
		checkPasses(player)
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if not wasPurchased then
			return
		end
		for passKey, pass in Products.passes do
			if pass.id > 0 and pass.id == passId then
				grant(player, passKey)
				return
			end
		end
	end)
end

return Passes
