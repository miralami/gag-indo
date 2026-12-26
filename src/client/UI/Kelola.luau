--!strict
-- Kelola: running the farm, two pages of the phone's Kebun tab. The map shows every bed: what grows, how far it is, what may be
-- planned there. The upgrades of land, tools and machines stand on one page, and the one that opens today's jam
-- (Config/Kebun) is marked. The server decides everything.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local Game = require(Shared.Config.Game)
local Garasi = require(Shared.Config.Garasi)
local Kebun = require(Shared.Config.Kebun)
local Lahan = require(Shared.Config.Lahan)
local Mesin = require(Shared.Config.Mesin)
local PetakLayout = require(Shared.PetakLayout)
local Tools = require(Shared.Config.Tools)
local Remotes = require(Shared.Remotes)

local Audio = require(script.Parent.Parent.Audio)
local ClientState = require(script.Parent.Parent.State)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Kelola = {}

export type Ctx = {
	t: (string, ...any) -> string,
	rp: (number) -> string,
	compact: boolean,
	refresh: () -> (),
	upgrades: () -> (), -- turn to the upgrades page
}
type Bed = { slots: number, empty: number, ready: number, grown: number, crop: string?, price: number? }

local player = Players.LocalPlayer
local SOIL = Theme.bambu
local TOOL_ICONS = { cangkul = "tools", gembor = "garden", karung = "sack" }

local picked = 1

local function num(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function hasRank(rank: string): boolean
	return (Game.rankIndex[player:GetAttribute("Rank") or "gurem"] or 1) >= (Game.rankIndex[rank] or 1)
end

local function plans(): { [string]: string }
	return (ClientState.get("kebun") or {}).rencana or {}
end

-- The beds as they stand in the world: the slots carry everything as attributes.
local function survey(): ({ [number]: Bed }, number)
	local beds: { [number]: Bed } = {}
	local counts: { [number]: { [string]: number } } = {}
	local plot, now, forSale = player:GetAttribute("PlotIndex"), os.time(), 0
	for _, tile in CollectionService:GetTagged("Tile") do
		if tile:GetAttribute("PlotIndex") ~= plot then
			continue
		end
		local index = tile:GetAttribute("BedIndex")
		local state = tile:GetAttribute("State")
		if type(index) ~= "number" or state == "noowner" then
			continue
		end
		local bed = beds[index]
		if not bed then
			bed = { slots = 0, empty = 0, ready = 0, grown = 0, crop = nil, price = nil }
			beds[index], counts[index] = bed, {}
		end
		if state == "buy" then
			bed.price = tile:GetAttribute("Price")
			forSale = bed.price or 0
			continue
		end
		bed.slots += 1
		local crop = tile:GetAttribute("Crop")
		if state == "empty" then
			bed.empty += 1
		elseif type(crop) == "string" then
			counts[index][crop] = (counts[index][crop] or 0) + 1
			local planted, takes = tile:GetAttribute("PlantedAt"), tile:GetAttribute("GrowSeconds")
			if state == "ready" then
				bed.ready += 1
				bed.grown += 1
			elseif type(planted) == "number" and type(takes) == "number" and takes > 0 then
				bed.grown += math.clamp((now - planted) / takes, 0, 1)
			end
		end
	end
	for index, bed in beds do
		local most = 0
		for crop, count in counts[index] do
			if count > most then
				bed.crop, most = crop, count
			end
		end
	end
	return beds, forSale
end

local function farmOf(beds: { [number]: Bed }): Kebun.Farm
	local farm = {
		owned = 0,
		empty = 0,
		ready = 0,
		seeds = 0,
		sack = num("HarvestCount"),
		sackMax = math.max(1, num("SackCapacity")),
		store = num("GudangUsed"),
		storeMax = math.max(1, num("GudangCapacity")),
	}
	for _, bed in beds do
		farm.owned += bed.slots
		farm.empty += bed.empty
		farm.ready += bed.ready
	end
	for _, cropId in Crops.order do
		if hasRank(Crops.list[cropId].rank) then
			farm.seeds += num("Seed_" .. cropId)
		end
	end
	return farm
end

function Kelola.pick(bed: number)
	picked = math.clamp(bed, 1, #PetakLayout.beds)
end

function Kelola.signature(which: string): string
	local parts = { which, tostring(picked), tostring(player:GetAttribute("Rank")) }
	local beds, forSale = survey()
	table.insert(parts, tostring(forSale))
	if which == "lahan" then
		for index = 1, #PetakLayout.beds do
			local bed = beds[index]
			if bed then
				table.insert(
					parts,
					`{index}:{bed.slots}:{bed.empty}:{bed.ready}:{math.floor(bed.grown / math.max(1, bed.slots) * 10)}:{bed.crop}`
				)
			end
		end
		for key, cropId in plans() do
			table.insert(parts, key .. cropId)
		end
		table.insert(parts, tostring(num("Pendapatan")))
		for _, cropId in Crops.order do
			table.insert(parts, num("Seed_" .. cropId) .. "/" .. num("ShopStock_" .. cropId))
		end
	else
		table.insert(parts, tostring(num("Cash")))
		for _, lineId in Mesin.order do
			table.insert(
				parts,
				tostring(player:GetAttribute("Mesin_" .. lineId))
					.. tostring(player:GetAttribute("MesinOff_" .. lineId))
			)
		end
		for _, lineId in Tools.order do
			table.insert(parts, tostring(player:GetAttribute("Tool_" .. lineId)))
		end
		table.insert(parts, tostring(player:GetAttribute("Punya_pikap")))
	end
	table.insert(parts, Kebun.jam(farmOf(beds)))
	return table.concat(parts, "|")
end

-- The land from above -------------------------------------------------------------------------------------------------

local function stat(parent: Instance, order: number, icon: string, value: string, caption: string)
	local box = Theme.new("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(0.25, -8, 1, 0),
		BackgroundColor3 = Kit.boldColor("cream"),
		BorderSizePixel = 0,
		Parent = parent,
	}, { Theme.corner(nil, 12), Theme.new("UIStroke", { Color = Theme.ink, Thickness = 2 }) })
	Icons.make(icon, { Position = UDim2.new(0, 8, 0.5, -13), Size = UDim2.fromOffset(26, 26), Parent = box })
	Kit.text(
		"rowTitle",
		{ Position = UDim2.fromOffset(40, 5), Size = UDim2.new(1, -44, 0, 20), Text = value, Parent = box }
	)
	Kit.text("caption", {
		Position = UDim2.fromOffset(40, 25),
		Size = UDim2.new(1, -44, 0, 16),
		Text = caption,
		TextColor3 = Theme.inkSoft,
		Parent = box,
	})
end

-- One big numbered tile per bed: what grows there, how many slots are planted, how far it is.
local function drawTile(ctx: Ctx, grid: Instance, index: number, bed: Bed, order: number, size: number)
	local plan = plans()[Kebun.bedKey(index)]
	local crop = bed.crop or plan
	local ready = bed.ready > 0
	local button = Instance.new("TextButton")
	button.Name = "Bed_" .. index
	button.LayoutOrder = order
	button.AutoButtonColor = true
	button.Text = ""
	button.BorderSizePixel = 0
	button.BackgroundColor3 = if ready then Kit.color("buy") elseif crop then SOIL else SOIL:Lerp(Theme.paper, 0.45)
	button.Parent = grid
	Kit.plainSelection(button)
	Theme.corner(button, 12)
	Theme.new("UIStroke", {
		Color = if index == picked then Kit.boldColor("take") else Theme.ink,
		Thickness = if index == picked then 6 else 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = button,
	})
	Kit.outlined({
		Position = UDim2.fromOffset(8, 3),
		Size = UDim2.fromOffset(40, 24),
		Text = tostring(index),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
		Parent = button,
	})
	if crop then
		Icons.make("crop_" .. crop, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 6, 0, 8),
			Size = UDim2.fromOffset(size - 50, size - 50),
			Parent = button,
		})
	end
	local words = if ready
		then ctx.t("kelola_tile_ready", bed.ready)
		elseif bed.empty == bed.slots then ctx.t(if plan then "kelola_tile_plan" else "kelola_tile_empty")
		else ctx.t("kelola_tile_planted", bed.slots - bed.empty, bed.slots)
	local line = Kit.text("caption", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 4, 1, -12),
		Size = UDim2.new(1, -8, 0, 18),
		Text = words,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
		Parent = button,
	})
	line.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
	local track = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -5),
		Size = UDim2.new(1, -14, 0, 6),
		BackgroundColor3 = Theme.ink,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = button,
	}, { Theme.corner(nil, 3) })
	Theme.new("Frame", {
		Size = UDim2.fromScale(math.clamp(bed.grown / bed.slots, 0, 1), 1),
		BackgroundColor3 = Kit.boldColor("take"),
		BorderSizePixel = 0,
		Parent = track,
	})
	button.Activated:Connect(function()
		Audio.play("ui_click")
		picked = index
		ctx.refresh()
	end)
end

-- What the empty slots still lack and the shop has: how many seeds, and what they cost.
local function missingSeeds(beds: { [number]: Bed }): (number, number)
	local wanted: { [string]: number } = {}
	for index, bed in beds do
		if bed.empty > 0 then
			local cropId = plans()[Kebun.bedKey(index)] or player:GetAttribute("SelectedSeed") or "padi"
			wanted[cropId] = (wanted[cropId] or 0) + bed.empty
		end
	end
	local count, cost = 0, 0
	for cropId, slots in wanted do
		local lack =
			math.clamp(slots - num("Seed_" .. cropId), 0, math.min(num("ShopStock_" .. cropId), Game.maxSeedBuy))
		count += lack
		cost += lack * Crops.list[cropId].seedCost
	end
	return count, cost
end

-- The foreman names the jam and, where one press helps, has the button for it.
local function foreman(ctx: Ctx, page: Instance, order: number, jam: Kebun.Jam, beds: { [number]: Bed })
	local text, act = nil, nil
	if jam == "bibit" then
		local count, cost = missingSeeds(beds)
		if count > 0 then
			text = ctx.t("kelola_do_bibit", count, ctx.rp(cost))
			act = function()
				Remotes.Kebun_Buy:FireServer("bibit")
			end
		end
	elseif jam == "karung" then
		text = ctx.t("tas_store_all")
		act = function()
			Remotes.Storage_Deposit:FireServer()
		end
	elseif jam == "lahan" or jam == "panen" then
		text = ctx.t("kelola_do_upgrade")
		act = ctx.upgrades
	end
	local row = Kit.speech(page, order, ctx.t("kelola_speaker"), ctx.t("kelola_jam_" .. jam), "mandor")
	local bubble = row:FindFirstChild("Bubble", true)
	local line = bubble and bubble:FindFirstChild("Line")
	if not text or not act or not bubble or not line or not line:IsA("TextLabel") then
		return
	end
	local width = if ctx.compact then 150 else 190
	line.Size = UDim2.new(1, -(width + 32), 1, -10)
	local _, button = Kit.button("primary", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(width, 48),
		Text = text,
		Parent = bubble,
	})
	for _, part in { button.Parent, button } do
		(part :: GuiObject).ZIndex = 5
	end
	button.Activated:Connect(function()
		Audio.play("ui_click")
		act()
	end)
end

local function drawChoice(ctx: Ctx, page: Instance, order: number, bed: Bed?)
	local mine = bed ~= nil and bed.slots > 0
	local card = Theme.new("Frame", {
		Name = "Bed",
		LayoutOrder = order,
		Size = UDim2.new(1, -6, 0, if mine then 132 else 62),
		BackgroundColor3 = Kit.boldColor("cream"),
		BorderSizePixel = 0,
		Parent = page,
	}, { Theme.corner(nil, 16), Theme.new("UIStroke", { Color = Theme.ink, Thickness = 3 }) })
	local words
	if bed and mine then
		words = ctx.t("kelola_bed_state", bed.slots - bed.empty, bed.slots, bed.ready)
	elseif picked > 16 then
		words = ctx.t("kelola_bed_land")
	else
		words = ctx.t("kelola_bed_locked")
	end
	Kit.text("rowTitle", {
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.new(0.5, 0, 0, 22),
		Text = ctx.t("kelola_bed", picked),
		Parent = card,
	})
	Kit.text("body", {
		Position = UDim2.fromOffset(14, 28),
		Size = UDim2.new(1, -28, 0, 22),
		Text = words,
		TextColor3 = Theme.inkSoft,
		Parent = card,
	})
	if not mine then
		return
	end
	local row = Theme.new("ScrollingFrame", {
		Name = "Crops",
		Position = UDim2.fromOffset(10, 52),
		Size = UDim2.new(1, -20, 0, 76),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		Parent = card,
	}, {
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
		Theme.new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }),
	})
	local plan = plans()[Kebun.bedKey(picked)]
	local function choice(index: number, cropId: string)
		local on = (plan or "") == cropId
		local button = Instance.new("TextButton")
		button.LayoutOrder = index
		button.Size = UDim2.fromOffset(78, 66)
		button.BackgroundColor3 = if on then Kit.boldColor("take") else Kit.boldColor("paper")
		button.Text = if cropId == "" then ctx.t("kelola_any") else ""
		button.TextSize = 16
		button.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
		button.TextColor3 = Theme.ink
		button.Parent = row
		Kit.plainSelection(button)
		Theme.corner(button, 10)
		Theme.new("UIStroke", {
			Color = Theme.ink,
			Thickness = if on then 3 else 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = button,
		})
		if cropId ~= "" then
			Icons.make("crop_" .. cropId, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.35),
				Size = UDim2.fromOffset(38, 38),
				Parent = button,
			})
			Kit.text("caption", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 2, 1, -3),
				Size = UDim2.new(1, -4, 0, 16),
				Text = ctx.t("kelola_seed", "@crop_" .. cropId, num("Seed_" .. cropId)),
				TextXAlignment = Enum.TextXAlignment.Center,
				Parent = button,
			})
		end
		button.Activated:Connect(function()
			Audio.play("ui_click")
			Remotes.Kebun_Plan:FireServer(picked, cropId)
		end)
	end
	choice(0, "")
	for index, cropId in Crops.order do
		if hasRank(Crops.list[cropId].rank) then
			choice(index, cropId)
		end
	end
end

function Kelola.renderLahan(page: Instance, ctx: Ctx, order: number)
	local beds = survey()
	local farm = farmOf(beds)
	local stats = Theme.new("Frame", {
		Name = "Stats",
		LayoutOrder = order,
		Size = UDim2.new(1, -6, 0, 46),
		BackgroundTransparency = 1,
		Parent = page,
	}, {
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	stat(stats, 1, "price", ctx.rp(num("Pendapatan")), ctx.t("kelola_rate"))
	stat(stats, 2, "slot", (farm.owned - farm.empty) .. "/" .. farm.owned, ctx.t("kelola_planted"))
	stat(stats, 3, "sabit", tostring(farm.ready), ctx.t("kelola_ready"))
	stat(stats, 4, "lumbung", farm.store .. "/" .. farm.storeMax, ctx.t("tas_gudang"))
	foreman(ctx, page, order + 1, Kebun.jam(farm), beds)

	local owned = {}
	for index = 1, #PetakLayout.beds do
		if beds[index] and beds[index].slots > 0 then
			table.insert(owned, index)
		end
	end
	if not table.find(owned, picked) then
		picked = owned[1] or 1
	end
	drawChoice(ctx, page, order + 2, beds[picked])
	local size = if ctx.compact then 88 else 104
	local grid = Theme.new("Frame", {
		Name = "Beds",
		LayoutOrder = order + 3,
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
			{ PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 5), PaddingBottom = UDim.new(0, 6) }
		),
	})
	for place, index in owned do
		drawTile(ctx, grid, index, beds[index], place, size)
	end
	if #owned < #PetakLayout.beds then -- the way to the next one, not a field of locks
		local more = Instance.new("TextButton")
		more.Name = "More"
		more.LayoutOrder = 99
		more.BackgroundColor3 = Kit.boldColor("cream")
		more.AutoButtonColor = true
		more.Text = ctx.t("kelola_tile_more")
		more.TextWrapped = true
		more.TextSize = 16
		more.TextColor3 = Theme.ink
		more.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
		more.Parent = grid
		Kit.plainSelection(more)
		Theme.corner(more, 12)
		Theme.new("UIStroke", {
			Color = Theme.inkSoft,
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = more,
		})
		more.Activated:Connect(function()
			Audio.play("ui_click")
			ctx.upgrades()
		end)
	end
	Kit.hint(page, order + 4, ctx.t("kelola_hint"))
end

-- Upgrades --------------------------------------------------------------------------------------------------------------

local function toolInfo(ctx: Ctx, tier: any): string
	if tier.plantBonus then
		return ctx.t("kit_tool_plant", ctx.t("tool_tier_" .. tier.id), math.floor(tier.plantBonus * 100 + 0.5))
	elseif tier.grow then
		return ctx.t("kit_tool_grow", ctx.t("tool_tier_" .. tier.id), math.floor((tier.grow - 1) * 100 + 0.5))
	end
	return ctx.t("kit_tool_sack", ctx.t("tool_tier_" .. tier.id), tier.sack or 0)
end

function Kelola.renderUpgrade(page: Instance, ctx: Ctx, start: number)
	local order = start
	local function nextOrder(): number
		order += 1
		return order
	end
	local beds, slotPrice = survey()
	local jam = Kebun.jam(farmOf(beds))
	local cash = num("Cash")
	local marked = false
	-- whoever pays for seed supply already is not told to buy it
	local supplied = jam == "bibit" and player:GetAttribute("Mesin_bibit") ~= nil
	local words = if supplied then "kelola_cure_bibit_lagi" else "kelola_cure_" .. jam
	Kit.speech(page, nextOrder(), ctx.t("kelola_speaker"), ctx.t(words), "mandor")
	local top = nextOrder() -- the marked upgrade stands right under the foreman, not somewhere down its group

	-- is this the plainest upgrade that opens today's jam and can still be bought?
	local cure: { string }? = nil
	for _, entry in Kebun.cures[jam] do
		local kind, line = entry[1], entry[2]
		local nextTier: any = nil
		if kind == "mesin" then
			local tier = Mesin.next(line, player:GetAttribute("Mesin_" .. line))
			nextTier = tier and hasRank(tier.rank) and tier
		elseif kind == "alat" then
			nextTier = hasRank(Tools.list[line].rank) and Tools.next(line, player:GetAttribute("Tool_" .. line))
		elseif line == "slot" then
			nextTier = slotPrice > 0
		else
			nextTier = Lahan.enabled and hasRank(Lahan.rank) and Lahan.nextParcel(num("LandOwned"))
		end
		if nextTier and not cure then
			cure = entry
		end
	end

	local function row(props: {
		kind: string,
		line: string,
		icon: string,
		title: string,
		info: string,
		level: number,
		top: number,
		cost: number?,
		locked: string?,
		buy: (() -> ())?,
		switch: { off: boolean, act: () -> () }?,
	})
		local short = if props.cost then props.cost - cash else 0
		local best = cure ~= nil and cure[1] == props.kind and cure[2] == props.line and not marked
		marked = marked or best
		Kit.row({
			parent = page,
			order = if best then top else nextOrder(),
			icon = props.icon,
			title = props.title,
			subtitle = if props.cost
					and not props.locked
					and short > 0
				then props.info .. ". " .. ctx.t("kit_need_cash", string.gsub(ctx.rp(short), "^Rp ", ""))
				else props.info,
			value = if props.cost then ctx.rp(props.cost) else nil,
			chip = if best then { text = ctx.t("kelola_best"), fill = Kit.boldColor("take") } else nil,
			progress = if props.top > 0 then { value = props.level, max = props.top } else nil,
			action = if props.locked
				then { kind = "locked", text = props.locked }
				elseif props.cost and props.buy then {
					kind = if short > 0 then "disabled" else "primary",
					text = ctx.t("kit_buy"),
					onClick = props.buy,
				}
				else nil,
			action2 = if props.switch
				then {
					kind = "secondary",
					text = ctx.t(if props.switch.off then "kit_mesin_start" else "kit_mesin_stop"),
					onClick = props.switch.act,
				}
				else nil,
			stripe = if best then "claimable" elseif not props.cost and not props.locked then "owned" else nil,
		})
	end

	Kit.section(page, ctx.t("kelola_group_land"), nextOrder(), "garden")
	row({
		kind = "lahan",
		line = "slot",
		icon = "slot",
		title = ctx.t("kelola_slot"),
		info = ctx.t("kelola_slot_info", num("TilesOwned"), Game.maxTiles),
		level = num("TilesOwned"),
		top = Game.maxTiles,
		cost = if slotPrice > 0 then slotPrice else nil,
		buy = function()
			Remotes.Kebun_Buy:FireServer("slot")
		end,
	})
	if Lahan.enabled then
		local land = Lahan.count(num("LandOwned"))
		local parcel = Lahan.nextParcel(land)
		row({
			kind = "lahan",
			line = "tanah",
			icon = "tanah",
			title = ctx.t("kelola_land"),
			info = ctx.t("kelola_land_info"),
			level = land,
			top = #Lahan.parcels,
			cost = parcel and parcel.price,
			locked = if parcel and not hasRank(Lahan.rank) then ctx.t("rank_" .. Lahan.rank) else nil,
			buy = function()
				Remotes.Kebun_Buy:FireServer("tanah")
			end,
		})
	end

	Kit.section(page, ctx.t("phone_alat"), nextOrder(), "tools")
	for _, lineId in Tools.order do
		local line = Tools.list[lineId]
		local owned = player:GetAttribute("Tool_" .. lineId)
		local tier = Tools.next(lineId, owned)
		local level = 0
		for index, each in line.tiers do
			if each.id == owned then
				level = index
			end
		end
		row({
			kind = "alat",
			line = lineId,
			icon = TOOL_ICONS[lineId] or "tools",
			title = ctx.t(line.label),
			info = if tier then toolInfo(ctx, tier) else ctx.t("phone_tool_max"),
			level = level,
			top = #line.tiers,
			cost = tier and tier.cost,
			locked = if tier and not hasRank(line.rank) then ctx.t("rank_" .. line.rank) else nil,
			buy = function()
				Remotes.Tool_Buy:FireServer(lineId)
			end,
		})
	end

	if Mesin.enabled and hasRank("petani") then
		Kit.section(page, ctx.t("kit_sub_mesin"), nextOrder(), "traktor")
		for _, lineId in Mesin.order do
			local line = Mesin.list[lineId]
			local ownedId = player:GetAttribute("Mesin_" .. lineId)
			local level = Mesin.level(lineId, ownedId)
			local owned, tier = line.tiers[level], Mesin.next(lineId, ownedId)
			local shown = tier or owned
			local needs = tier and tier.vehicle and not player:GetAttribute("Punya_" .. tier.vehicle)
			row({
				kind = "mesin",
				line = lineId,
				icon = line.icon,
				title = ctx.t(line.label) .. ": " .. ctx.t("mesin_tier_" .. shown.id),
				info = if needs and tier
					then ctx.t("kit_mesin_vehicle", "@garasi_" .. tostring(tier.vehicle))
					else ctx.t("mesin_info_" .. shown.id),
				level = level,
				top = #line.tiers,
				cost = tier and tier.cost,
				locked = if tier and not hasRank(tier.rank)
					then ctx.t("rank_" .. tier.rank)
					elseif needs then "UBENGKEL"
					else nil,
				buy = function()
					Remotes.Mesin_Buy:FireServer(lineId)
				end,
				switch = if Mesin.isAutomatic(owned)
					then {
						off = player:GetAttribute("MesinOff_" .. lineId) == true,
						act = function()
							Remotes.Mesin_Toggle:FireServer(lineId)
						end,
					}
					else nil,
			})
		end
	end

	if Garasi.enabled then
		Kit.section(page, ctx.t("kelola_group_garage"), nextOrder(), "pikap")
		for _, id in Garasi.order do
			local own = player:GetAttribute("Punya_" .. id) == true
			row({
				kind = "garasi",
				line = id,
				icon = id,
				title = ctx.t("garasi_" .. id),
				info = if own then ctx.t("kelola_garage_own") else ctx.t("garasi_buy_sub", Garasi.list[id].load),
				level = if own then 1 else 0,
				top = 1,
				cost = nil,
				locked = if own then nil else "UBENGKEL",
			})
		end
	end
end

return Kelola
