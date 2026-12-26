--!strict
-- LapakService: what the stalls and shops do (Config/Lapak). It finds each one in the map, puts a prompt and a seller there,
-- and answers with a panel: a title, a line of talk and rows with a button. The client draws the panel and sends back which
-- row was pressed; every rule is checked here again.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local Lapak = require(Shared.Config.Lapak)
local Makanan = require(Shared.Config.Makanan)
local Mancing = require(Shared.Config.Mancing)
local Tenaga = require(Shared.Config.Tenaga)
local DayCycle = require(Shared.World.DayCycle)
local Inventory = require(Shared.Inventory)
local Nongkrong = require(Shared.Nongkrong)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local Notify = require(script.Parent.Parent.Net.Notify)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local State = require(script.Parent.Parent.Net.State)
local RaidService = require(script.Parent.Parent.Law.RaidService)
local SusService = require(script.Parent.Parent.Law.SusService)
local MakanService = require(script.Parent.Parent.World.MakanService)
local Props = require(script.Parent.Parent.World.Props)
local EconomyService = require(script.Parent.EconomyService)
local ShopService = require(script.Parent.ShopService)

local LapakService = {}

export type Text = { key: string, args: { any }? }
export type Row = { id: string, icon: string?, title: Text, sub: Text?, button: Text?, enabled: boolean }
export type View = { id: string, title: Text, talk: Text, rows: { Row }, page: string? }

local COUNTER = 0.7 -- a seller stands on something, or the goods hide them
local WHISPERS = { "bisik_1", "bisik_2", "bisik_3", "bisik_4" }

local positions: { [string]: Vector3 } = {}

-- Panels of other services that work the same way: a counter, a dock, a player's own vehicle (Vehicle/GarasiService).
export type Panel = {
	position: (Player) -> Vector3?, -- nil: not here for this player
	view: (Player, any) -> (Text, Text, { Row }), -- title, talk, rows
	act: (Player, any, string) -> (),
}
local panels: { [string]: Panel } = {}

function LapakService.register(id: string, panel: Panel)
	panels[id] = panel
end

function LapakService.place(id: string, position: Vector3)
	positions[id] = position
end

-- The village clock, 0 to 24.
function LapakService.clock(): number
	local start = ReplicatedStorage:GetAttribute(DayCycle.START_ATTRIBUTE)
	local elapsed = if DayCycle.ENABLED and type(start) == "number"
		then math.max(0, Workspace:GetServerTimeNow() - start)
		else 0
	return DayCycle.clockAt(elapsed)
end

-- What a player did at the stalls today; a new market day starts empty.
local function today(data: any, day: number): { [string]: number }
	local book = data.lapak
	if type(book) ~= "table" or type(book.sold) ~= "table" or book.day ~= day then
		book = { day = day, sold = {} }
		data.lapak = book
	end
	return book.sold
end

local function done(data: any, day: number, id: string): number
	local count = today(data, day)[id]
	return if type(count) == "number" and count == count and count > 0 then count else 0
end

local function note(data: any, day: number, id: string, count: number)
	today(data, day)[id] = done(data, day, id) + count
end

-- The crop a daily buyer wants from this player: the same all day, one the player's rank can grow. Nil: nothing for them.
function LapakService.wanted(data: any, id: string, day: number): string?
	local stall = Lapak.list[id]
	if not stall.hours and not Lapak.wanting(day)[id] then
		return nil
	end
	local choices = {}
	for _, cropId in stall.crops or Crops.order do
		if EconomyService.hasRank(data, Crops.list[cropId].rank) then
			table.insert(choices, cropId)
		end
	end
	if #choices == 0 then
		return nil
	end
	return choices[Lapak.seed(day, id) % #choices + 1]
end

-- How many of it today: about what half the farm grows in `workSeconds`.
function LapakService.amount(data: any, id: string, cropId: string): number
	local tiles = if type(data.tilesOwned) == "number" then data.tilesOwned else 0
	local rule = Lapak.daily
	local count = math.floor(tiles / 2 * rule.workSeconds / Crops.list[cropId].growSeconds + 0.5)
	local scale = (if Lapak.list[id].hours then Lapak.borong.scale else 1) * Lapak.byRank("jumlah", data.rank)
	return math.floor(math.clamp(count, rule.min, rule.max) * scale)
end

local function goodCount(data: any): number
	return Lapak.pilih.count * Lapak.byRank("pilih", data.rank)
end

local function good(stack: any): boolean
	return table.find(Lapak.pilih.tiers, stack.tier) ~= nil
end

-- Seeds for this player that the Toko does not have today; each stall has another one.
function LapakService.seed(player: Player, data: any, id: string, day: number): string?
	local shelf = ShopService.stock(player)
	local choices = {}
	for _, cropId in Crops.order do
		if EconomyService.hasRank(data, Crops.list[cropId].rank) and (shelf[cropId] or 0) <= 0 then
			table.insert(choices, cropId)
		end
	end
	local shift = if id == "bibit_2" then 1 else 0
	if #choices <= shift then
		return nil
	end
	return choices[(Lapak.seed(day, "bibit") + shift) % #choices + 1]
end

local function seedPrice(cropId: string): number
	return math.ceil(Crops.list[cropId].seedCost * Lapak.bibit.price)
end

function LapakService.guardFee(data: any): number
	local cash = if type(data.cash) == "number" then data.cash else 0
	return math.clamp(math.floor(cash * Lapak.aman.share), Lapak.aman.min, Lapak.aman.max)
end

local function fishPay(stall: any, data: any): number
	return (if stall.rare then Lapak.ikan.rarePay else Lapak.ikan.pay) * Lapak.byRank("ikan", data.rank)
end

-- Panels -------------------------------------------------------------------------------------------------------------

local function bonusText(foodId: string): Text
	local food = Makanan.list[foodId]
	local args: { any } = {}
	for _, kind in Makanan.kinds do
		if food.bonus[kind] then
			table.insert(args, "@bonus_" .. kind)
			table.insert(args, math.floor((food.bonus[kind] - 1) * 100 + 0.5))
		end
	end
	local key = if #args > 2 then "lapak_bonus_2" else "lapak_bonus"
	table.insert(args, math.floor(food.seconds / 60))
	if Tenaga.enabled then
		table.insert(args, 1, Tenaga.makanan[foodId] or 0)
		key = if key == "lapak_bonus_2" then "lapak_tenaga_2" else "lapak_tenaga"
	end
	return { key = key, args = args }
end

local function rowsOf(player: Player, data: any, id: string, day: number): ({ Row }, Text)
	local stall = Lapak.list[id]
	local rows: { Row } = {}
	local talk: Text = { key = "lapak_talk_" .. stall.kind }
	if stall.kind == "makan" then
		for _, foodId in stall.menu or {} do
			local food, price = Makanan.list[foodId], Makanan.price(foodId, data.rank)
			table.insert(rows, {
				id = foodId,
				title = { key = "food_" .. foodId },
				sub = if food.fish and not MakanService.fishFor(data)
					then { key = "lapak_need_fish" }
					else bonusText(foodId),
				button = { key = "lapak_price", args = { price } },
				enabled = data.cash >= price and (not food.fish or MakanService.fishFor(data) ~= nil),
			})
		end
	elseif stall.kind == "beli" then
		local cropId = LapakService.wanted(data, id, day)
		if not cropId then
			return rows, { key = "lapak_talk_none" }
		end
		local pay = Lapak.buyerPay(stall, data.rank)
		local limit = LapakService.amount(data, id, cropId)
		local left = math.max(0, limit - done(data, day, id))
		local have = EconomyService.countMatching(player, function(stack)
			return stack.crop == cropId
		end)
		talk = if left <= 0
			then { key = "lapak_talk_full" }
			else { key = "lapak_talk_beli", args = { "@crop_" .. cropId } }
		table.insert(rows, {
			id = "jual",
			icon = "crop_" .. cropId,
			title = { key = "lapak_want", args = { "@crop_" .. cropId, left } },
			sub = { key = "lapak_want_sub", args = { math.floor((pay - 1) * 100 + 0.5), have } },
			button = { key = "lapak_sell", args = { math.min(left, have) } },
			enabled = left > 0 and have > 0,
		})
	elseif stall.kind == "pilih" then
		local left = math.max(0, goodCount(data) - done(data, day, id))
		local have = EconomyService.countMatching(player, good)
		if left <= 0 then
			talk = { key = "lapak_talk_full" }
		end
		table.insert(rows, {
			id = "jual",
			title = { key = "lapak_good", args = { left } },
			sub = { key = "lapak_want_sub", args = { math.floor((Lapak.pilih.pay - 1) * 100 + 0.5), have } },
			button = { key = "lapak_sell", args = { math.min(left, have) } },
			enabled = left > 0 and have > 0,
		})
	elseif stall.kind == "ikan" then
		local total, kinds = 0, 0
		for _, fishId in Mancing.order do
			local fish = Mancing.list[fishId]
			local have = Inventory.get(data, Mancing.itemId(fishId))
			if not fish.junk and have > 0 and (fish.rare or not stall.rare) then
				local price = math.floor(fish.price * fishPay(stall, data))
				total += price * have
				kinds += 1
				table.insert(rows, {
					id = fishId,
					title = { key = "lapak_fish", args = { "@ikan_" .. fishId, have } },
					sub = { key = "lapak_fish_each", args = { price } },
					button = { key = "lapak_price", args = { price * have } },
					enabled = true,
				})
			end
		end
		if kinds > 1 then
			table.insert(rows, 1, {
				id = "semua",
				title = { key = "lapak_fish_all" },
				button = { key = "lapak_price", args = { total } },
				enabled = true,
			})
		elseif kinds == 0 then
			talk = { key = if stall.rare then "lapak_talk_no_rare" else "lapak_talk_no_fish" }
		end
	elseif stall.kind == "bibit" then
		local cropId = LapakService.seed(player, data, id, day)
		local left = Lapak.bibit.count - done(data, day, id)
		if not cropId then
			return rows, { key = "lapak_talk_no_seed" }
		elseif left <= 0 then
			return rows, { key = "lapak_talk_sold_out" }
		end
		for _, count in { 1, 5 } do
			if count <= left then
				local price = seedPrice(cropId) * count
				table.insert(rows, {
					id = tostring(count),
					icon = "crop_" .. cropId,
					title = { key = "lapak_seed", args = { "@crop_" .. cropId, count } },
					sub = { key = "lapak_seed_left", args = { left } },
					button = { key = "lapak_price", args = { price } },
					enabled = data.cash >= price,
				})
			end
		end
	elseif stall.kind == "aman" then
		if done(data, day, id) > 0 then
			return rows, { key = "lapak_talk_aman_done" }
		end
		local fee = LapakService.guardFee(data)
		table.insert(rows, {
			id = "bayar",
			title = { key = "lapak_aman" },
			sub = { key = "lapak_aman_sub" },
			button = { key = "lapak_price", args = { fee } },
			enabled = data.cash >= fee,
		})
	elseif stall.kind == "bisik" then
		talk = { key = WHISPERS[(math.floor(os.time() / 60) + player.UserId) % #WHISPERS + 1] }
	end
	return rows, talk
end

function LapakService.view(player: Player, id: string): View?
	local data = PlayerData.get(player)
	local stall = Lapak.list[id]
	if not Lapak.enabled or not data or not stall or stall.off then
		return nil
	end
	local rows, talk = rowsOf(player, data, id, Lapak.day(os.time()))
	return { id = id, title = { key = "lapak_" .. id }, talk = talk, rows = rows, page = stall.page }
end

-- Rules shared by looking and by pressing a row. Says why not.
local function allowed(player: Player, id: any): boolean
	local stall = if type(id) == "string" then Lapak.list[id] else nil
	local position = positions[id]
	if not Lapak.enabled or not stall or stall.off or not position or RaidService.isBusy(player) then
		return false
	end
	if not EconomyService.near(player, position, Lapak.reach) then
		Notify.send(player, "n_too_far")
		return false
	end
	if not Lapak.isOpen(stall, LapakService.clock()) then
		Notify.send(player, "n_lapak_closed")
		return false
	end
	return true
end

local function panelPosition(player: Player, id: string): Vector3?
	local position = panels[id].position(player)
	if not position or RaidService.isBusy(player) then
		return nil
	end
	if not EconomyService.near(player, position, Lapak.reach) then
		Notify.send(player, "n_too_far")
		return nil
	end
	return position
end

local function showPanel(player: Player, id: string): boolean
	local position, data = panelPosition(player, id), PlayerData.get(player)
	if not position or not data then
		return false
	end
	local title, talk, rows = panels[id].view(player, data)
	Remotes.Lapak_Show:FireClient(player, { id = id, title = title, talk = talk, rows = rows }, position)
	return true
end

-- Shows a panel again when something changed by itself, but only to a player who still stands there.
function LapakService.refresh(player: Player, id: string)
	local position = panels[id].position(player)
	if position and EconomyService.near(player, position, Lapak.reach) then
		showPanel(player, id)
	end
end

function LapakService.show(player: Player, id: string): boolean
	if panels[id] then
		return showPanel(player, id)
	end
	if not allowed(player, id) then
		return false
	end
	local view = LapakService.view(player, id)
	if view then
		Remotes.Lapak_Show:FireClient(player, view, positions[id])
	end
	return view ~= nil
end

-- One press of one row. True: something changed hands.
local function act(player: Player, data: any, id: string, rowId: string, day: number): boolean
	local stall = Lapak.list[id]
	if stall.kind == "makan" then
		return table.find(stall.menu or {}, rowId) ~= nil and MakanService.eat(player, rowId)
	elseif (stall.kind == "beli" or stall.kind == "pilih") and rowId == "jual" then
		local match, limit, pay
		if stall.kind == "beli" then
			local cropId = LapakService.wanted(data, id, day)
			if not cropId then
				return false
			end
			match = function(stack: any)
				return stack.crop == cropId
			end
			limit = LapakService.amount(data, id, cropId)
			pay = Lapak.buyerPay(stall, data.rank)
		else
			match, limit, pay = good, goodCount(data), Lapak.pilih.pay
		end
		local sold, value = EconomyService.sellMatching(player, match, limit - done(data, day, id), pay, "lapak_" .. id)
		if sold <= 0 then
			return false
		end
		note(data, day, id, sold)
		Notify.send(player, "n_lapak_sold", sold, value)
		return true
	elseif stall.kind == "ikan" then
		local total = 0
		for _, fishId in Mancing.order do
			local fish = Mancing.list[fishId]
			local have = Inventory.get(data, Mancing.itemId(fishId))
			local mine = not fish.junk and (fish.rare or not stall.rare) and (rowId == "semua" or rowId == fishId)
			if mine and have > 0 and Inventory.take(data, Mancing.itemId(fishId), have) then
				total += math.floor(fish.price * fishPay(stall, data)) * math.floor(have)
			end
		end
		if total <= 0 then
			return false
		end
		EconomyService.addCash(player, total, true, { sku = "ikan" })
		State.touch(player, "items")
		Notify.send(player, "n_ikan_sold", total)
		return true
	elseif stall.kind == "bibit" then
		local count = tonumber(rowId)
		local cropId = LapakService.seed(player, data, id, day)
		if not cropId or (count ~= 1 and count ~= 5) or done(data, day, id) + count > Lapak.bibit.count then
			return false
		end
		if not EconomyService.trySpend(player, seedPrice(cropId) * count, { sku = "lapak_bibit_" .. cropId }) then
			return false
		end
		Inventory.addSeed(data, cropId, count)
		note(data, day, id, count)
		EconomyService.sync(player)
		State.touch(player, "items")
		Notify.send(player, "n_bought_seeds", count, "@crop_" .. cropId)
		return true
	elseif stall.kind == "aman" and rowId == "bayar" and done(data, day, id) == 0 then
		if not EconomyService.trySpend(player, LapakService.guardFee(data), { sku = "uang_keamanan" }) then
			return false
		end
		note(data, day, id, 1)
		SusService.reduce(player, Lapak.aman.sus, "keamanan")
		Notify.send(player, "n_aman")
		return true
	end
	return false
end

function LapakService.act(player: Player, id: any, rowId: any): boolean
	if not RateLimit.allow(player, "Lapak_Act", 4) or type(rowId) ~= "string" then
		return false
	end
	if type(id) == "string" and panels[id] then
		local data = PlayerData.get(player)
		if not data or not panelPosition(player, id) then
			return false
		end
		panels[id].act(player, data, rowId)
		return showPanel(player, id)
	end
	if not allowed(player, id) then
		return false
	end
	local data = PlayerData.get(player)
	local changed = data ~= nil and act(player, data, id, rowId, Lapak.day(os.time()))
	local view = LapakService.view(player, id)
	if view then
		Remotes.Lapak_Show:FireClient(player, view, positions[id])
	end
	return changed
end

-- The map ------------------------------------------------------------------------------------------------------------

local function nearest(folder: Instance, name: string, x: number, z: number): Model?
	local best, distance = nil, math.huge
	for _, item in folder:GetChildren() do
		if item:IsA("Model") and item.Name == name then
			local at = item:GetPivot().Position
			local d = (at.X - x) ^ 2 + (at.Z - z) ^ 2
			if d < distance then
				best, distance = item, d
			end
		end
	end
	return best
end

local function frameOf(map: Instance, stall: any): CFrame?
	if stall.at then
		return CFrame.new(stall.at[1], stall.at[2], stall.at[3])
	end
	local desa = map:FindFirstChild("Desa")
	local folder = if stall.folder == "Lobby"
		then map:FindFirstChild(Nongkrong.FOLDER)
		else desa and desa:FindFirstChild("RukoPasar")
	local spot = stall.near or { 0, 0 }
	local model = folder and nearest(folder, stall.model, spot[1], spot[2])
	if not model then
		return nil
	end
	if stall.door and folder then
		local at = model:GetPivot() * CFrame.new(0, 0, 9)
		local door = nearest(folder, stall.door, at.X, at.Z)
		if door and (door:GetPivot().Position - at.Position).Magnitude < 8 then
			door:Destroy() -- only in this running server; the map keeps its door
		end
	end
	return model:GetPivot()
end

-- A villager who stands in one spot (client World/VillageLife shows them).
function LapakService.seller(routes: Instance?, id: string, stall: any, frame: CFrame)
	if not routes or not stall.seller then
		return
	end
	local at = (frame * CFrame.new(stall.seller.x or 0, 0, stall.seller.z)).Position
	local _, yaw = frame:ToOrientation()
	local route = Instance.new("Configuration")
	route.Name = "lapak_" .. id
	for key, value in
		{
			Template = stall.seller.template,
			Kind = "idle",
			Points = HttpService:JSONEncode({ { at.X, at.Z } }),
			Yaw = math.deg(yaw) + (stall.seller.turn or 0),
			Floor = (if stall.at then stall.at[2] else COUNTER) + stall.seller.y,
		} :: { [string]: any }
	do
		route:SetAttribute(key, value)
	end
	route.Parent = routes
end

-- The two blank boards of a food cart.
local function paint(parent: Instance, text: string, frame: CFrame)
	for _, at in { { 0, 2.55, 1.55, 3.4, 0.8 }, { -0.7, 6.1, 2.4, 3.4, 0.7 } } do
		local face = Props.part({
			Name = "PapanTulisan",
			Size = Vector3.new(at[4], at[5], 0.05),
			CFrame = frame * CFrame.new(at[1], at[2], at[3]),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
		})
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back -- +Z, the front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 50
		gui.MaxDistance = 90
		local label = Instance.new("TextLabel")
		label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		label.Font = Enum.Font.FredokaOne
		label.Text, label.TextScaled = text, true
		label.TextColor3 = Color3.fromRGB(124, 34, 24)
		label.Parent = gui
		gui.Parent = face
		face.Parent = parent
	end
end

-- A prompt that opens the panel `id`; client UI/Lapak translates it and hides it during the tutorial.
function LapakService.prompt(parent: Instance, id: string, object: string, action: string): ProximityPrompt
	local prompt = Props.prompt(parent, id, "Lihat")
	prompt.MaxActivationDistance = 9
	prompt:SetAttribute("Objek", object)
	prompt:SetAttribute("Aksi", action)
	prompt:SetAttribute("Buka", true)
	CollectionService:AddTag(prompt, "LapakPrompt")
	prompt.Triggered:Connect(function(player)
		if RateLimit.allow(player, "Lapak", 3) then
			LapakService.show(player, id)
		end
	end)
	return prompt
end

local function light(stand: BasePart): PointLight
	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromRGB(255, 205, 140)
	lamp.Range, lamp.Brightness = 13, 0.4 -- the walls round it are pale
	lamp.Shadows = false
	lamp.Enabled = false
	lamp.Parent = stand
	return lamp
end

function LapakService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has no stalls
	if not Lapak.enabled or not map then
		return
	end
	Remotes.Lapak_Act.OnServerEvent:Connect(function(player, id, rowId)
		LapakService.act(player, id, rowId)
	end)
	local life = ReplicatedStorage:FindFirstChild("VillageLife")
	local routes = life and life:FindFirstChild("Routes")
	local folder = Instance.new("Folder")
	folder.Name = "Lapak"
	local clocked: { { stall: any, prompt: ProximityPrompt, lamp: PointLight } } = {}
	local count = 0
	for _, id in Lapak.order do
		local stall = Lapak.list[id]
		local frame = if stall.folder ~= "Anchor" and not stall.off then frameOf(map, stall) else nil
		if frame then
			local stand = Props.part({
				Name = id,
				Size = Vector3.one,
				CFrame = frame * CFrame.new(0, if stall.at then 2.5 else 3.2, stall.front),
				Transparency = 1,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
			})
			local prompt = LapakService.prompt(stand, id, "lapak_" .. id, "prompt_lapak_" .. stall.kind)
			if stall.hours then
				table.insert(clocked, { stall = stall, prompt = prompt, lamp = light(stand) })
			end
			stand.Parent = folder
			LapakService.place(id, stand.Position)
			LapakService.seller(routes, id, stall, frame)
			if stall.sign then
				paint(folder, stall.sign, frame)
			end
			count += 1
		end
	end
	folder.Parent = Workspace
	local function hours()
		local clock = LapakService.clock()
		for _, item in clocked do
			local open = Lapak.isOpen(item.stall, clock)
			if item.prompt:GetAttribute("Buka") ~= open then
				item.prompt:SetAttribute("Buka", open)
			end
			item.lamp.Enabled = open
		end
	end
	hours()
	task.spawn(function()
		while true do
			task.wait(2)
			hours()
		end
	end)
	print(`[Lapak] {count} stalls open`)
end

return LapakService
