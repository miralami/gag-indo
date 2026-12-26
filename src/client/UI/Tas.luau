--!strict
-- Tas: the inventory, a window of its own (the bag button, the key B, the barn door). Left the kinds of things, then the player's
-- own character with what it wears, holds and carries round it, the slots, and what can be done with the chosen thing.
-- Also names what players hold up in the hand. The server decides (Farm/KebunService, Monetization/Cosmetics).

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared.Config.Cosmetics)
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
local NavBridge = require(script.Parent.NavBridge)
local Theme = require(script.Parent.Theme)

local Tas = {}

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
	chosen: boolean?, -- the seed in use, the thing worn
}
type Press = { kind: string, text: string, act: () -> () }

local player = Players.LocalPlayer
local SHELVES = {
	{ id = "karung", icon = "sack" },
	{ id = "gudang", icon = "lumbung" },
	{ id = "bibit", icon = "seed" },
	{ id = "barang", icon = "ikan" },
	{ id = "baju", icon = "baju_batik" },
	{ id = "muatan", icon = "pikap" },
}
-- Drawn at this size and scaled as a whole, so it is the same window on a phone and on a big screen.
local WIDTH, HEIGHT = 828, 380
local CELL, GAP, COLUMNS, ROWS = 54, 6, 5, 4

-- Two stacks of one crop differ in what happened to them: a small picture says what.
local TRAIT_ICONS = {
	oplosan = "warning",
	basah = "steal",
	kering = "calendar",
	organik = "garden",
	bersertifikat = "reputation",
	jemuran = "hat",
	olahan = "dapur",
}

local shelf = "karung"
local selected: string? = nil
local onShown: (boolean) -> () = function(_shown) end
local show: ((boolean) -> ())? = nil
local refresh: (boolean?) -> () = function(_force) end

local function t(key: string, ...: any): string
	return Strings.get(Language.current(), key, ...)
end

local function rp(amount: number): string
	return "Rp " .. Strings.formatNumber(math.floor(amount + 0.5), Language.current())
end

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

local function wornIn(slot: string): string?
	local itemId = player:GetAttribute("Pakai_" .. slot)
	return if type(itemId) == "string" and itemId ~= "" then itemId else nil
end

-- What lies on each shelf ----------------------------------------------------------------------------------------------

local function seeds(): { Box }
	local list: { Box } = {}
	for _, cropId in Crops.order do
		local count = num("Seed_" .. cropId)
		if count > 0 then
			table.insert(list, {
				id = cropId,
				icon = "crop_" .. cropId,
				name = t("tas_seed", "@crop_" .. cropId),
				count = count,
				note = t("tas_seed_note", math.floor(Crops.list[cropId].growSeconds)),
				chosen = player:GetAttribute("SelectedSeed") == cropId,
			})
		end
	end
	return list
end

local function things(): { Box }
	local list: { Box } = {}
	for itemId, count in ClientState.get("items") or {} do
		local fishId = string.match(itemId, "^ikan_(.+)$")
		if type(count) == "number" and count > 0 and not string.match(itemId, "^seed_") then
			local fish = fishId and Mancing.list[fishId]
			local gift = string.match(itemId, "^hadiah_") ~= nil
			table.insert(list, {
				id = itemId,
				icon = if Visuals.icons[itemId]
					then itemId
					elseif fishId then "ikan"
					elseif itemId == "jaminanKilat" then "lock"
					else "cheat",
				name = t(if fishId or gift then itemId else "item_" .. itemId),
				count = count,
				tier = if fish and fish.rare then "langka" else nil,
				note = t(if fishId then "tas_fish_note" elseif gift then "tas_gift_note" else "tas_item_note"),
				value = if fish then fish.price else nil,
			})
		end
	end
	table.sort(list, function(a, b)
		return if (a.value or 0) ~= (b.value or 0) then (a.value or 0) > (b.value or 0) else a.id < b.id
	end)
	return list
end

local function clothes(): { Box }
	local list: { Box } = {}
	for _, itemId in Cosmetics.order do
		if player:GetAttribute("Cosmetic_" .. itemId) == true then
			local slot = Cosmetics.list[itemId].slot
			table.insert(list, {
				id = itemId,
				icon = Cosmetics.icon(itemId),
				name = t("cosmetic_" .. itemId),
				count = 1,
				note = t("cosmetic_note_" .. itemId),
				chosen = wornIn(slot) == itemId,
			})
		end
	end
	return list
end

-- The boxes of the open shelf, dearest first.
local function boxes(): { Box }
	if shelf == "bibit" then
		return seeds()
	elseif shelf == "barang" then
		return things()
	elseif shelf == "baju" then
		return clothes()
	end
	local list: { Box } = {}
	local locks = (ClientState.get("kebun") or {}).kunci or {}
	for key, stack in stacksOf(shelf) do
		if type(stack) == "table" and Crops.list[stack.crop] and type(stack.count) == "number" and stack.count > 0 then
			table.insert(list, {
				id = key,
				icon = "crop_" .. stack.crop,
				name = t("crop_" .. stack.crop),
				count = math.floor(stack.count),
				tier = stack.tier,
				hot = table.find(stack.traits or {}, "oplosan") ~= nil,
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

local function room(): (number, number)
	if shelf == "karung" then
		return num("HarvestCount"), num("SackCapacity")
	elseif shelf == "gudang" then
		return num("GudangUsed"), num("GudangCapacity")
	elseif shelf == "muatan" then
		local used = 0
		for _, stack in stacksOf("muatan") do
			used += if type(stack.count) == "number" then stack.count else 0
		end
		return used, (ClientState.get("muatan") or {}).capacity or 0
	end
	return 0, 0
end

local function presses(box: Box): { Press }
	local out: { Press } = {}
	local function add(kind: string, key: string, act: () -> ())
		table.insert(out, { kind = kind, text = t(key), act = act })
	end
	local function tas(action: string)
		return function()
			Remotes.Tas_Act:FireServer(action, shelf, box.id)
		end
	end
	if shelf == "bibit" then
		if not box.chosen then
			add("primary", "tas_choose", function()
				Remotes.Farm_SelectSeed:FireServer(box.id)
			end)
		end
	elseif shelf == "baju" then
		add(
			if box.chosen then "secondary" else "primary",
			if box.chosen then "phone_cosmetic_unequip" else "phone_cosmetic_equip",
			function()
				Remotes.Cosmetic_Equip:FireServer(box.id)
			end
		)
		local own = Cosmetics.look(player:GetAttribute("Tampilan")) == Cosmetics.LOOK_OWN
		add("secondary", if own then "tas_look_game" else "tas_look_own", function()
			Remotes.Cosmetic_Look:FireServer(if own then Cosmetics.LOOK_GAME else Cosmetics.LOOK_OWN)
		end)
	elseif shelf == "karung" or shelf == "gudang" then
		if shelf == "karung" and not box.hot then
			add("primary", "tas_store", tas("simpan"))
		elseif shelf == "gudang" then
			add("primary", "tas_take", tas("ambil"))
		end
		add("secondary", if player:GetAttribute("Pegang") then "tas_drop" else "tas_hold", tas("pegang"))
		add("secondary", if box.locked then "tas_unlock" else "tas_lock", tas("kunci"))
	end
	return out
end

-- One slot: dark, with the picture filling it. Empty ones are drawn too: a bag has room, and shows it.
local function slotFrame(class: string, props: { [string]: any }, tier: string?, on: boolean?): any
	local colored = tier ~= nil and tier ~= "biasa"
	local fill = Kit.color("bagSlot")
	local slot = Theme.new(class, {
		Size = UDim2.fromOffset(CELL, CELL),
		BackgroundColor3 = if colored then tierColor(tier):Lerp(fill, 0.35) else fill,
		BorderSizePixel = 0,
	}, {
		Theme.corner(nil, 8),
		Theme.new("UIStroke", {
			Color = if on
				then Kit.boldColor("take")
				elseif colored then tierColor(tier):Lerp(Kit.boldColor("cream"), 0.3)
				else Kit.color("bagLine"),
			Thickness = if on then 3 else 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
	})
	if slot:IsA("TextButton") then
		slot.Text = ""
		slot.AutoButtonColor = true
		Kit.plainSelection(slot)
	end
	for key, value in props do
		if key ~= "Parent" then
			slot[key] = value
		end
	end
	slot.Parent = props.Parent
	return slot
end

local function picture(name: string, size: number, parent: Instance, faded: number?): GuiObject
	local icon = Icons.make(name, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		Parent = parent,
	})
	if faded and icon:IsA("ImageLabel") then
		icon.ImageTransparency = faded
		icon.ImageColor3 = Kit.color("bagSoft")
	end
	return icon
end

local function words(props: { [string]: any }): TextLabel
	local label = Kit.text("body", props)
	label.TextColor3 = props.TextColor3 or Kit.boldColor("cream")
	return label
end

local function heavy(label: TextLabel): TextLabel
	label.FontFace = Theme.weight(Enum.FontWeight.ExtraBold)
	return label
end

-- The character --------------------------------------------------------------------------------------------------------

local function portrait(parent: Instance): (() -> (), (boolean) -> ())
	local view = Theme.new("ViewportFrame", {
		Name = "Badan",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Kit.color("bagSoft"),
		LightColor = Kit.boldColor("cream"),
		LightDirection = Vector3.new(0.6, -1, 1),
		Active = true,
		Parent = parent,
	})
	local world = Instance.new("WorldModel")
	world.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 28
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0.7, -20), Vector3.new(0, 0.1, 0))
	camera.Parent = view
	view.CurrentCamera = camera

	-- A copy that mirrors the living character part by part, every frame: joints do not work in here, and this way it breathes along.
	local mirror: { { live: BasePart, copy: BasePart } } = {}
	local yaw, held = math.rad(-14), nil :: Vector3?
	local function draw()
		world:ClearAllChildren()
		table.clear(mirror)
		local character = player.Character
		if not character or not character:FindFirstChild("HumanoidRootPart") then
			return
		end
		local living: { BasePart } = {}
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") then
				table.insert(living, part)
				part:SetAttribute("Cermin", #living) -- how the copy knows whom it mirrors
			end
		end
		character.Archivable = true
		local clone = character:Clone()
		if not clone then
			return
		end
		for _, item in clone:GetDescendants() do
			local live = living[item:GetAttribute("Cermin")]
			if item:IsA("BasePart") and live then
				item.Anchored = true
				table.insert(mirror, { live = live, copy = item })
			elseif
				item:IsA("LuaSourceContainer")
				or item:IsA("Sound")
				or item:IsA("BillboardGui")
				or item:IsA("Constraint")
				or item:IsA("JointInstance")
				or item:IsA("WeldConstraint")
			then
				item:Destroy()
			end
		end
		clone.Parent = world
	end
	RunService.PreRender:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if #mirror == 0 or not root or not root:IsA("BasePart") then
			return
		end
		local turn = CFrame.Angles(0, yaw, 0) * root.CFrame:Inverse()
		for _, pair in mirror do
			pair.copy.CFrame = turn * pair.live.CFrame
		end
	end)
	view.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			held = input.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		local from = held
		if
			from
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			yaw += (input.Position.X - from.X) * 0.012
			held = input.Position
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			held = nil
		end
	end)
	return draw, function(on: boolean)
		if not on then
			world:ClearAllChildren()
			table.clear(mirror)
		end
	end
end

-- Round the character: what it wears, holds and carries.
local ROUND = {
	{ id = "kepala", x = 0, y = 0, empty = "baju_caping" },
	{ id = "muka", x = 0, y = 1, empty = "baju_kacamata" },
	{ id = "badan", x = 0, y = 2, empty = "baju_kaos" },
	{ id = "pinggang", x = 1, y = 0, empty = "baju_sarung" },
	{ id = "tangan", x = 1, y = 1, empty = "tangan" },
	{ id = "punggung", x = 1, y = 2, empty = "sack" },
}

local function drawRound(pane: Frame)
	for _, old in pane:GetChildren() do
		if old:IsA("TextButton") then
			old:Destroy()
		end
	end
	for _, place in ROUND do
		local icon, tier: string?, count: string? = nil :: string?, nil, nil
		local itemId = wornIn(place.id)
		if itemId then
			icon = Cosmetics.icon(itemId)
		elseif place.id == "tangan" and type(player:GetAttribute("Pegang")) == "string" then
			local held = string.split(player:GetAttribute("Pegang") :: string, "|")
			icon, tier = "crop_" .. held[1], held[2]
		elseif place.id == "punggung" then
			icon, count = "sack", num("HarvestCount") .. "/" .. num("SackCapacity")
		end
		local button = slotFrame("TextButton", {
			Name = "Slot_" .. place.id,
			AnchorPoint = Vector2.new(place.x, 0),
			Position = UDim2.new(place.x, if place.x == 0 then 8 else -8, 0, 10 + place.y * 82),
			ZIndex = 3,
			Parent = pane,
		}, tier)
		button.BackgroundTransparency = if icon then 0 else 0.35
		picture(icon or place.empty, if icon then 44 else 30, button, if icon then nil else 0.55)
		local name = words({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, 3),
			Size = UDim2.fromOffset(78, 17),
			Text = count or t("tas_slot_" .. place.id),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = if icon then Kit.boldColor("cream") else Kit.color("bagSoft"),
			ZIndex = 3,
			Parent = button,
		})
		heavy(name)
		button.Activated:Connect(function()
			Audio.play("ui_click")
			if itemId then
				shelf, selected = "baju", itemId
			elseif place.id == "tangan" and icon then
				Remotes.Tas_Act:FireServer("pegang", "karung", "") -- puts it away, wherever it came from
			elseif place.id == "tangan" or place.id == "punggung" then
				shelf, selected = "karung", nil
			else
				shelf, selected = "baju", nil
			end
			refresh(true)
		end)
	end
end

-- The slots and the chosen thing ---------------------------------------------------------------------------------------

local function drawSlot(grid: Instance, box: Box, order: number, on: boolean)
	local button =
		slotFrame("TextButton", { Name = "Box_" .. box.id, LayoutOrder = order, Parent = grid }, box.tier, on)
	if box.hot then
		button.BackgroundColor3 = Kit.color("merah")
	end
	picture(box.icon, 42, button)
	if box.count > 1 or box.stack then
		local count = Kit.outlined({
			Name = "Count",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -4, 1, -1),
			Size = UDim2.new(1, -6, 0, 18),
			Text = tostring(box.count),
			TextSize = 16,
			ZIndex = 3,
			Parent = button,
		})
		count.TextXAlignment = Enum.TextXAlignment.Right
	end
	local trait = box.stack and (box.stack.traits or {})[1]
	if trait and TRAIT_ICONS[trait] then
		Icons.make(TRAIT_ICONS[trait], {
			Name = "Trait",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -2, 0, 2),
			Size = UDim2.fromOffset(20, 20),
			ZIndex = 3,
			Parent = button,
		})
	end
	if box.locked then
		Icons.make(
			"lock",
			{ Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(18, 18), ZIndex = 3, Parent = button }
		)
	end
	if box.chosen then -- in use: a yellow corner
		Theme.new("Frame", {
			Name = "InUse",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 4),
			Size = UDim2.fromOffset(12, 12),
			BackgroundColor3 = Kit.boldColor("buy"),
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = button,
		}, { Theme.corner(nil, 999), Theme.new("UIStroke", { Color = Theme.ink, Thickness = 2 }) })
	end
	button.Activated:Connect(function()
		Audio.play("ui_click")
		selected = box.id
		refresh(true)
	end)
end

local function drawDetail(pane: Frame, box: Box?)
	pane:ClearAllChildren()
	Theme.corner(pane, 10)
	if not box then
		picture(if shelf == "baju" then "baju_kaos" else "sack", 72, pane, 0.6).Position = UDim2.new(0.5, 0, 0, 64)
		words({
			Position = UDim2.fromOffset(12, 112),
			Size = UDim2.new(1, -24, 0, 130),
			Text = t("tas_hint_" .. shelf),
			TextSize = 15,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextColor3 = Kit.color("bagSoft"),
			Parent = pane,
		})
		return
	end
	local plate = slotFrame("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(76, 76),
		Parent = pane,
	}, box.tier)
	picture(box.icon, 64, plate)
	local title = words({
		Position = UDim2.fromOffset(6, 92),
		Size = UDim2.new(1, -12, 0, 22),
		Text = box.name,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = pane,
	})
	heavy(title)
	local sub = {}
	if box.tier and box.stack then
		table.insert(sub, t("tier_" .. box.tier))
	end
	for _, trait in (box.stack or {}).traits or {} do
		table.insert(sub, t("trait_" .. trait))
	end
	if shelf == "baju" then
		table.insert(sub, t("tas_slot_" .. Cosmetics.list[box.id].slot))
	elseif box.count > 1 or box.stack then
		table.insert(sub, t("tas_count", box.count))
	end
	words({
		Position = UDim2.fromOffset(6, 114),
		Size = UDim2.new(1, -12, 0, 18),
		Text = table.concat(sub, " · "),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = if Tiers.isRare(box.tier) then Kit.boldColor("take") else Kit.color("bagSoft"),
		Parent = pane,
	})
	local list = presses(box)
	local lines = {}
	if box.stack then
		table.insert(lines, t("tas_worth", rp(box.value or 0), rp((box.value or 0) * box.count)))
		if box.hot then
			table.insert(lines, t("tas_hot"))
		elseif box.locked then
			table.insert(lines, t("tas_locked"))
		end
	elseif box.note then
		table.insert(lines, box.note)
	end
	words({
		Position = UDim2.fromOffset(8, 136),
		Size = UDim2.new(1, -16, 1, -(136 + #list * 42 + 10)),
		Text = table.concat(lines, "\n"),
		TextSize = 14,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = pane,
	})
	for index, press in list do
		local _, button = Kit.button(press.kind, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 8, 1, -8 - (#list - index) * 42),
			Size = UDim2.new(1, -16, 0, 38),
			Text = press.text,
			Parent = pane,
		})
		button.TextSize = 16
		button.Activated:Connect(function()
			Audio.play("ui_click")
			press.act()
		end)
	end
end

-- The window -----------------------------------------------------------------------------------------------------------

local function signature(): string
	local parts = {
		shelf,
		tostring(selected),
		Language.current(),
		tostring(player:GetAttribute("Pegang")),
		tostring(player:GetAttribute("SelectedSeed")),
		tostring(player:GetAttribute("Tampilan")),
		num("HarvestCount") .. "/" .. num("SackCapacity"),
	}
	for _, slot in Cosmetics.slots do
		table.insert(parts, wornIn(slot) or "-")
	end
	for _, box in boxes() do
		table.insert(parts, `{box.id}{box.count}{box.locked}{box.chosen}{box.value}`)
	end
	local used, capacity = room()
	table.insert(parts, used .. "/" .. capacity)
	return table.concat(parts, "|")
end

local function build()
	local gui = Theme.screenGui("Tas", 22)
	gui.IgnoreGuiInset = true
	local root = Theme.new("TextButton", { -- a press beside the window closes it
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Selectable = false,
		Visible = false,
		Parent = gui,
	})
	local window = Theme.new("TextButton", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundColor3 = Kit.color("bagPanel"),
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Selectable = false,
		Parent = root,
	}, {
		Theme.corner(nil, 16),
		Theme.new("UIStroke", {
			Color = Kit.boldColor("coinDeep"),
			Thickness = 4,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
	})
	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local screen = gui.AbsoluteSize
		local top = GuiService:GetGuiInset().Y -- under Roblox's own buttons, which lie over everything of ours
		scale.Scale = math.clamp(math.min(screen.X * 0.96 / WIDTH, (screen.Y - top) * 0.96 / HEIGHT), 0.5, 1.7)
		window.Position = UDim2.new(0.5, 0, 0.5, top / 2)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local title = Kit.outlined({
		Position = UDim2.fromOffset(16, 6),
		Size = UDim2.fromOffset(420, 34),
		TextSize = 26,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = window,
	})
	local close = Kit.closeButton({ Position = UDim2.new(1, -6, 0, 4), Parent = window })
	local money = heavy(words({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -62, 0, 8),
		Size = UDim2.fromOffset(200, 30),
		TextSize = 18,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Kit.boldColor("coinHi"),
		Parent = window,
	}))

	local top, tall = 46, HEIGHT - 54
	local function pane(name: string, x: number, width: number): Frame
		return Theme.new("Frame", {
			Name = name,
			Position = UDim2.fromOffset(x, top),
			Size = UDim2.fromOffset(width, tall),
			BackgroundColor3 = Kit.color("bagWell"),
			BorderSizePixel = 0,
			Parent = window,
		}, { Theme.corner(nil, 10) })
	end
	local rail = Theme.new("Frame", {
		Name = "Rail",
		Position = UDim2.fromOffset(8, top),
		Size = UDim2.fromOffset(54, tall),
		BackgroundTransparency = 1,
		Parent = window,
	}, { Theme.new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local body = pane("Character", 70, 240)
	body.BackgroundColor3 = Kit.boldColor("ring") -- the gradient multiplies it
	Theme.new("UIGradient", {
		Color = ColorSequence.new(Kit.color("bagLine"), Kit.color("bagPanel")),
		Rotation = 90,
		Parent = body,
	})
	local shelfPane = pane("Shelf", 318, 316)
	local detail = pane("Detail", 642, WIDTH - 650)
	local drawBody, bodyOn = portrait(body)

	local shelfName = Kit.outlined({
		Position = UDim2.fromOffset(12, 5),
		Size = UDim2.new(1, -120, 0, 26),
		TextSize = 20,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = shelfPane,
	})
	local fill = heavy(words({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 5),
		Size = UDim2.fromOffset(110, 26),
		TextSize = 16,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = shelfPane,
	}))
	local track = Theme.new("Frame", {
		Position = UDim2.fromOffset(10, 32),
		Size = UDim2.new(1, -20, 0, 6),
		BackgroundColor3 = Kit.color("bagSlot"),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = shelfPane,
	}, { Theme.corner(nil, 3) })
	local bar = Theme.new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = track })
	local scroll = Theme.new("ScrollingFrame", {
		Name = "Slots",
		Position = UDim2.fromOffset(4, 42),
		Size = UDim2.new(1, -8, 0, ROWS * (CELL + GAP) + 2),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Kit.color("bagSoft"),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = shelfPane,
	})
	local footer = Theme.new("Frame", {
		Name = "Footer",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -4),
		Size = UDim2.new(1, -16, 0, 38),
		BackgroundTransparency = 1,
		Parent = shelfPane,
	})

	local function drawRail()
		for _, old in rail:GetChildren() do
			if old:IsA("TextButton") then
				old:Destroy()
			end
		end
		for order, entry in SHELVES do
			local on = entry.id == shelf
			if entry.id ~= "muatan" or (ClientState.get("muatan") or {}).id ~= "" then
				local button = slotFrame("TextButton", {
					Name = "Shelf_" .. entry.id,
					Size = UDim2.fromOffset(54, 49),
					LayoutOrder = order,
					Parent = rail,
				}, nil, on)
				if on then
					button.BackgroundColor3 = Kit.color("kunyit")
				end
				picture(entry.icon, 38, button)
				button.Activated:Connect(function()
					Audio.play("ui_click")
					shelf, selected = entry.id, nil
					refresh(true)
				end)
			end
		end
	end

	local function drawFooter(used: number)
		footer:ClearAllChildren()
		local text, act = nil :: string?, nil :: (() -> ())?
		if shelf == "karung" then
			text, act = "tas_store_all", function()
				Remotes.Storage_Deposit:FireServer()
			end
		elseif shelf == "gudang" then
			text, act = "tas_take_all", function()
				Remotes.Storage_Withdraw:FireServer()
			end
		elseif shelf == "baju" or shelf == "bibit" then
			local page = if shelf == "baju" then "dekor" else "bibit"
			text, act =
				"tas_shop_" .. shelf, function()
					Tas.hide()
					require(script.Parent.Phone).openToko(page)
				end
		end
		if not text or not act then
			return
		end
		local idle = used == 0 and (shelf == "karung" or shelf == "gudang")
		local _, button = Kit.button(if idle then "disabled" else "secondary", {
			Size = UDim2.fromScale(1, 1),
			Text = t(text),
			Parent = footer,
		})
		button.TextSize = 16
		button.Activated:Connect(function()
			if button.Active then
				Audio.play("ui_click")
				act()
			end
		end)
	end

	local drawn = ""
	refresh = function(force: boolean?)
		if not root.Visible then
			return
		end
		money.Text = rp(num("Cash"))
		local now = signature()
		if now == drawn and not force then
			return
		end
		title.Text = t("tas_title")
		drawRail()
		drawRound(body)
		local list = boxes()
		local pick: Box? = nil
		for _, box in list do
			if box.id == selected then
				pick = box
			end
		end
		pick = pick or list[1]
		selected = if pick then pick.id else nil
		drawn = signature()
		local used, capacity = room()
		shelfName.Text = t("tas_" .. shelf)
		fill.Text = if capacity > 0 then used .. "/" .. capacity else ""
		track.Visible = capacity > 0
		bar.Size = UDim2.fromScale(math.clamp(used / math.max(1, capacity), 0, 1), 1)
		bar.BackgroundColor3 = Kit.boldColor(if used >= capacity then "risky" else "up")
		scroll:ClearAllChildren()
		Theme.new("UIGridLayout", {
			CellSize = UDim2.fromOffset(CELL, CELL),
			CellPadding = UDim2.fromOffset(GAP, GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = scroll,
		})
		Theme.new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 5), Parent = scroll })
		for index, box in list do
			drawSlot(scroll, box, index, box.id == selected)
		end
		for index = #list + 1, math.max(COLUMNS * ROWS, math.ceil(#list / COLUMNS) * COLUMNS) do
			local empty = slotFrame("Frame", { Name = "Empty", LayoutOrder = index, Parent = scroll })
			empty.BackgroundTransparency = 0.55
			local line = empty:FindFirstChildOfClass("UIStroke")
			if line then
				line.Transparency = 0.6
			end
		end
		drawDetail(detail, pick)
		drawFooter(used)
	end

	-- The copy of the character is made anew a moment after its looks changed.
	local dirty: number? = nil
	local function dress()
		dirty = os.clock() + 0.45
	end
	for _, slot in Cosmetics.slots do
		player:GetAttributeChangedSignal("Pakai_" .. slot):Connect(dress)
	end
	player:GetAttributeChangedSignal("Pegang"):Connect(dress)
	player:GetAttributeChangedSignal("Tampilan"):Connect(dress)
	RunService.Heartbeat:Connect(function()
		if dirty and os.clock() > dirty then
			dirty = nil
			if root.Visible then
				drawBody()
			end
		end
	end)

	local function set(on: boolean)
		if on == root.Visible then
			refresh(true)
			return
		end
		Audio.play(if on then "ui_open" else "ui_close")
		root.Visible = on
		onShown(on)
		if on then
			fit()
			Kit.open(window)
			drawBody()
			refresh(true)
		else
			bodyOn(false)
		end
	end
	local function hide()
		set(false)
	end
	close.Activated:Connect(hide)
	root.Activated:Connect(hide)
	NavBridge.register("tas", { root = root, default = close, onClose = hide, closable = true })
	local function changed()
		refresh()
	end
	ClientState.onChanged(changed)
	player.AttributeChanged:Connect(changed)
	for _, name in { "InRaid", "InJail" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			if player:GetAttribute(name) and root.Visible then
				hide()
			end
		end)
	end
	show = set
end

local function ensure(): (boolean) -> ()
	if not show then
		build()
	end
	return show :: (boolean) -> ()
end

-- Opens the bag on one shelf: "karung", "gudang", "bibit", "barang", "baju", "muatan".
function Tas.show(which: string?, box: string?)
	for _, entry in SHELVES do
		if entry.id == which then
			shelf, selected = which, box
		end
	end
	ensure()(true)
end

function Tas.hide()
	if show then
		show(false)
	end
end

function Tas.isOpen(): boolean
	local gui = player:FindFirstChild("PlayerGui")
	local window = gui and gui:FindFirstChild("Tas")
	local root = window and window:FindFirstChild("Root")
	return root ~= nil and (root :: any).Visible == true
end

-- The phone hides its buttons and the HUD while the bag is open.
function Tas.onShown(callback: (boolean) -> ())
	onShown = callback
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
		Text = t("tas_held", "@crop_" .. tostring(model:GetAttribute("Crop")), "@tier_" .. tier),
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
