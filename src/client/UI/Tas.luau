--!strict
-- Tas: the bag, a page of the phone. Everything a player owns as pictures in boxes: the sack on the back, the gudang, seeds, other
-- things and what lies on the vehicle. Tap a box to see what it is worth and what to do with it. Also names what players hold
-- up in the hand. The server decides (Farm/KebunService).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local Mancing = require(Shared.Config.Mancing)
local Tiers = require(Shared.Config.Tiers)
local Traits = require(Shared.Config.Traits)
local Visuals = require(Shared.Config.Visuals)
local Remotes = require(Shared.Remotes)
local Strings = require(Shared.Strings)

local Audio = require(script.Parent.Parent.Audio)
local ClientState = require(script.Parent.Parent.State)
local Language = require(script.Parent.Parent.Language)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Tas = {}

export type Ctx = {
	t: (string, ...any) -> string,
	rp: (number) -> string,
	compact: boolean,
	refresh: () -> (),
}
type Box = {
	id: string,
	icon: string,
	name: string,
	count: number,
	tier: string?,
	hot: boolean?,
	locked: boolean?,
	stack: any?,
	note: string?,
	value: number?,
	chosen: boolean?,
}

local player = Players.LocalPlayer
local SUBS = { "karung", "gudang", "bibit", "barang", "muatan" }

local sub = "karung"
local selected: string? = nil

local function num(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function tierColor(tier: string?): Color3
	local look = Visuals.rarity[tier or "biasa"]
	return Color3.fromHex(Visuals.palette[if look then look.token else "tinta_lembut"])
end

local function stackWorth(stack: any): number
	local market = ReplicatedStorage:GetAttribute("Market_" .. stack.crop) or 1
	return Crops.list[stack.crop].sellPrice * market * Tiers.multiplier(stack.tier) * Traits.multiplier(stack.traits)
end

local function stacksOf(from: string): { [string]: any }
	if from == "karung" then
		return ClientState.get("produce") or {}
	end
	local section = ClientState.get(from) -- gudang, muatan
	return if type(section) == "table" and type(section.stacks) == "table" then section.stacks else {}
end

-- The boxes of one shelf, dearest first.
local function boxes(ctx: Ctx): { Box }
	local list: { Box } = {}
	local locks = (ClientState.get("kebun") or {}).kunci or {}
	if sub == "bibit" then
		for _, cropId in Crops.order do
			local count = num("Seed_" .. cropId)
			if count > 0 then
				table.insert(list, {
					id = cropId,
					icon = "crop_" .. cropId,
					name = ctx.t("tas_seed", "@crop_" .. cropId),
					count = count,
					note = ctx.t("tas_seed_note", math.floor(Crops.list[cropId].growSeconds)),
					value = Crops.list[cropId].seedCost,
					chosen = player:GetAttribute("SelectedSeed") == cropId,
				})
			end
		end
		return list
	elseif sub == "barang" then
		for itemId, count in ClientState.get("items") or {} do
			local fishId = string.match(itemId, "^ikan_(.+)$")
			if type(count) == "number" and count > 0 and not string.match(itemId, "^seed_") then
				local fish = fishId and Mancing.list[fishId]
				local gift = string.match(itemId, "^hadiah_") ~= nil
				table.insert(list, {
					id = itemId,
					icon = if fishId
						then "ikan"
						elseif gift then "trophy"
						elseif itemId == "jaminanKilat" then "lock"
						else "cheat",
					name = ctx.t(if fishId or gift then itemId else "item_" .. itemId),
					count = count,
					tier = if fish and fish.rare then "langka" else nil,
					note = ctx.t(if fishId then "tas_fish_note" elseif gift then "tas_gift_note" else "tas_item_note"),
					value = if fish then fish.price else nil,
				})
			end
		end
		table.sort(list, function(a, b)
			return if (a.value or 0) ~= (b.value or 0) then (a.value or 0) > (b.value or 0) else a.id < b.id
		end)
		return list
	end
	for key, stack in stacksOf(sub) do
		if type(stack) == "table" and Crops.list[stack.crop] and type(stack.count) == "number" and stack.count > 0 then
			local hot = table.find(stack.traits or {}, "oplosan") ~= nil
			table.insert(list, {
				id = key,
				icon = "crop_" .. stack.crop,
				name = ctx.t("crop_" .. stack.crop),
				count = math.floor(stack.count),
				tier = stack.tier,
				hot = hot,
				locked = locks[key] == true,
				stack = stack,
				value = stackWorth(stack),
			})
		end
	end
	table.sort(list, function(a, b)
		return if a.value ~= b.value then (a.value :: number) > (b.value :: number) else a.id < b.id
	end)
	return list
end

local function drawBox(ctx: Ctx, grid: Instance, box: Box, order: number, size: number)
	local color = tierColor(box.tier)
	local rare = Tiers.isRare(box.tier)
	local on = box.id == selected
	local button = Instance.new("TextButton")
	button.Name = "Box_" .. box.id
	button.LayoutOrder = order
	button.Text = ""
	button.AutoButtonColor = true
	button.BackgroundColor3 = if box.hot
		then Kit.boldColor("risky"):Lerp(Color3.new(1, 1, 1), 0.7)
		elseif rare then color:Lerp(Color3.new(1, 1, 1), 0.72)
		else Kit.boldColor("cream")
	button.Parent = grid
	Kit.plainSelection(button)
	Theme.corner(button, 12)
	Theme.new("UIStroke", {
		Color = if on then Kit.boldColor("take") elseif box.tier and box.tier ~= "biasa" then color else Theme.ink,
		Thickness = if on then 5 else 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = button,
	})
	Icons.make(box.icon, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, if box.stack then 14 else 6),
		Size = UDim2.fromOffset(size - 38, size - 38),
		Parent = button,
	})
	local count = Kit.outlined({
		Name = "Count",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -5, 1, -2),
		Size = UDim2.new(1, -8, 0, 22),
		Text = ctx.t("tas_count", box.count),
		TextSize = 18,
		Parent = button,
	})
	count.TextXAlignment = Enum.TextXAlignment.Right
	-- two stacks of one crop differ in what happened to them: say what
	local trait = box.stack and (box.stack.traits or {})[1]
	if trait then
		local tag = Kit.text("caption", {
			Name = "Trait",
			Position = UDim2.fromOffset(6, 4),
			Size = UDim2.new(1, -12, 0, 16),
			Text = ctx.t("trait_" .. trait),
			TextXAlignment = if box.locked then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
			ZIndex = 3,
			Parent = button,
		})
		tag.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
	end
	if box.locked then
		Icons.make(
			"lock",
			{ Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(20, 20), ZIndex = 3, Parent = button }
		)
	end
	if box.chosen then
		Icons.make(
			"seed",
			{ Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(20, 20), ZIndex = 3, Parent = button }
		)
	end
	button.Activated:Connect(function()
		Audio.play("ui_click")
		selected = box.id
		ctx.refresh()
	end)
end

type Press = { kind: string, text: string, act: () -> () }

local function presses(ctx: Ctx, box: Box): { Press }
	local out: { Press } = {}
	local function add(kind: string, key: string, act: () -> ())
		table.insert(out, { kind = kind, text = ctx.t(key), act = act })
	end
	local function tas(action: string)
		return function()
			Remotes.Tas_Act:FireServer(action, sub, box.id)
		end
	end
	if sub == "bibit" then
		if not box.chosen then
			add("primary", "tas_choose", function()
				Remotes.Farm_SelectSeed:FireServer(box.id)
			end)
		end
	elseif sub == "karung" or sub == "gudang" then
		if sub == "karung" and not box.hot then
			add("primary", "tas_store", tas("simpan"))
		elseif sub == "gudang" then
			add("primary", "tas_take", tas("ambil"))
		end
		add("secondary", if player:GetAttribute("Pegang") then "tas_drop" else "tas_hold", tas("pegang"))
		add("secondary", if box.locked then "tas_unlock" else "tas_lock", tas("kunci"))
	end
	return out
end

local function drawDetail(ctx: Ctx, page: Instance, box: Box?, order: number)
	local card = Theme.new("Frame", {
		Name = "Detail",
		LayoutOrder = order,
		Size = UDim2.new(1, -6, 0, 78),
		BackgroundColor3 = Kit.boldColor("cream"),
		BorderSizePixel = 0,
		Parent = page,
	}, { Theme.corner(nil, 16), Theme.new("UIStroke", { Color = Theme.ink, Thickness = 3 }) })
	if not box then
		Kit.text("body", {
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.new(1, -28, 1, 0),
			Text = ctx.t("tas_hint_" .. sub),
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextColor3 = Theme.inkSoft,
			Parent = card,
		})
		return
	end
	Icons.make(box.icon, { Position = UDim2.fromOffset(10, 11), Size = UDim2.fromOffset(56, 56), Parent = card })
	local list = presses(ctx, box)
	local width = if ctx.compact then 86 else 104
	local taken = #list * (width + 6) + 8
	Kit.text("rowTitle", {
		Position = UDim2.fromOffset(76, 8),
		Size = UDim2.new(1, -(84 + taken), 0, 22),
		Text = box.name .. " x" .. box.count .. (if box.tier then " · " .. ctx.t("tier_" .. box.tier) else ""),
		TextColor3 = if Tiers.isRare(box.tier) then tierColor(box.tier) else Theme.ink,
		Parent = card,
	})
	local words = {}
	if box.stack then
		for _, trait in box.stack.traits or {} do
			table.insert(words, ctx.t("trait_" .. trait))
		end
		table.insert(words, ctx.t("tas_worth", ctx.rp(box.value or 0), ctx.rp((box.value or 0) * box.count)))
		if box.hot then
			table.insert(words, ctx.t("tas_hot"))
		elseif box.locked then
			table.insert(words, ctx.t("tas_locked"))
		end
	elseif box.note then
		table.insert(words, box.note)
	end
	Kit.text("body", {
		Position = UDim2.fromOffset(76, 30),
		Size = UDim2.new(1, -(84 + taken), 0, 42),
		Text = table.concat(words, " · "),
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Theme.inkSoft,
		Parent = card,
	})
	for index, press in list do
		local _, button = Kit.button(press.kind, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8 - (#list - index) * (width + 6), 0.5, 0),
			Size = UDim2.fromOffset(width, 48),
			Text = press.text,
			Parent = card,
		})
		button.Activated:Connect(function()
			Audio.play("ui_click")
			press.act()
		end)
	end
end

local function room(): (number, number)
	if sub == "karung" then
		return num("HarvestCount"), num("SackCapacity")
	elseif sub == "gudang" then
		return num("GudangUsed"), num("GudangCapacity")
	elseif sub == "muatan" then
		local used = 0
		for _, stack in stacksOf("muatan") do
			used += if type(stack.count) == "number" then stack.count else 0
		end
		return used, (ClientState.get("muatan") or {}).capacity or 0
	end
	return 0, 0
end

function Tas.open(which: string?, box: string?)
	if which and table.find(SUBS, which) then
		sub, selected = which, box
	end
end

function Tas.signature(): string
	local parts = {
		sub,
		tostring(selected),
		tostring(player:GetAttribute("Pegang")),
		tostring(player:GetAttribute("SelectedSeed")),
	}
	local locks = (ClientState.get("kebun") or {}).kunci or {}
	if sub == "bibit" then
		for _, cropId in Crops.order do
			table.insert(parts, tostring(num("Seed_" .. cropId)))
		end
	elseif sub == "barang" then
		local keys = {}
		for id, count in ClientState.get("items") or {} do
			table.insert(keys, id .. tostring(count))
		end
		table.sort(keys)
		table.insert(parts, table.concat(keys, ","))
	else
		local keys = {}
		for key, stack in stacksOf(sub) do
			local market = ReplicatedStorage:GetAttribute("Market_" .. stack.crop) or 1
			table.insert(keys, `{key}{stack.count}{locks[key] == true}{market}`)
		end
		table.sort(keys)
		table.insert(parts, table.concat(keys, ","))
		local used, capacity = room()
		table.insert(parts, used .. "/" .. capacity)
	end
	return table.concat(parts, "|")
end

function Tas.render(page: Instance, ctx: Ctx)
	local items = {}
	for _, id in SUBS do
		if id ~= "muatan" or (ClientState.get("muatan") or {}).id ~= "" then
			table.insert(items, { id = id, text = ctx.t("tas_" .. id) })
		end
	end
	Kit.capsules(page, 1, items, sub, function(id: string)
		Audio.play("ui_click")
		sub, selected = id, nil
		ctx.refresh()
	end)
	local list = boxes(ctx)
	local pick: Box? = nil
	for _, box in list do
		if box.id == selected then
			pick = box
		end
	end
	drawDetail(ctx, page, pick, 2)
	local total = 0
	for _, box in list do
		total += if box.stack then (box.value or 0) * box.count else 0
	end
	local used, capacity = room()
	if capacity > 0 then
		local actions = if sub == "karung"
			then { kind = "primary", text = ctx.t("tas_store_all"), remote = Remotes.Storage_Deposit }
			elseif sub == "gudang" then {
				kind = "secondary",
				text = ctx.t("tas_take_all"),
				remote = Remotes.Storage_Withdraw,
			}
			else nil
		Kit.row({
			parent = page,
			order = 3,
			icon = "sack",
			title = ctx.t("tas_room", used, capacity) .. " · " .. ctx.rp(total),
			subtitle = ctx.t("tas_room_" .. sub),
			progress = { value = used, max = capacity },
			action = if actions
				then {
					kind = if used > 0 then actions.kind else "disabled",
					text = actions.text,
					width = Kit.size("buttonW") + 24,
					onClick = function()
						actions.remote:FireServer()
					end,
				}
				else nil,
		})
	end
	local size = if ctx.compact then 76 else 92
	local grid = Theme.new("Frame", {
		Name = "Grid",
		LayoutOrder = 4,
		Size = UDim2.new(1, -6, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = page,
	}, {
		Theme.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(size, size),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Theme.new(
			"UIPadding",
			{ PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 4), PaddingBottom = UDim.new(0, 6) }
		),
	})
	for index, box in list do
		drawBox(ctx, grid, box, index, size)
	end
	for index = #list + 1, math.max(12, math.ceil(#list / 6) * 6) do -- empty boxes: a bag has room, and shows it
		Theme.new("Frame", {
			Name = "Empty",
			LayoutOrder = index,
			BackgroundColor3 = Theme.ink,
			BackgroundTransparency = 0.88,
			BorderSizePixel = 0,
			Parent = grid,
		}, { Theme.corner(nil, 12) })
	end
end

-- The name over what somebody holds up ------------------------------------------------------------------------------

local function label(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local plant = model:WaitForChild("Panen", 5)
	if not plant or not plant:IsA("BasePart") then
		return
	end
	local tier = tostring(model:GetAttribute("Tier"))
	local gui = Instance.new("BillboardGui")
	gui.Name = "Nama"
	gui.Size = UDim2.fromOffset(180, 26)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	gui.MaxDistance = 60
	gui.LightInfluence = 0
	local text = Kit.outlined({
		Size = UDim2.fromScale(1, 1),
		Text = Strings.get(
			Language.current(),
			"tas_held",
			"@crop_" .. tostring(model:GetAttribute("Crop")),
			"@tier_" .. tier
		),
		TextSize = 20,
		TextColor3 = if Tiers.isRare(tier) then tierColor(tier):Lerp(Color3.new(1, 1, 1), 0.35) else nil,
		Parent = gui,
	})
	text.TextXAlignment = Enum.TextXAlignment.Center
	gui.Parent = plant
end

function Tas.mount()
	CollectionService:GetInstanceAddedSignal("Dipegang"):Connect(label)
	for _, model in CollectionService:GetTagged("Dipegang") do
		task.spawn(label, model)
	end
end

return Tas
