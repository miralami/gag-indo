-- JemuranService: the drying floor in each yard (Config/Jemuran). Owns `data.jemuran`.
--
-- One prompt does everything: lay the sack out, look how far it is, and pick it up. Dry goods get the `jemuran` trait,
-- which carries the price. Rain or night stops the sun but never spoils anything; then the player may also take the
-- goods back undried. Hot (oplosan) produce is refused, like in the gudang: a raid is never dodged by moving evidence.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local DayCycle = require(Shared.World.DayCycle)
local JemuranConfig = require(Shared.Config.Jemuran)
local Produce = require(Shared.Produce)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local State = require(script.Parent.Parent.Net.State)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local SeasonService = require(script.Parent.Parent.Season.SeasonService)
local Props = require(script.Parent.Parent.World.Props)
local PlotService = require(script.Parent.PlotService)

local JemuranService = {}

local UNLOCK_DELAY = 12 -- seconds after joining or ranking up, so the ceremony has the screen to itself

type Floor = { prompt: ProximityPrompt, tarp: BasePart, grain: { BasePart } }

local floors: { [number]: Floor } = {}
local eligibleSince: { [Player]: number } = {}

local function floorOf(data): { stacks: { [string]: any }, sun: number }
	if type(data.jemuran) ~= "table" then
		data.jemuran = { stacks = {}, sun = 0 }
	end
	if type(data.jemuran.stacks) ~= "table" then
		data.jemuran.stacks = {}
	end
	data.jemuran.sun = tonumber(data.jemuran.sun) or 0
	return data.jemuran
end

function JemuranService.state(data): string
	local floor = floorOf(data)
	if Produce.count(floor.stacks) <= 0 then
		return "empty"
	end
	return if floor.sun >= JemuranConfig.sunSeconds then "dry" else "drying"
end

function JemuranService.isSunny(): boolean
	return JemuranConfig.isSunny(DayCycle.phaseInfo(SeasonService.dayElapsed()).id, SeasonService.cuaca())
end

-- Shows the state on the owner's floor: the client words the prompt from these attributes (UI/Tiles).
local function show(player: Player, data)
	local plot = PlotService.getPlotOf(player)
	local floor = plot and floors[plot.index]
	if not floor then
		return
	end
	local state = JemuranService.state(data)
	local open = EconomyService.hasRank(data, JemuranConfig.rank)
	floor.prompt.Enabled = open
	floor.prompt:SetAttribute("State", state)
	floor.prompt:SetAttribute("Percent", math.floor(math.min(1, floorOf(data).sun / JemuranConfig.sunSeconds) * 100))
	floor.tarp.Transparency = if state == "empty" then 1 else 0 -- rolled up while nothing lies on it
	local count = Produce.count(floorOf(data).stacks)
	for index, part in floor.grain do
		part.Transparency = if index <= count then 0 else 1
		part.Color = if state == "dry" then Color3.fromRGB(236, 188, 84) else Color3.fromRGB(190, 172, 92)
	end
end

local function changed(player: Player, data)
	EconomyService.sync(player)
	State.touch(player, "produce")
	show(player, data)
end

-- Moves up to `capacity` clean, undried items from the sack to the floor. Returns how many.
function JemuranService.lay(data): number
	local floor = floorOf(data)
	local sack = if type(data.produce) == "table" then data.produce else {}
	local keys = {}
	for key in sack do
		table.insert(keys, key)
	end
	table.sort(keys)
	local free = JemuranConfig.capacity
	for _, key in keys do
		local stack = sack[key]
		if
			free > 0
			and type(stack) == "table"
			and Produce.validCount(stack.count)
			and stack.count > 0
			and JemuranConfig.crops[stack.crop]
			and not Produce.isHot(stack)
			and not Produce.hasTrait(stack, JemuranConfig.trait)
		then
			local amount = math.min(stack.count, free)
			local average = stack.qualitySum / stack.count
			for _ = 1, amount do
				Produce.add(floor.stacks, stack.crop, average, { tier = stack.tier, traits = stack.traits })
			end
			stack.count -= amount
			stack.qualitySum -= average * amount
			if stack.count <= 0 then
				sack[key] = nil
			end
			free -= amount
		end
	end
	floor.sun = 0
	return JemuranConfig.capacity - free
end

-- Everything on the floor goes back into the sack; dry goods get the trait and are no longer wet.
function JemuranService.take(data): number
	local floor = floorOf(data)
	local dry = JemuranService.state(data) == "dry"
	if type(data.produce) ~= "table" then
		data.produce = {}
	end
	local moved = 0
	for _, stack in floor.stacks do
		local count = if type(stack) == "table" and Produce.validCount(stack.count) then stack.count else 0
		count = math.min(count, JemuranConfig.capacity) -- a damaged save never gives more than the floor holds
		if count > 0 then
			local traits = {}
			for _, trait in stack.traits or {} do
				if not (dry and trait == "basah") then
					table.insert(traits, trait)
				end
			end
			if dry then
				table.insert(traits, JemuranConfig.trait)
			end
			for _ = 1, count do
				Produce.add(data.produce, stack.crop, stack.qualitySum / count, { tier = stack.tier, traits = traits })
			end
			moved += count
		end
	end
	floor.stacks = {}
	floor.sun = 0
	return moved
end

function JemuranService.use(player: Player, plotIndex: number)
	if not RateLimit.allow(player, "Jemuran", 2) then
		return
	end
	local data = PlayerData.get(player)
	local plot = PlotService.getPlotOf(player)
	if not data or not plot or not EconomyService.hasRank(data, JemuranConfig.rank) then
		return
	end
	if plot.index ~= plotIndex then
		Notify.send(player, "n_jemuran_other")
		return
	end
	local state = JemuranService.state(data)
	if state == "empty" then
		local count = JemuranService.lay(data)
		if count <= 0 then
			Notify.send(player, "n_jemuran_nothing")
			return
		end
		local cuaca = SeasonService.cuaca()
		local key = if JemuranService.isSunny()
			then "n_jemuran_laid"
			elseif cuaca == "hujan" or cuaca == "badai" then "n_jemuran_laid_rain"
			else "n_jemuran_laid_no_sun"
		Notify.send(player, key, count)
	elseif state == "dry" then
		Notify.send(player, "n_jemuran_dry_taken", JemuranService.take(data))
	elseif JemuranService.isSunny() then
		Notify.send(player, "n_jemuran_wait")
		return
	else
		Notify.send(player, "n_jemuran_wet_taken", JemuranService.take(data))
	end
	changed(player, data)
end

-- One second for one player.
function JemuranService.step(player: Player, data, sunny: boolean, now: number)
	if not EconomyService.hasRank(data, JemuranConfig.rank) then
		return
	end
	eligibleSince[player] = eligibleSince[player] or now
	local flags = data.story and data.story.flags
	if type(flags) == "table" and not flags.jemuran and now - eligibleSince[player] >= UNLOCK_DELAY then
		flags.jemuran = true
		Notify.send(player, "n_jemuran_unlocked")
	end
	if JemuranService.state(data) == "drying" and sunny then
		local floor = floorOf(data)
		floor.sun += 1
		if floor.sun >= JemuranConfig.sunSeconds then
			Notify.send(player, "n_jemuran_dry")
		end
	end
	show(player, data)
end

-- Tarp, a heap for every item and the prompt, on the zone the map builder marked out (`Zona_jemuran`).
local function buildFloor(index: number, zone: BasePart)
	local model = Instance.new("Model")
	model.Name = "Jemuran_" .. index
	local function slab(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material): Part
		local part = Props.part({
			Name = name,
			Size = size,
			CFrame = zone.CFrame * offset,
			Color = color,
			Material = material,
			CanCollide = false,
			CanQuery = false,
		})
		part.Parent = model
		return part
	end
	local width, depth = zone.Size.X, zone.Size.Z
	local tarp = slab(
		"Terpal",
		Vector3.new(width - 4, 0.08, depth - 2),
		CFrame.new(0, 0.12, 0),
		Color3.fromRGB(104, 156, 214),
		Enum.Material.SmoothPlastic
	)
	tarp.Transparency = 1
	-- One heap per item, two rows of four, so the floor shows how much lies on it.
	local grain = {}
	for heap = 1, JemuranConfig.capacity do
		local column, row = (heap - 1) // 2, (heap - 1) % 2
		local columns = math.ceil(JemuranConfig.capacity / 2)
		local x = -width / 2 + 7 + column * ((width - 11) / math.max(1, columns - 1))
		local pile = slab(
			"Gabah",
			Vector3.new(4, 1.5, 3),
			CFrame.new(x, 0.2, (row - 0.5) * 3.4),
			Color3.fromRGB(168, 150, 82),
			Enum.Material.Sand
		)
		local mound = Instance.new("SpecialMesh")
		mound.MeshType = Enum.MeshType.Sphere
		mound.Parent = pile
		pile.Transparency = 1
		table.insert(grain, pile)
	end
	-- At the end by the yard's path and at hand height: from the middle of the floor it was out of view and out of reach.
	local handle =
		slab("Gagang", Vector3.one, CFrame.new(-width / 2 + 4, 2, 0), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	handle.Transparency = 1
	local prompt = Props.prompt(handle, "Jemuran", "Jemur")
	prompt.MaxActivationDistance = 12
	prompt.Enabled = false
	prompt:SetAttribute("State", "empty")
	CollectionService:AddTag(prompt, "JemuranPrompt")
	prompt.Triggered:Connect(function(player)
		JemuranService.use(player, index)
	end)
	floors[index] = { prompt = prompt, tarp = tarp, grain = grain }
	model.Parent = Workspace
end

function JemuranService.release(player: Player)
	eligibleSince[player] = nil
end

function JemuranService.start()
	if not JemuranConfig.enabled then
		return
	end
	local map = Workspace:FindFirstChild("JuraganMap")
	if not map then
		return -- the greybox has no yards
	end
	for _, item in map:GetDescendants() do
		if item.Name == "Zona_jemuran" and item:IsA("BasePart") and item.Parent then
			local index = tonumber(string.match(item.Parent.Name, "^Kebun_(%d+)$"))
			if index then
				buildFloor(index, item)
			end
		end
	end
	local Players = game:GetService("Players")
	Players.PlayerRemoving:Connect(JemuranService.release)
	task.spawn(function()
		while true do
			task.wait(1)
			local sunny = JemuranService.isSunny()
			local busy = {}
			for _, player in Players:GetPlayers() do
				local data = PlayerData.get(player)
				local plot = PlotService.getPlotOf(player)
				if data and plot then
					busy[plot.index] = true
					JemuranService.step(player, data, sunny, os.clock())
				end
			end
			for index, floor in floors do -- a plot whose owner left
				if not busy[index] and floor.prompt.Enabled then
					floor.prompt.Enabled = false
					floor.tarp.Transparency = 1
					for _, part in floor.grain do
						part.Transparency = 1
					end
				end
			end
		end
	end)
end

return JemuranService
