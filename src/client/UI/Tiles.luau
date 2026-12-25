-- Tiles: local-only presentation of plots.
--  * Hides prompts on other players' plots (the server still checks ownership).
--  * Localizes prompt text for tiles, Pasar, Tengkulak Gelap, Pak RT, Pos Polisi, Warung.
--  * Shows countdown / hot labels above tiles.
-- Uses CollectionService tags so it keeps working when tiles stream in/out.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared.Config.Game)
local Strings = require(Shared.Strings)
local TileLabel = require(Shared.TileLabel)
local Patroli = require(Shared.Config.Patroli)
local Tani = require(Shared.Config.Tani)
local Theme = require(script.Parent.Theme)
local Language = require(script.Parent.Parent.Language)

local player = Players.LocalPlayer
local PROMPT_DISTANCE = 8 -- matches PlotService

local Tiles = {}

local function isMine(tile: BasePart): boolean
	local plot = tile.Parent
	return plot ~= nil and plot:GetAttribute("OwnerUserId") == player.UserId
end

local function formatTime(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function Tiles.mount(_lang: string)
	local function t(key: string, ...: any): string
		return Strings.get(Language.current(), key, ...)
	end

	-- [tile] = connections to clean up when it streams out
	local tracked: { [BasePart]: { RBXScriptConnection } } = {}

	local function applyPrompt(tile: BasePart)
		local prompt = tile:FindFirstChild("Prompt") :: ProximityPrompt?
		if not prompt then
			return
		end
		-- Hide other players' prompts locally by shrinking their range to 0.
		-- (We don't touch Enabled: the server owns it, and a local override would stick.)
		local hoe = tile:FindFirstChild("Cangkul") :: ProximityPrompt?
		if hoe then
			hoe.MaxActivationDistance = if isMine(tile) then PROMPT_DISTANCE else 0
			hoe.ObjectText = t("prompt_tile")
			hoe.ActionText = t(if player:GetAttribute("Capek") then "prompt_capek" else "prompt_cangkul")
		end
		if not isMine(tile) then
			prompt.MaxActivationDistance = 0
			return
		end
		prompt.MaxActivationDistance = PROMPT_DISTANCE
		local state = tile:GetAttribute("State")
		prompt.ObjectText = t("prompt_tile")
		local thirsty = state == "growing" and tile:GetAttribute("Haus") == true
		if player:GetAttribute("Capek") and (state == "empty" or state == "ready" or thirsty) then
			prompt.ActionText = t("prompt_capek")
		elseif state == "empty" and tile:GetAttribute("Mentah") then
			prompt.ActionText = t("prompt_cangkul")
		elseif thirsty or (state == "empty" and tile:GetAttribute("Kering")) then
			prompt.ActionText = t("prompt_siram")
		elseif state == "empty" then
			local plan = tile:GetAttribute("Rencana") -- the bed's own crop, while there is seed for it
			local seed = if type(plan) == "string" and (player:GetAttribute("Seed_" .. plan) or 0) > 0
				then plan
				else player:GetAttribute("SelectedSeed") or "padi"
			prompt.ActionText = t("prompt_plant", "@crop_" .. seed)
		elseif state == "ready" then
			prompt.ActionText = t(if Tani.minigameLama then "prompt_harvest" else "prompt_cabut")
		elseif state == "growing" then
			prompt.ActionText = t("prompt_growing")
		elseif state == "buy" then
			prompt.ActionText = t("prompt_buy_tile", tile:GetAttribute("Price") or 0)
		end
	end

	local function track(instance: Instance)
		if not instance:IsA("BasePart") or tracked[instance] then
			return
		end
		local tile = instance :: BasePart
		local connections = {}
		table.insert(
			connections,
			tile.AttributeChanged:Connect(function()
				applyPrompt(tile)
			end)
		)
		table.insert(
			connections,
			tile.ChildAdded:Connect(function(child)
				if child.Name == "Prompt" or child.Name == "Cangkul" then
					applyPrompt(tile)
				end
			end)
		)
		local plot = tile.Parent
		if plot then
			table.insert(
				connections,
				plot:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
					applyPrompt(tile)
				end)
			)
		end
		tracked[tile] = connections
		applyPrompt(tile)
	end

	local function untrack(instance: Instance)
		local connections = tracked[instance :: BasePart]
		if connections then
			for _, connection in connections do
				connection:Disconnect()
			end
			tracked[instance :: BasePart] = nil
		end
	end

	for _, tile in CollectionService:GetTagged("Tile") do
		track(tile)
	end
	CollectionService:GetInstanceAddedSignal("Tile"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("Tile"):Connect(untrack)

	-- Selected seed changes the "Tanam X" text
	for _, name in { "SelectedSeed", "Capek" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			for tile in tracked do
				applyPrompt(tile)
			end
		end)
	end

	---------------------------------------------------------------- NPC/stall prompts
	local staticPrompts: { [string]: { objectKey: string, actionKey: string } } = {
		PasarPrompt = { objectKey = "prompt_pasar", actionKey = "prompt_sell" },
		GelapPrompt = { objectKey = "prompt_gelap", actionKey = "prompt_sell_gelap" },
		PakRTPrompt = { objectKey = "prompt_pakrt", actionKey = "prompt_bribe" },
		SyukuranPrompt = { objectKey = "prompt_pakrt", actionKey = "prompt_syukuran" },
		PolisiPrompt = { objectKey = "prompt_polisi", actionKey = "prompt_lapor" },
		WarungPrompt = { objectKey = "prompt_warung", actionKey = "prompt_warung_chat" },
		MotorPrompt = { objectKey = "prompt_motor", actionKey = "prompt_motor_ride" },
		BecakPrompt = { objectKey = "prompt_becak", actionKey = "prompt_motor_ride" },
		PikapPrompt = { objectKey = "garasi_pikap", actionKey = "prompt_motor_ride" },
		JemuranPrompt = { objectKey = "prompt_jemuran", actionKey = "prompt_jemuran_empty" },
		LahanPrompt = { objectKey = "prompt_lahan", actionKey = "prompt_lahan_buy" },
		BecakSitPrompt = { objectKey = "prompt_becak", actionKey = "prompt_becak_sit" },
		KursiPrompt = { objectKey = "prompt_kursi", actionKey = "prompt_becak_sit" },
		LesehanPrompt = { objectKey = "prompt_lesehan", actionKey = "prompt_becak_sit" },
		PatroliPrompt = { objectKey = "prompt_patroli", actionKey = "prompt_patroli_coffee" },
		OjekPrompt = { objectKey = "prompt_ojek", actionKey = "prompt_ojek_go" },
		KentonganPrompt = { objectKey = "prompt_kentongan", actionKey = "prompt_kentongan_hit" },
	}

	local function localizePrompt(prompt: Instance)
		if not prompt:IsA("ProximityPrompt") then
			return
		end
		for tag, keys in staticPrompts do
			if CollectionService:HasTag(prompt, tag) then
				prompt.ObjectText = t(keys.objectKey)
				if tag == "PakRTPrompt" then
					prompt.ActionText = t(keys.actionKey, player:GetAttribute("BribePrice") or 100)
				elseif tag == "SyukuranPrompt" then
					local due = player:GetAttribute("SyukuranUntuk")
					prompt.Enabled = type(due) == "string" -- only this player's screen
					if type(due) == "string" then
						prompt.ActionText = t(keys.actionKey, "@rank_" .. due, GameConfig.syukuranCost(due))
					end
				elseif tag == "PatroliPrompt" then
					prompt.ActionText = t(keys.actionKey, Patroli.coffee(player:GetAttribute("Cash")))
				elseif tag == "LahanPrompt" then
					prompt.ActionText = t(keys.actionKey, prompt:GetAttribute("Price") or 0)
				elseif tag == "JemuranPrompt" then
					local state = prompt:GetAttribute("State")
					prompt.ActionText = if state == "drying"
						then t("prompt_jemuran_drying", prompt:GetAttribute("Percent") or 0)
						elseif state == "dry" then t("prompt_jemuran_dry")
						else t(keys.actionKey)
				else
					prompt.ActionText = t(keys.actionKey)
				end
				return
			end
		end
	end

	for tag in staticPrompts do
		for _, prompt in CollectionService:GetTagged(tag) do
			localizePrompt(prompt)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(localizePrompt)
	end
	local function follow(prompt: Instance)
		prompt.AttributeChanged:Connect(function()
			localizePrompt(prompt)
		end)
	end
	for _, tag in { "JemuranPrompt", "LahanPrompt" } do
		for _, prompt in CollectionService:GetTagged(tag) do
			follow(prompt)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(follow)
	end
	player:GetAttributeChangedSignal("BribePrice"):Connect(function()
		for _, prompt in CollectionService:GetTagged("PakRTPrompt") do
			localizePrompt(prompt)
		end
	end)

	player:GetAttributeChangedSignal("SyukuranUntuk"):Connect(function()
		for _, prompt in CollectionService:GetTagged("SyukuranPrompt") do
			localizePrompt(prompt)
		end
	end)

	player:GetAttributeChangedSignal("Cash"):Connect(function()
		for _, prompt in CollectionService:GetTagged("PatroliPrompt") do
			localizePrompt(prompt)
		end
	end)

	Language.bind(function()
		for tile in tracked do
			applyPrompt(tile)
		end
		for tag in staticPrompts do
			for _, prompt in CollectionService:GetTagged(tag) do
				localizePrompt(prompt)
			end
		end
	end)

	-- BUG-028: up close, a plot's name sign (on the far side of the yard from the gate) lands on
	-- the same screen row as the tile labels. Standing at a plot you do not need its name, so the
	-- sign hides on this client within SIGN_HIDE_RADIUS studs and shows again from further away.
	local SIGN_HIDE_RADIUS = 36
	local function updatePlotSigns(plots: { [Instance]: boolean })
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		for plot in plots do
			local post = plot:FindFirstChild("SignPost")
			local sign = post and post:FindFirstChildWhichIsA("BillboardGui")
			if post and post:IsA("BasePart") and sign then
				sign.Enabled = not (root and (root.Position - post.Position).Magnitude < SIGN_HIDE_RADIUS)
			end
		end
	end

	-- Countdown / ready labels
	task.spawn(function()
		while true do
			local now = workspace:GetServerTimeNow()
			local plots: { [Instance]: boolean } = {}
			for tile in tracked do
				if tile.Parent then
					plots[tile.Parent] = true
				end
			end
			updatePlotSigns(plots)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local distances: { [any]: number } = {}
			for tile in tracked do
				if root and isMine(tile) then
					distances[tile] = (root.Position - tile.Position).Magnitude
				end
			end
			local nearest = TileLabel.nearest(distances)
			local slots: { [any]: TileLabel.Slot } = {}
			for tile in tracked do
				local state, readyAt = tile:GetAttribute("State"), tile:GetAttribute("ReadyAt")
				slots[tile] = {
					group = tostring(tile:GetAttribute("PlotIndex")) .. ":" .. tostring(tile:GetAttribute("BedIndex")),
					state = if type(state) == "string" then state else nil,
					readyAt = if type(readyAt) == "number" then readyAt else nil,
					order = tile:GetAttribute("TileIndex") or 0,
				}
			end
			local speakers = TileLabel.speakers(slots)
			local nearGroup = nearest and slots[nearest].group
			for tile in tracked do
				local status = tile:FindFirstChild("Status")
				local textLabel = if status then status:FindFirstChild("Label") :: TextLabel? else nil
				if textLabel then
					local state = tile:GetAttribute("State")
					local crop = tile:GetAttribute("Crop")
					local hot = tile:GetAttribute("Hot") == true
					local near = tile == nearest
					-- beside a plant, only that plant speaks; from further off, one per bed
					local speaks = near or (speakers[tile] ~= nil and slots[tile].group ~= nearGroup)
					local kind = if not speaks
						then "none"
						else TileLabel.kind({
							state = if type(state) == "string" then state else nil,
							crop = if type(crop) == "string" then crop else nil,
							near = near,
							mine = isMine(tile),
						})
					textLabel.TextSize = if near then 20 else 16
					-- above the plant, whatever its height: a durian is twice as tall as rice
					local plant = tile:FindFirstChild("Crop")
					local top = if plant and plant:IsA("BasePart") then plant.Size.Y else 0
					local sign = status :: BillboardGui
					sign.StudsOffset = Vector3.new(0, math.max(3.4, top + 1.6), 0)
					if kind == "time" or kind == "cropTime" then
						local readyAt = tile:GetAttribute("ReadyAt")
						local text = formatTime(if type(readyAt) == "number" then readyAt - now else 0)
						if kind == "cropTime" then
							text = t("crop_" .. crop) .. " " .. text
						end
						local tier = tile:GetAttribute("Tier")
						if near and type(tier) == "string" then
							text = t("tier_" .. tier) .. " " .. text -- a rare plant says so while it grows
						end
						if near and tile:GetAttribute("Haus") == true then
							text = t("tile_haus", text)
						end
						textLabel.Text = if hot and near then t("tile_hot", text) else text
						textLabel.TextColor3 = if hot then Theme.padi else Theme.paper
					elseif kind == "ready" or kind == "readyShort" then
						local count = speakers[tile] or 0
						local text = if near
							then t("tile_ready")
							elseif count > 1 then t("tile_ready_many", count)
							else t("tile_ready_short")
						textLabel.Text = if hot and near then t("tile_hot", text) else text
						textLabel.TextColor3 = if hot then Theme.senja else Theme.padi
					elseif kind == "price" then
						textLabel.Text = t("price_label", tile:GetAttribute("Price") or 0)
						textLabel.TextColor3 = Theme.paper
					else
						textLabel.Text = ""
					end
				end
			end
			task.wait(0.5)
		end
	end)
end

return Tiles
