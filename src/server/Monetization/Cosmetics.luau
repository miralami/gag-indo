-- Cosmetics: a small cash shop for clothes (GDD §9.3). Buying and wearing is server-owned and the body is dressed on the server
-- (shared/Pakaian), so every player sees it. One thing per slot: head, face, body, waist (Config/Cosmetics).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CosmeticsConfig = require(Shared.Config.Cosmetics)
local Pakaian = require(Shared.Pakaian)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)

local Cosmetics = {}

-- A damaged or old save may lack these tables; never index through nil.
local function getData(player: Player)
	local data = PlayerData.get(player)
	if data then
		if type(data.cosmetics) ~= "table" then
			data.cosmetics = {}
		end
		if type(data.equipped) ~= "table" then
			data.equipped = {}
		end
	end
	return data
end

local function applyVisual(player: Player)
	local data = getData(player)
	if data and player.Character then
		Pakaian.wear(player.Character, CosmeticsConfig.shown(data.equipped, data.tampilan))
	end
end

function Cosmetics.sync(player: Player)
	local data = getData(player)
	if not data then
		return
	end
	for itemId in CosmeticsConfig.list do
		player:SetAttribute("Cosmetic_" .. itemId, data.cosmetics[itemId] == true)
	end
	for slot, itemId in CosmeticsConfig.worn(data.equipped) do
		player:SetAttribute("Pakai_" .. slot, itemId)
	end
	player:SetAttribute("Tampilan", CosmeticsConfig.look(data.tampilan))
	applyVisual(player)
end

-- Free grant for non-shop unlocks (the Almanak pages). Server-only; returns true if it is new.
function Cosmetics.grant(player: Player, itemId: string): boolean
	local data = getData(player)
	if not data or not CosmeticsConfig.list[itemId] then
		return false
	end
	data.cosmetics = data.cosmetics or {}
	if data.cosmetics[itemId] then
		return false
	end
	data.cosmetics[itemId] = true
	Cosmetics.sync(player)
	return true
end

local function onBuy(player: Player, itemId: any)
	if not RateLimit.allow(player, "Cosmetic_Buy", 2) then
		return
	end
	if type(itemId) ~= "string" then
		return
	end
	local item = CosmeticsConfig.list[itemId]
	local data = getData(player)
	if not item or not data then
		return
	end
	if data.cosmetics[itemId] then
		Notify.send(player, "phone_owned")
		return
	end
	if not EconomyService.trySpend(player, item.price, { sku = "kosmetik_" .. itemId }) then
		return
	end
	data.cosmetics[itemId] = true
	Cosmetics.sync(player)
	Notify.send(player, "n_cosmetic_bought", "@cosmetic_" .. itemId)
end

-- Puts a thing on, or takes it off when it is worn already.
local function onEquip(player: Player, itemId: any)
	if not RateLimit.allow(player, "Cosmetic_Equip", 4) then
		return
	end
	local data = getData(player)
	local item = if type(itemId) == "string" then CosmeticsConfig.list[itemId] else nil
	if not data or not item or not data.cosmetics[itemId] then
		return
	end
	local off = data.equipped[item.slot] == itemId
	data.equipped[item.slot] = if off then "" else itemId
	Cosmetics.sync(player)
	if not off then
		local own = CosmeticsConfig.look(data.tampilan) == CosmeticsConfig.LOOK_OWN
		Notify.send(player, if own then "n_cosmetic_equipped_own" else "n_cosmetic_equipped", "@cosmetic_" .. itemId)
	end
end

-- Their own character, or the clothes of the game over it (D43).
local function onLook(player: Player, look: any)
	if not RateLimit.allow(player, "Cosmetic_Look", 2) then
		return
	end
	local data = getData(player)
	if not data or (look ~= CosmeticsConfig.LOOK_OWN and look ~= CosmeticsConfig.LOOK_GAME) then
		return
	end
	data.tampilan = look
	Cosmetics.sync(player)
end

function Cosmetics.start()
	Remotes.Cosmetic_Buy.OnServerEvent:Connect(onBuy)
	Remotes.Cosmetic_Equip.OnServerEvent:Connect(onEquip)
	Remotes.Cosmetic_Look.OnServerEvent:Connect(onLook)
	PlayerData.onLoaded(function(player)
		Cosmetics.sync(player)
		player.CharacterAdded:Connect(function(character)
			task.wait(0.3) -- let the character finish assembling
			if character.Parent then
				applyVisual(player)
			end
		end)
		-- the player's own shirt and jacket arrive last: dress once more over them
		player.CharacterAppearanceLoaded:Connect(function()
			applyVisual(player)
		end)
	end)
end

return Cosmetics
