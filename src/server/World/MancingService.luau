--!strict
-- MancingService: fishing in the lobby's pond (Config/Mancing). The server casts, decides when it bites and what it is; the
-- client only says "now". Early or late, and the fish is gone.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Makanan = require(Shared.Config.Makanan)
local Mancing = require(Shared.Config.Mancing)
local Nongkrong = require(Shared.Nongkrong)
local Inventory = require(Shared.Inventory)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local Notify = require(script.Parent.Parent.Net.Notify)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local State = require(script.Parent.Parent.Net.State)
local RaidService = require(script.Parent.Parent.Law.RaidService)
local RankService = require(script.Parent.Parent.Progression.RankService)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local Genggam = require(script.Parent.Genggam)
local Props = require(script.Parent.Props)

local MancingService = {}

local WATER = -0.05 -- height of the pond's surface

type Session = { spot: number, phase: string, biteAt: number, float: Part?, rod: Model? }
local sessions: { [Player]: Session } = {}

local function spotPosition(index: number): Vector3
	local spot = Mancing.spots[index]
	return Vector3.new(spot.x, spot.y, spot.z)
end

local function clearFloat(session: Session)
	if session.float then
		session.float:Destroy()
		session.float = nil
	end
end

function MancingService.phase(player: Player): string?
	local session = sessions[player]
	return if session then session.phase else nil
end

function MancingService.stop(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	clearFloat(session)
	if session.rod then
		Genggam.drop(player.Character)
	end
	Remotes.Mancing_State:FireClient(player, "off")
end

function MancingService.cast(player: Player, index: number, now: number, rng: (() -> number)?): boolean
	local data = PlayerData.get(player)
	if not Mancing.enabled or not data or not Mancing.spots[index] or RaidService.isBusy(player) then
		return false
	end
	if not EconomyService.near(player, spotPosition(index), Mancing.reach) then
		Notify.send(player, "n_too_far")
		return false
	end
	local session = sessions[player]
	if session and session.phase ~= "idle" and session.spot == index then
		return false
	end
	if session then
		clearFloat(session)
	end
	local random = rng or math.random
	local low, high = Mancing.wait[1], Mancing.wait[2]
	local wait = (low + (high - low) * random()) / Makanan.of(player, "mancing")
	local rod = if session
			and session.rod
			and session.rod.Parent
		then session.rod
		else Genggam.hold(player.Character, "joran", "c49e54")
	local float = nil
	if rod then
		local to = Mancing.spots[index].float
		float = Genggam.float(rod, Vector3.new(to[1], WATER, to[2]))
	end
	sessions[player] = { spot = index, phase = "wait", biteAt = now + wait, float = float, rod = rod }
	Remotes.Mancing_State:FireClient(player, "wait")
	return true
end

local function idle(player: Player, session: Session, detail: any?)
	session.phase = "idle"
	clearFloat(session)
	Remotes.Mancing_State:FireClient(player, "idle", detail)
end

local function land(player: Player, id: string)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	if type(data.mancing) ~= "table" or type(data.mancing.caught) ~= "table" then
		data.mancing = { caught = {} }
	end
	local caught = data.mancing.caught
	local before = if type(caught[id]) == "number" then caught[id] else 0
	caught[id] = before + 1
	local fish = Mancing.list[id]
	if not fish.junk then
		Inventory.add(data, Mancing.itemId(id), 1)
		State.touch(player, "items")
		Notify.send(player, if fish.rare then "n_mancing_rare" else "n_mancing_got", "@ikan_" .. id, fish.price)
		if fish.rare then
			Notify.broadcast("n_mancing_news", player.DisplayName, "@ikan_" .. id)
		end
	elseif id == "sandal" then
		Notify.send(player, "n_mancing_sandal")
		RankService.addNamaBaik(player, 1, "sandal")
	else
		Notify.send(player, "n_mancing_" .. id)
	end
end

-- The player pressed. Returns what came up, or nil.
function MancingService.pull(player: Player, now: number, rng: (() -> number)?): string?
	local session = sessions[player]
	if not session or session.phase == "idle" then
		return nil
	end
	if now < session.biteAt then
		Notify.send(player, "n_mancing_early")
		idle(player, session)
		return nil
	end
	if now > session.biteAt + Mancing.window + Mancing.grace then
		Notify.send(player, "n_mancing_late")
		idle(player, session)
		return nil
	end
	local id = Mancing.pick((rng or math.random)())
	land(player, id)
	idle(player, session, id)
	return id
end

function MancingService.tick(now: number)
	for player, session in sessions do
		if RaidService.isBusy(player) or not EconomyService.near(player, spotPosition(session.spot), Mancing.reach) then
			MancingService.stop(player)
		elseif session.phase == "wait" and now >= session.biteAt then
			session.phase = "bite"
			if session.float then
				session.float.Position -= Vector3.new(0, 0.55, 0)
			end
			Remotes.Mancing_State:FireClient(player, "bite", Mancing.window)
		elseif session.phase == "bite" and now > session.biteAt + Mancing.window + Mancing.grace then
			Notify.send(player, "n_mancing_late")
			idle(player, session)
		end
	end
end

function MancingService.start()
	local map = Workspace:FindFirstChild("JuraganMap")
	if not Mancing.enabled or not map or not map:FindFirstChild(Nongkrong.FOLDER) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Mancing"
	for index in Mancing.spots do
		local stand = Props.part({
			Name = "Spot" .. index,
			Size = Vector3.one,
			Position = spotPosition(index),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
		})
		local prompt = Props.prompt(stand, "Kolam", "Mancing")
		prompt.MaxActivationDistance = 9
		prompt:SetAttribute("Objek", "prompt_kolam")
		prompt:SetAttribute("Aksi", "prompt_mancing")
		prompt:SetAttribute("Buka", true)
		CollectionService:AddTag(prompt, "LapakPrompt") -- client UI/Lapak translates it
		prompt.Triggered:Connect(function(player)
			if RateLimit.allow(player, "Mancing", 2) then
				MancingService.cast(player, index, os.clock())
			end
		end)
		stand.Parent = folder
	end
	folder.Parent = Workspace
	Remotes.Mancing_Cast.OnServerEvent:Connect(function(player)
		local session = sessions[player]
		if session and RateLimit.allow(player, "Mancing", 2) then
			MancingService.cast(player, session.spot, os.clock())
		end
	end)
	Remotes.Mancing_Pull.OnServerEvent:Connect(function(player)
		if RateLimit.allow(player, "Mancing_Pull", 4) then
			MancingService.pull(player, os.clock())
		end
	end)
	Remotes.Mancing_Stop.OnServerEvent:Connect(function(player)
		MancingService.stop(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		MancingService.stop(player)
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			MancingService.tick(os.clock())
		end
	end)
end

return MancingService
