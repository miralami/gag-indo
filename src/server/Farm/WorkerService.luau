-- WorkerService: the hired buruh tani (v2 PLAN §3.4), one for each job in Config/Worker.
--
-- Owns `data.worker` and the wage. On every pass the harvester asks FarmService for ready
-- tiles and harvests up to a few of them straight into the gudang, charging per item. He stops
-- when the shift ends, the gudang is full, or the cash runs out.
--
-- Start order: after FarmService (tile data) and StorageService (gudang capacity).

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Worker = require(Shared.Config.Worker)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local FarmService = require(script.Parent.FarmService)
local StorageService = require(script.Parent.StorageService)

local WorkerService = {}

local HIRE_RATE = 2

function WorkerService.endsAt(data, job: string?): number
	return tonumber((data.worker or {})[Worker.jobs[job or "panen"].key]) or 0
end

-- Auto-Panen pass holders never pay a wage; everyone else pays per harvested item.
function WorkerService.wageFor(player: Player?): number
	if player and player:GetAttribute("Pass_AutoPanen") then
		return 0
	end
	return Worker.wagePerItem
end

-- `player` is optional so old call sites still work; the Auto-Panen pass keeps the buruh on.
function WorkerService.active(data, now: number?, player: Player?): boolean
	if player and player:GetAttribute("Pass_AutoPanen") then
		return true
	end
	return WorkerService.endsAt(data) > (now or os.time())
end

function WorkerService.publish(player: Player, data)
	player:SetAttribute("WorkerUntil", WorkerService.endsAt(data))
	player:SetAttribute("WorkerActive", WorkerService.active(data, nil, player))
	for _, job in Worker.jobOrder do
		if job ~= "panen" then
			player:SetAttribute("WorkerUntil_" .. job, WorkerService.endsAt(data, job))
		end
	end
end

function WorkerService.hire(player: Player, job: any?): boolean
	job = if job == nil then "panen" else job
	local def = if type(job) == "string" then Worker.jobs[job] else nil
	if not def then
		return false
	end
	if not RateLimit.allow(player, "Worker_Hire", HIRE_RATE) then
		return false
	end
	local data = PlayerData.get(player)
	if not data then
		return false
	end
	if def.rank and not EconomyService.hasRank(data, def.rank) then
		Notify.send(player, "n_rank_locked", "@rank_" .. def.rank)
		return false
	end
	if job == "panen" and player:GetAttribute("Pass_AutoPanen") then
		-- The pass already keeps a free buruh on; hiring would charge for nothing.
		Notify.send(player, "n_worker_hired_auto")
		return true
	end
	if WorkerService.endsAt(data, job) > os.time() then
		Notify.send(player, "n_worker_busy")
		return false
	end
	if not EconomyService.trySpend(player, Worker.hireCost, { sku = "buruh_sewa" }) then
		return false
	end
	if type(data.worker) ~= "table" then
		data.worker = { hiredUntil = 0 }
	end
	data.worker[def.key] = os.time() + Worker.hireSeconds
	WorkerService.publish(player, data)
	Notify.send(player, "n_worker_hired", math.floor(Worker.hireSeconds / 60), Worker.hireCost, Worker.wagePerItem)
	return true
end

-- One pass of the hoer, the planter and the carrier, in that order: seeds go into good ground. They work for the same wage and wait when there is nothing to do; without
-- money they stay idle until their shift ends. Returns how many items each worked.
function WorkerService.tickHelpers(player: Player): (number, number, number)
	local data = PlayerData.get(player)
	if not data then
		return 0, 0, 0
	end
	local function work(job: string, run: (number) -> number): number
		if WorkerService.endsAt(data, job) <= os.time() then
			return 0
		end
		local cash = if type(data.cash) == "number" and data.cash == data.cash then data.cash else 0
		local limit = math.min(Worker.jobs[job].items, math.floor(cash / Worker.wagePerItem))
		local done = if limit > 0 then run(limit) else 0
		if done > 0 then
			EconomyService.trySpend(player, done * Worker.wagePerItem, { sku = "upah_buruh" })
		end
		return done
	end
	local hoed = work("bajak", function(limit)
		return FarmService.hoeAuto(player, limit)
	end)
	local planted = work("tanam", function(limit)
		return FarmService.plantAuto(player, limit)
	end)
	local hauled = work("angkut", function(limit)
		return StorageService.haul(player, limit)
	end)
	return planted, hauled, hoed
end

-- One pass for one player. Returns how many items the buruh harvested.
function WorkerService.tick(player: Player): number
	local data = PlayerData.get(player)
	if not data then
		return 0
	end
	local now = os.time()
	if not WorkerService.active(data, now, player) then
		if player:GetAttribute("WorkerActive") then
			WorkerService.publish(player, data)
		end
		return 0
	end

	local wage = WorkerService.wageFor(player)
	local affordable: number
	if wage <= 0 then
		affordable = Worker.maxItemsPerPass
	else
		local cash = data.cash
		if type(cash) ~= "number" or cash ~= cash then
			-- Damaged save: an unknown balance is repaired to 0, never harvested on credit.
			data.cash = 0
			cash = 0
		elseif cash == math.huge then
			cash = 0
		end
		affordable = math.min(Worker.maxItemsPerPass, math.floor(cash / wage))
	end
	if affordable <= 0 then
		-- No cash for the wage: the buruh goes home.
		if type(data.worker) ~= "table" then
			data.worker = {}
		end
		data.worker.hiredUntil = 0
		Notify.send(player, "n_worker_unpaid")
		WorkerService.publish(player, data)
		return 0
	end

	local harvested = 0
	for _, index in FarmService.readyForHelp(player) do
		if harvested >= affordable then
			break
		end
		if StorageService.used(data) >= StorageService.capacity(player, data) then
			Notify.send(player, "n_gudang_full")
			break
		end
		if FarmService.harvestToStorage(player, index) then
			harvested += 1
		end
	end

	if harvested > 0 then
		if wage > 0 then
			EconomyService.trySpend(player, harvested * wage, { sku = "upah_buruh" })
		end
		Notify.send(player, "n_worker_harvested", harvested, wage * harvested)
	end
	WorkerService.publish(player, data)
	return harvested
end

function WorkerService.start()
	Remotes.Worker_Hire.OnServerEvent:Connect(function(player, job)
		WorkerService.hire(player, job)
	end)

	PlayerData.onLoaded(function(player, data)
		WorkerService.publish(player, data)
	end)

	task.spawn(function()
		while true do
			task.wait(Worker.intervalSeconds)
			for _, player in Players:GetPlayers() do
				WorkerService.tick(player)
				WorkerService.tickHelpers(player)
			end
		end
	end)
end

return WorkerService
