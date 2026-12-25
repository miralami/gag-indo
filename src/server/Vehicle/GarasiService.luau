--!strict
-- GarasiService: a player's own motorbike and pickup (Config/Garasi). Bought and tuned at UBENGKEL, loaded at the farm, driven to
-- the dock behind the Pasar and sold there by the load. The panels are LapakService's; MotorService seats the driver.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bengkel = require(Shared.Bengkel)
local Garasi = require(Shared.Config.Garasi)
local Kebun = require(Shared.Config.Kebun)
local Motor = require(Shared.Config.Motor)
local Produce = require(Shared.Produce)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local Notify = require(script.Parent.Parent.Net.Notify)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local State = require(script.Parent.Parent.Net.State)
local LapakService = require(script.Parent.Parent.Economy.LapakService)
local PlotService = require(script.Parent.Parent.Farm.PlotService)
local StorageService = require(script.Parent.Parent.Farm.StorageService)
local SusService = require(script.Parent.Parent.Law.SusService)
local BengkelService = require(script.Parent.Parent.World.BengkelService)
local Props = require(script.Parent.Parent.World.Props)
local GarasiVisual = require(script.Parent.GarasiVisual)
local MotorService = require(script.Parent.MotorService)

local GarasiService = {}

type Text = LapakService.Text
type Row = LapakService.Row
type Out = { id: string, bike: MotorService.Bike, loud: number }

local SCALE = { motor = 1.1, pikap = 1 } :: { [string]: number } -- the motorbike's size in the village
local PAINT_ROWS = "cat_"

local out: { [Player]: Out } = {}
local fitting: { [Player]: boolean } = {} -- the mechanic is busy with this player's vehicle
local painting: { [Player]: boolean } = {} -- the counter shows the colours
local lastCall: { [Player]: number } = {}
local inBay: Player? = nil -- whose vehicle stands in the workshop

local function book(data: any): any
	local garasi = data.garasi
	if type(garasi) ~= "table" then
		garasi = {}
		data.garasi = garasi
	end
	for _, name in { "punya", "muatan" } do
		if type(garasi[name]) ~= "table" then
			garasi[name] = {}
		end
	end
	return garasi
end

local function loaded(data: any): number
	return Produce.count(book(data).muatan)
end

local function room(data: any): number
	local id = Garasi.current(data)
	local own = id and Garasi.own(data, id)
	return if id and own then math.max(0, Garasi.capacity(id, own) - loaded(data)) else 0
end

-- The vehicle in the world -------------------------------------------------------------------------------------------

local function baseOf(bike: MotorService.Bike): CFrame
	return bike.root.CFrame * CFrame.new(0, -bike.kind.body.centreHeight * bike.scale, 0)
end

local function showLoad(player: Player, data: any)
	State.touch(player, "muatan")
	local mine = out[player]
	local own = mine and Garasi.own(data, mine.id)
	if mine and own then
		local bike = mine.bike
		local sacks = Garasi.sacks(mine.id, loaded(data), Garasi.capacity(mine.id, own))
		GarasiVisual.load(bike.model, bike.root, baseOf(bike), bike.scale, mine.id, sacks)
	end
end

-- Parts, paint and load as the save has them.
local function dress(player: Player, data: any)
	local mine = out[player]
	local own = mine and Garasi.own(data, mine.id)
	if not mine or not own then
		return
	end
	local bike = mine.bike
	GarasiVisual.paint(bike.model, mine.id, own.cat)
	GarasiVisual.fit(bike.model, bike.root, baseOf(bike), bike.scale, mine.id, own)
	bike.model:SetAttribute("Laju", Garasi.speed(mine.id, own))
	bike.model:SetAttribute("Cengkeram", Garasi.value(mine.id, "ban", own.ban))
	bike.model:SetAttribute("Brong", own.knalpot or nil)
	showLoad(player, data)
end

-- The ground under a point, whatever stands on it: vehicles and people do not count.
local function onGround(base: CFrame): CFrame
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	params.IgnoreWater = true
	local from = base.Position + Vector3.new(0, 12, 0)
	local hit = Workspace:Raycast(from, Vector3.new(0, -40, 0), params)
	local height = if hit then hit.Position.Y else base.Position.Y
	return CFrame.new(base.Position.X, height, base.Position.Z) * base.Rotation
end

-- The first free place in a row that starts at `base`: the vehicle's own length further on each time.
local function free(base: CFrame, id: string, but: MotorService.Bike?): CFrame
	local step = if id == "pikap" then 20 else 9
	for index = 0, 4 do
		local place = onGround(base * CFrame.new(0, 0, -index * step))
		if not MotorService.taken(place.Position + Vector3.new(0, 3, 0), if id == "pikap" then 13 else 6, but) then
			return place
		end
	end
	return onGround(base)
end

local function putAway(player: Player)
	local mine = out[player]
	out[player] = nil
	if mine then
		MotorService.remove(mine.bike)
	end
	if inBay == player then
		inBay = nil
		BengkelService.work(nil)
	end
end

-- Brings the vehicle in use to a place; builds it when it is not out yet.
local function bring(player: Player, data: any, base: CFrame): boolean
	local id = Garasi.current(data)
	if not id then
		return false
	end
	local mine = out[player]
	if mine and mine.id == id then
		MotorService.eject(mine.bike)
		MotorService.place(mine.bike, free(base, id, mine.bike))
		return true
	end
	putAway(player)
	local model = GarasiVisual.build(id, SCALE[id], free(base, id))
	if not model then
		return false
	end
	model.Parent = Workspace
	local bike = MotorService.add(model, Garasi.list[id].kind, player)
	-- the load, at the back: another key than getting on
	local tail = Instance.new("Attachment")
	tail.Name = "Bak"
	local at = Garasi.list[id].tail
	tail.Position = Vector3.new(at[1], at[2] - bike.kind.body.centreHeight, at[3]) * bike.scale
	tail.Parent = bike.root
	local prompt = LapakService.prompt(tail, "muatan", "garasi_muatan", "prompt_muatan")
	prompt.KeyboardKeyCode, prompt.GamepadKeyCode = Enum.KeyCode.F, Enum.KeyCode.ButtonY
	prompt:SetAttribute("Pemilik", player.UserId)
	out[player] = { id = id, bike = bike, loud = 0 }
	dress(player, data)
	return true
end

local function farmBase(player: Player): CFrame?
	local plot = PlotService.getPlotOf(player)
	local spot = Garasi.farmSpot
	return if plot then plot.frame * CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, math.rad(spot.yaw), 0) else nil
end

local function atFarm(player: Player): boolean
	local plot, mine = PlotService.getPlotOf(player), out[player]
	if not plot or not mine then
		return false
	end
	local gap = mine.bike.root.Position - plot.frame.Position
	return Vector3.new(gap.X, 0, gap.Z).Magnitude < Garasi.farmReach
end

local function publish(player: Player, data: any)
	State.touch(player, "muatan")
	for _, id in Garasi.order do
		player:SetAttribute("Punya_" .. id, Garasi.own(data, id) ~= nil or nil)
	end
end

-- UBENGKEL -------------------------------------------------------------------------------------------------------------

local function engineRoars(bike: MotorService.Bike)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. bike.kind.sound.id
	sound.Volume = bike.kind.sound.volume
	sound.PlaybackSpeed = if bike.model:GetAttribute("Brong") then 0.9 else 1.3
	sound.RollOffMaxDistance = 90
	sound.Parent = bike.root
	sound:Play()
	task.delay(1.3, function()
		sound:Destroy()
	end)
end

-- "Sebentar lagi, Bos": the vehicle goes on the lift (or in front, when it is a pickup), sparks fly, then it waits outside.
-- What was bought is in the save already, so leaving early loses nothing.
local function fit(player: Player, data: any)
	fitting[player] = true
	local place: number? = nil
	if out[player] or Garasi.current(data) then
		local waiting = BengkelService.at(Bengkel.OUT)
		local id = Garasi.current(data)
		if
			waiting
			and id
			and inBay == nil
			and (out[player] and out[player].id == id or bring(player, data, waiting))
		then
			local bike = out[player].bike
			MotorService.eject(bike)
			inBay, place = player, if id == "motor" then 1 else 2
			BengkelService.work(place)
			local spot = BengkelService.at(if id == "motor" then Bengkel.LIFT else Bengkel.BAY) :: CFrame
			MotorService.place(bike, if id == "motor" then spot else onGround(spot))
			bike.locked = true
			bike.prompt.Enabled = false
		end
	end
	task.delay(Garasi.installSeconds, function()
		fitting[player] = nil
		if place and inBay == player then
			inBay = nil
			BengkelService.work(nil)
		end
		local mine, now = out[player], PlayerData.get(player)
		local waiting = BengkelService.at(Bengkel.OUT)
		if not mine or not now or not player.Parent then
			return
		end
		mine.bike.locked = false
		if place and waiting then
			MotorService.place(mine.bike, free(waiting, mine.id, mine.bike))
		end
		dress(player, now)
		engineRoars(mine.bike)
		Notify.send(player, "n_garasi_fitted")
		LapakService.refresh(player, "ubengkel")
	end)
end

local function percent(value: number): number
	return math.floor((value - 1) * 100 + 0.5)
end

local function price(cost: number): Text
	return { key = "lapak_price", args = { cost } }
end

local function counterRows(player: Player, data: any): (Text, { Row })
	local rows: { Row } = {}
	local garasi, current = book(data), Garasi.current(data)
	if fitting[player] then
		return { key = "garasi_talk_wait" }, rows
	end
	local own = current and Garasi.own(data, current)
	if painting[player] and current and own then
		for _, paint in Garasi.paints do
			table.insert(rows, {
				id = PAINT_ROWS .. paint,
				title = { key = "cat_" .. paint },
				button = if own.cat == paint then { key = "garasi_using" } else price(Garasi.list[current].paint),
				enabled = own.cat ~= paint and data.cash >= Garasi.list[current].paint,
			})
		end
		table.insert(
			rows,
			{ id = "kembali", title = { key = "garasi_back" }, button = { key = "garasi_back_do" }, enabled = true }
		)
		return { key = "garasi_talk_paint" }, rows
	end
	if current and own then
		local vehicle = Garasi.list[current]
		table.insert(rows, {
			id = "panggil",
			title = { key = "garasi_call", args = { "@garasi_" .. current } },
			sub = { key = "garasi_call_sub" },
			button = { key = "garasi_call_do" },
			enabled = true,
		})
		for _, part in Garasi.parts do
			local tier = Garasi.next(current, part, own[part])
			local now, new = Garasi.value(current, part, own[part]), tier and tier.value
			local what = "garasi_part_" .. part .. (if part == "bak" then "_" .. current else "")
			table.insert(rows, {
				id = part,
				title = { key = what, args = { own[part] + (if tier then 1 else 0) } },
				sub = if not new
					then { key = "garasi_max" }
					elseif part == "bak" then { key = "garasi_sub_bak", args = { now, new } }
					else { key = "garasi_sub_" .. part, args = { percent(new) } },
				button = if tier then price(tier.cost) else nil,
				enabled = tier ~= nil and data.cash >= tier.cost,
			})
		end
		table.insert(rows, {
			id = "knalpot",
			title = { key = "garasi_part_knalpot" },
			sub = { key = "garasi_sub_knalpot", args = { percent(Garasi.brong.speed) } },
			button = if own.knalpot then { key = "garasi_take_off" } else price(vehicle.knalpot),
			enabled = own.knalpot or data.cash >= vehicle.knalpot,
		})
		table.insert(rows, {
			id = "cat",
			title = { key = "garasi_part_cat" },
			sub = { key = "garasi_sub_cat", args = { "@cat_" .. own.cat } },
			button = { key = "garasi_choose" },
			enabled = true,
		})
	end
	for _, id in Garasi.order do
		local vehicle = Garasi.list[id]
		if not Garasi.own(data, id) then
			local ranked = EconomyService.hasRank(data, vehicle.rank)
			table.insert(rows, {
				id = "beli_" .. id,
				title = { key = "garasi_buy", args = { "@garasi_" .. id } },
				sub = if ranked
					then { key = "garasi_buy_sub", args = { vehicle.load } }
					else { key = "garasi_rank", args = { "@rank_" .. vehicle.rank } },
				button = price(vehicle.cost),
				enabled = ranked and data.cash >= vehicle.cost,
			})
		elseif id ~= current then
			local other = Garasi.own(data, id) :: Garasi.Own
			local fits = Produce.count(garasi.muatan) <= Garasi.capacity(id, other)
			table.insert(rows, {
				id = "pakai_" .. id,
				title = { key = "garasi_use", args = { "@garasi_" .. id } },
				sub = if fits
					then { key = "garasi_buy_sub", args = { Garasi.capacity(id, other) } }
					else { key = "garasi_too_much" },
				button = { key = "garasi_use_do" },
				enabled = fits,
			})
		end
	end
	return { key = if current then "garasi_talk" else "garasi_talk_none" }, rows
end

local function counter(player: Player, data: any, rowId: string)
	if fitting[player] then
		return
	end
	local garasi, current = book(data), Garasi.current(data)
	local own = current and Garasi.own(data, current)
	local waiting = BengkelService.at(Bengkel.OUT)
	local bought, using = string.match(rowId, "^beli_(%a+)$"), string.match(rowId, "^pakai_(%a+)$")
	if bought and Garasi.exists(bought) then
		local vehicle = Garasi.list[bought]
		if Garasi.own(data, bought) or not EconomyService.hasRank(data, vehicle.rank) then
			return
		end
		if not EconomyService.trySpend(player, vehicle.cost, { sku = "garasi_" .. bought }) then
			return
		end
		garasi.punya[bought] = { mesin = 0, ban = 0, bak = 0, knalpot = false, cat = Garasi.paint }
		if loaded(data) <= vehicle.load then
			garasi.pakai = bought
		end
		publish(player, data)
		Notify.send(player, "n_garasi_bought", "@garasi_" .. bought)
		if waiting then
			bring(player, data, waiting)
		end
	elseif using and Garasi.exists(using) then
		local other = Garasi.own(data, using)
		if other and loaded(data) <= Garasi.capacity(using, other) then
			garasi.pakai = using
			if waiting then
				bring(player, data, waiting)
			end
		end
	elseif not current or not own then
		return
	elseif rowId == "panggil" then
		if waiting then
			bring(player, data, waiting)
		end
	elseif rowId == "cat" or rowId == "kembali" then
		painting[player] = rowId == "cat" or nil
	elseif string.sub(rowId, 1, #PAINT_ROWS) == PAINT_ROWS then
		local paint = string.sub(rowId, #PAINT_ROWS + 1)
		local vehicle = Garasi.list[current]
		if
			vehicle.paints[paint]
			and own.cat ~= paint
			and EconomyService.trySpend(player, vehicle.paint, { sku = "garasi_cat" })
		then
			own.cat = paint
			garasi.punya[current] = own
			painting[player] = nil
			fit(player, data)
		end
	elseif rowId == "knalpot" then
		if own.knalpot or EconomyService.trySpend(player, Garasi.list[current].knalpot, { sku = "garasi_knalpot" }) then
			own.knalpot = not own.knalpot
			garasi.punya[current] = own
			fit(player, data)
		end
	elseif table.find(Garasi.parts, rowId) then
		local tier = Garasi.next(current, rowId, own[rowId])
		if tier and EconomyService.trySpend(player, tier.cost, { sku = `garasi_{current}_{rowId}` }) then
			own[rowId] += 1
			garasi.punya[current] = own
			fit(player, data)
		end
	end
end

-- The farm's own parking place: calls the vehicle, or changes to the other one ------------------------------------------------

local function parkingRows(data: any): (Text, { Row })
	local rows: { Row } = {}
	local current = Garasi.current(data)
	for _, id in Garasi.order do
		local own = Garasi.own(data, id)
		if own then
			local fits = loaded(data) <= Garasi.capacity(id, own)
			table.insert(rows, {
				id = id,
				title = { key = "garasi_" .. id },
				sub = if not fits
					then { key = "garasi_too_much" }
					elseif id == current then {
						key = "garasi_loaded",
						args = { loaded(data), Garasi.capacity(id, own) },
					}
					else { key = "garasi_buy_sub", args = { Garasi.capacity(id, own) } },
				button = { key = "garasi_call_do" },
				enabled = fits,
			})
		end
	end
	return { key = if #rows > 0 then "garasi_talk_parkir" else "garasi_talk_empty" }, rows
end

local function parking(player: Player, data: any, id: string)
	local own, base = Garasi.own(data, id), farmBase(player)
	if not own or not base or fitting[player] or loaded(data) > Garasi.capacity(id, own) then
		return
	end
	if os.clock() - (lastCall[player] or -math.huge) < Garasi.callSeconds then
		return
	end
	lastCall[player] = os.clock()
	book(data).pakai = id
	bring(player, data, base)
end

-- The load -------------------------------------------------------------------------------------------------------------

local function cleanCount(data: any, stacks: any): number
	local count = 0
	for key, stack in if type(stacks) == "table" then stacks else {} do
		if
			type(stack) == "table"
			and Produce.validCount(stack.count)
			and not Produce.isHot(stack)
			and not Kebun.locked(data, key)
		then
			count += stack.count
		end
	end
	return count
end

local function gudangOf(data: any): any
	return if type(data.gudang) == "table" then data.gudang.stacks else nil
end

local function loadRows(player: Player, data: any): (Text, { Row })
	local left, on = room(data), loaded(data)
	local near = atFarm(player)
	local shed, sack = cleanCount(data, gudangOf(data)), cleanCount(data, data.produce)
	return if on > 0
		then if Garasi.pay(on) > 1
			then { key = "muatan_talk", args = { on, on + left, percent(Garasi.pay(on)) } }
			else { key = "muatan_talk_small", args = { on, on + left, Garasi.bulk[1].count } }
		else { key = "muatan_talk_empty", args = { left } },
		{
			{
				id = "gudang",
				title = { key = "muatan_gudang", args = { shed } },
				sub = if near then nil else { key = "muatan_far" },
				button = { key = "muatan_load", args = { math.min(shed, left) } },
				enabled = near and shed > 0 and left > 0,
			},
			{
				id = "karung",
				title = { key = "muatan_karung", args = { sack } },
				button = { key = "muatan_load", args = { math.min(sack, left) } },
				enabled = sack > 0 and left > 0,
			},
			{
				id = "turun",
				title = { key = "muatan_turun" },
				button = { key = "muatan_unload" },
				enabled = on > 0,
			},
		}
end

local function load(player: Player, data: any, rowId: string)
	local muatan = book(data).muatan
	local moved = 0
	local function keep(key: string): boolean
		return Kebun.locked(data, key)
	end
	if rowId == "gudang" and atFarm(player) then
		moved = StorageService.move(gudangOf(data), muatan, room(data), keep)
	elseif rowId == "karung" then
		moved = StorageService.move(data.produce, muatan, room(data), keep)
	elseif rowId == "turun" then
		if type(data.produce) ~= "table" then
			data.produce = {}
		end
		moved = StorageService.move(muatan, data.produce, math.huge)
	end
	if moved > 0 then
		StorageService.moved(player, data)
		showLoad(player, data)
	end
end

local function atDock(player: Player): boolean
	local mine = out[player]
	return mine ~= nil and (mine.bike.root.Position - Garasi.dock.position).Magnitude < Garasi.dock.reach
end

local function dockRows(player: Player, data: any): (Text, { Row })
	local on = loaded(data)
	local pay = Garasi.pay(on)
	local count, value = EconomyService.loadValue(player, book(data).muatan, pay)
	local rows: { Row } = {
		{
			id = "jual",
			title = { key = "bongkar_sell", args = { count } },
			sub = { key = "bongkar_sub", args = { percent(pay) } },
			button = price(value),
			enabled = count > 0 and atDock(player),
		},
	}
	for _, step in Garasi.bulk do
		if on < step.count then
			table.insert(rows, {
				id = "info",
				title = { key = "bongkar_more", args = { step.count, percent(step.pay) } },
				enabled = false,
			})
			break
		end
	end
	local talk = if not Garasi.current(data)
		then "bongkar_talk_none"
		elseif on <= 0 then "bongkar_talk_empty"
		elseif not atDock(player) then "bongkar_talk_far"
		else "bongkar_talk"
	return { key = talk }, rows
end

local function sell(player: Player, data: any, rowId: string)
	if rowId ~= "jual" or not atDock(player) then
		return
	end
	local muatan = book(data).muatan
	local count, value = EconomyService.sellLoad(player, muatan, Garasi.pay(Produce.count(muatan)), Garasi.pressure)
	if count > 0 then
		showLoad(player, data)
		Notify.send(player, "n_bongkar", count, value)
	end
end

-- Start ----------------------------------------------------------------------------------------------------------------

local function stand(folder: Instance, id: string, position: Vector3, object: string, action: string): ProximityPrompt
	local part = Props.part({
		Name = id,
		Size = Vector3.one,
		CFrame = CFrame.new(position),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	part.Parent = folder
	return LapakService.prompt(part, id, object, action)
end

-- Riding with the loud pipe: everybody hears who it is.
local function gossip(player: Player, mine: Out, seconds: number)
	local bike = mine.bike
	local brong = Garasi.brong
	if bike.rider ~= player or not bike.model:GetAttribute("Brong") then
		return
	end
	if bike.root.AssemblyLinearVelocity.Magnitude < brong.pace then
		return
	end
	mine.loud += seconds
	if mine.loud >= brong.every then
		mine.loud = 0
		SusService.add(player, brong.sus, "knalpot")
		Notify.send(player, "n_knalpot")
	end
end

function GarasiService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has no workshop and no dock
	local frame = BengkelService.at(Bengkel.COUNTER)
	if not Garasi.enabled or not Motor.enabled or not map or not frame then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Garasi"
	folder.Parent = Workspace
	stand(folder, "ubengkel", frame.Position, "garasi_ubengkel", "prompt_ubengkel")
	LapakService.register("ubengkel", {
		position = function()
			return frame.Position
		end,
		view = function(player, data)
			local talk, rows = counterRows(player, data)
			return { key = "garasi_ubengkel" }, talk, rows
		end,
		act = counter,
	})

	local dock = Garasi.dock.stand + Vector3.new(0, 2.5, 0)
	stand(folder, "bongkar", dock, "garasi_bongkar", "prompt_bongkar")
	LapakService.register("bongkar", {
		position = function()
			return dock
		end,
		view = function(player, data)
			local talk, rows = dockRows(player, data)
			return { key = "garasi_bongkar" }, talk, rows
		end,
		act = sell,
	})

	LapakService.register("muatan", {
		position = function(player)
			local mine = out[player]
			return if mine and not mine.bike.locked
				then (mine.bike.root:FindFirstChild("Bak") :: Attachment).WorldPosition
				else nil
		end,
		view = function(player, data)
			local talk, rows = loadRows(player, data)
			return { key = "garasi_muatan" }, talk, rows
		end,
		act = load,
	})

	LapakService.register("parkir", {
		position = function(player)
			local base = farmBase(player)
			return if base then base.Position + Vector3.new(0, 2, 0) else nil
		end,
		view = function(_, data)
			local talk, rows = parkingRows(data)
			return { key = "garasi_parkir" }, talk, rows
		end,
		act = parking,
	})
	for index = 1, 40 do
		local plot = PlotService.getPlot(index)
		if plot then
			local spot = Garasi.farmSpot
			local at = plot.frame * CFrame.new(spot.x + 11, 3, spot.z - 5.5) -- by the fence, between the gate and the vehicle
			local prompt = stand(folder, "parkir", at.Position, "garasi_parkir", "prompt_parkir")
			prompt:SetAttribute("Pemilik", 0)
			local function follow()
				prompt:SetAttribute("Pemilik", plot.model:GetAttribute("OwnerUserId"))
			end
			plot.model:GetAttributeChangedSignal("OwnerUserId"):Connect(follow)
			follow()
		end
	end

	PlayerData.onLoaded(function(player, data)
		publish(player, data)
		if Garasi.current(data) then
			task.spawn(function() -- the farm is given out a moment after the save is there
				for _ = 1, 40 do
					local base = farmBase(player)
					if base or not player.Parent then
						if base and not out[player] then
							bring(player, data, base)
						end
						return
					end
					task.wait(0.5)
				end
			end)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		putAway(player)
		fitting[player], painting[player], lastCall[player] = nil, nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for player, mine in out do
				gossip(player, mine, 1)
			end
		end
	end)
	print("[Garasi] open")
end

-- For the specs.
GarasiService._counter = counter
GarasiService._load = load
GarasiService._parking = parking
GarasiService._book = book
GarasiService._counterRows = counterRows

return GarasiService
