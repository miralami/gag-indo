-- PatroliService: walks the village guard from yard to yard (Config/Patroli) and decides what he has seen.
--
-- He owns no law of his own: certainty fills the Sus meter, and SusService turns a full meter into a raid. The owner of
-- the yard reads `Curiga` (0 to 100) and `PatroliDi` (he is in your yard) from player attributes.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Cosmetics = require(Shared.Config.Cosmetics)
local DayCycle = require(Shared.World.DayCycle)
local Law = require(Shared.Config.Law)
local Mesin = require(Shared.Config.Mesin)
local Patroli = require(Shared.Config.Patroli)
local Strings = require(Shared.Strings)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local Analytics = require(script.Parent.Parent.Analytics.Analytics)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local PlotService = require(script.Parent.Parent.Farm.PlotService)
local SeasonService = require(script.Parent.Parent.Season.SeasonService)
local NpcFactory = require(script.Parent.Parent.World.NpcFactory)
local Props = require(script.Parent.Parent.World.Props)
local Village = require(script.Parent.Parent.World.Village)
local CheatService = require(script.Parent.CheatService)
local RaidService = require(script.Parent.RaidService)
local SusService = require(script.Parent.SusService)

local PatroliService = {}

local STEP = 0.5
local npc: any = nil
local visiting: Player? = nil -- whose yard he stands in
local coffeeUntil = 0
local seenAt: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any -- when he left each yard
local last: Player? = nil
local called: Player? = nil -- a playtest wants him now (Testing/Harness)

local function range(): number
	return if DayCycle.isNight(SeasonService.dayElapsed()) then Patroli.nightRange else Patroli.range
end

local function setSuspicion(player: Player, value: number)
	player:SetAttribute("Curiga", math.floor(value + 0.5))
end

-- Busy with a raid, just had one, or in jail: he leaves such a yard alone.
local function leftAlone(player: Player, data): boolean
	local safeUntil = type(data.cooldowns) == "table" and tonumber(data.cooldowns.raidSafeUntil) or 0
	return RaidService.isBusy(player) or os.time() < safeUntil
end

local function hotSlots(plot): { BasePart }
	local out = {}
	for _, tile in plot.tiles do
		if tile:GetAttribute("Hot") == true then
			table.insert(out, tile)
		end
	end
	return out
end

-- The yard he visits next, or nil. Never the same twice in a row while there is another.
-- He has just been here: this yard gets its quiet minutes (Patroli.againSeconds).
function PatroliService.visited(player: Player)
	seenAt[player] = os.clock()
end

local function quiet(player: Player): boolean
	local at = seenAt[player]
	return at ~= nil and os.clock() - at < Patroli.againSeconds
end

function PatroliService.choose(roll: number): Player?
	local list, weights = {}, {}
	for _, player in Players:GetPlayers() do
		local data = PlayerData.get(player)
		local plot = PlotService.getPlotOf(player)
		if
			data
			and plot
			and EconomyService.hasRank(data, Patroli.rank)
			and not leftAlone(player, data)
			and not quiet(player)
		then
			table.insert(list, player)
			table.insert(weights, Patroli.weight(Mesin.count(data), tonumber(data.tilesOwned) or 0, #hotSlots(plot)))
		end
	end
	if #list > 1 and last then
		local index = table.find(list, last)
		if index then
			table.remove(list, index)
			table.remove(weights, index)
		end
	end
	return list[Patroli.pick(weights, roll)]
end

local function caught(player: Player, reason: string)
	setSuspicion(player, 0)
	Notify.send(player, "n_patroli_caught")
	Analytics.track(player, "patrol_caught", 1, { reason })
	SusService.add(player, Law.susMax, "patroli") -- a full meter is a raid
end

-- One look of `dt` seconds at the yard he stands in. Returns the owner's suspicion.
function PatroliService.look(player: Player, eye: Vector3, facing: Vector3, dt: number): number
	local data = PlayerData.get(player)
	local plot = PlotService.getPlotOf(player)
	if not data or not plot or leftAlone(player, data) then
		return 0
	end
	local seen = 0
	for _, tile in hotSlots(plot) do
		if Patroli.sees(eye, facing, tile.Position, range()) then
			seen += 1
		end
	end
	local value = Patroli.suspicion(tonumber(player:GetAttribute("Curiga")) or 0, seen, dt)
	setSuspicion(player, value)
	if value >= 100 then
		caught(player, "oplosan")
	end
	return value
end

-- A cheat happened somewhere: does he see the person who did it?
function PatroliService.witness(player: Player, eye: Vector3, facing: Vector3): boolean
	local data = PlayerData.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		not data
		or not root
		or os.clock() < coffeeUntil
		or leftAlone(player, data)
		or not EconomyService.hasRank(data, Patroli.rank)
		or not Patroli.sees(eye, facing, root.Position, range())
	then
		return false
	end
	caught(player, "tertangkap_basah")
	return true
end

local function pose(): (Vector3, Vector3)
	local pivot = npc.model:GetPivot()
	return pivot.Position, pivot.LookVector
end

-- Coffee: he forgets this yard and sits down for a while.
function PatroliService.coffee(player: Player): boolean
	if not RateLimit.allow(player, "Patroli_Coffee", 1) then
		return false
	end
	local data = PlayerData.get(player)
	if not data or os.clock() < coffeeUntil or RaidService.isBusy(player) then
		return false
	end
	if not EconomyService.trySpend(player, Patroli.coffee(data.cash), { sku = "kopi_hansip" }) then
		return false
	end
	coffeeUntil = os.clock() + Patroli.coffeeSeconds
	for _, other in Players:GetPlayers() do
		setSuspicion(other, 0)
	end
	Notify.send(player, "n_patroli_coffee")
	return true
end

local function onBreak(): boolean
	return os.clock() < coffeeUntil
end

local function leave(player: Player?)
	visiting = nil
	if player then
		player:SetAttribute("PatroliDi", nil)
		setSuspicion(player, 0)
		PatroliService.visited(player)
	end
end

local function visit(player: Player)
	local plot = PlotService.getPlotOf(player)
	if not plot then
		return
	end
	last = player
	Notify.send(player, "n_patroli_coming")
	-- through the gate and along the yard's path, not over the beds
	local gate, inside = plot.frame * CFrame.new(40, 0, 50), plot.frame * CFrame.new(40, 0, 14)
	npc:walkTo(gate.Position, Patroli.speed)
	npc:walkTo(inside.Position, Patroli.speed)
	if onBreak() or player.Parent ~= Players then
		return
	end
	visiting = player
	player:SetAttribute("PatroliDi", true)
	npc:say(Strings.get("id", "patroli_say"), 4)
	local views = { CFrame.new(0, 0, 14), CFrame.new(10, 0, 60), CFrame.new(0, 0, -30), CFrame.new(80, 0, 14) }
	local waited = 0
	while waited < Patroli.staySeconds and not onBreak() and player.Parent == Players do
		local view = views[math.floor(waited / Patroli.turnSeconds) % #views + 1]
		npc:lookAt((plot.frame * view).Position)
		local eye, facing = pose()
		PatroliService.look(player, eye, facing, STEP)
		waited += task.wait(STEP)
	end
	leave(player)
	npc:walkTo(gate.Position, Patroli.speed)
end

function PatroliService.call(player: Player)
	called = player
end

local function round()
	while true do
		local rested = 0
		while rested < Patroli.restSeconds and not called do
			rested += task.wait(0.5)
		end
		if onBreak() then
			npc:walkTo(npc.homeCFrame.Position, Patroli.speed)
			while onBreak() do
				task.wait(1)
			end
		end
		local target = called or PatroliService.choose(math.random())
		called = nil
		if target then
			local ok, problem = pcall(visit, target)
			if not ok then
				warn("[Patroli] visit stopped:", problem)
				leave(target)
			end
		else
			npc:walkTo(npc.homeCFrame.Position, Patroli.speed) -- nobody to look in on: back to the pos ronda
		end
	end
end

function PatroliService.start()
	if not Patroli.enabled then
		return
	end
	local post = Village.getPosition("ronda")
	local feet = Vector3.new(post.X + 5, 0.5, post.Z - 7) -- on the ground before the pos ronda, not in its floor
	npc = NpcFactory.villager({
		name = "Hansip Bejo",
		template = "R7_petani",
		position = feet,
		shirt = Cosmetics.hansip.badan,
		trousers = Cosmetics.hansip.pinggang,
		looks = { "topi_hansip", "kumis" },
	}) or NpcFactory.build({
		name = "Hansip Bejo",
		position = feet,
		shirt = Color3.fromRGB(74, 92, 58),
		cap = Color3.fromRGB(54, 68, 42),
		mustache = true,
	})
	local prompt = Props.prompt(npc.torso, "Hansip", "Ajak ngopi")
	prompt.MaxActivationDistance = 12
	CollectionService:AddTag(prompt, "PatroliPrompt")
	prompt.Triggered:Connect(function(player)
		PatroliService.coffee(player)
	end)
	CheatService.onCheat(function(player)
		local eye, facing = pose()
		PatroliService.witness(player, eye, facing)
	end)
	Players.PlayerRemoving:Connect(function(player)
		if visiting == player then
			visiting = nil
		end
		if last == player then
			last = nil
		end
	end)
	task.spawn(round)
end

return PatroliService
