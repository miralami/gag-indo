--!strict
-- LombaService: panjat pinang and balap karung (Config/Lomba). The server counts every press and hands out the prizes; how a player
-- hangs on the pole or hops in the sack is drawn by the clients from three attributes (client/World/Lomba).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Lapak = require(Shared.Config.Lapak)
local Lomba = require(Shared.Config.Lomba)
local Inventory = require(Shared.Inventory)
local Nongkrong = require(Shared.Nongkrong)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local RaidService = require(script.Parent.Parent.Law.RaidService)
local Notify = require(script.Parent.Parent.Net.Notify)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local State = require(script.Parent.Parent.Net.State)
local Props = require(script.Parent.Props)

local LombaService = {}

local GAME, DONE, FELL = "Lomba", "LombaMaju", "LombaJatuh"
local SACK = "KarungBalap"

type Run = {
	game: string,
	lane: number,
	progress: number,
	startAt: number,
	lastPress: number,
	stunUntil: number,
	over: number?,
}
local runs: { [Player]: Run } = {}
local raceAt: number? = nil -- when the next race starts, while players gather
local places = 0 -- how many have finished the race that is on

local function prizeOf(data: any, game: Lomba.Game, share: number): number
	return math.floor(game.prize * share * Lapak.byRank("ikan", data.rank) + 0.5)
end

local function others(player: Player, name: string): number
	local count = 0
	for other, run in runs do
		if other ~= player and run.game == name and not run.over then
			count += 1
		end
	end
	return count
end

local function wearSack(player: Player, on: boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local old = character and character:FindFirstChild(SACK)
	if old then
		old:Destroy()
	end
	local set = ServerStorage:FindFirstChild("VillageSet")
	local model = set and set:FindFirstChild("karung_muat")
	local mesh = model and model:FindFirstChildWhichIsA("BasePart")
	if not on or not character or not root or not mesh then
		return
	end
	local sack = mesh:Clone()
	sack.Name = SACK
	sack.Size = Vector3.new(2.5, 2.6, 2.3)
	sack.Anchored = false
	sack.CanCollide, sack.CanQuery, sack.CanTouch, sack.Massless = false, false, false, true
	sack.CFrame = root.CFrame * CFrame.new(0, -1.5, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, sack
	weld.Parent = sack
	sack.Parent = character
end

function LombaService.leave(player: Player)
	local run = runs[player]
	if not run then
		return
	end
	runs[player] = nil
	wearSack(player, false)
	for _, name in { GAME, DONE, FELL } do
		player:SetAttribute(name, nil)
	end
end

function LombaService.join(player: Player, name: string, now: number): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if
		runs[player]
		or not Lomba.games[name]
		or not humanoid
		or humanoid.Health <= 0
		or humanoid.SeatPart
		or player:GetAttribute("Angkot")
		or RaidService.isBusy(player)
	then
		return false
	end
	local run: Run = { game = name, lane = 1, progress = 0, startAt = now, lastPress = 0, stunUntil = 0, over = nil }
	if name == "balap" then
		local taken = {}
		for _, other in runs do
			if other.game == "balap" then
				if other.startAt <= now then
					Notify.send(player, "n_balap_busy")
					return false
				end
				taken[other.lane] = true
			end
		end
		local lane = nil
		for index = 1, Lomba.track.lanes do
			if not taken[index] then
				lane = index
				break
			end
		end
		if not lane then
			Notify.send(player, "n_balap_busy")
			return false
		end
		if not raceAt or raceAt <= now then
			raceAt, places = now + Lomba.gather, 0
		end
		run.lane, run.startAt = lane, raceAt :: number
		Notify.send(player, "n_balap_join", math.ceil(run.startAt - now))
	else
		Notify.send(player, "n_panjat_join")
	end
	runs[player] = run
	wearSack(player, name == "balap")
	player:SetAttribute(DONE, 0)
	player:SetAttribute("LombaMulai", run.startAt)
	player:SetAttribute(GAME, name .. ":" .. run.lane)
	return true
end

local function win(player: Player, run: Run, now: number, rng: (() -> number)?)
	run.over = now
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local game = Lomba.games[run.game]
	if run.game == "panjat" then
		local gift = Lomba.gift((rng or math.random)())
		local prize = prizeOf(data, game, 1)
		Inventory.add(data, gift, 1)
		EconomyService.addCash(player, prize, true, { sku = "lomba_panjat" })
		State.touch(player, "items")
		Notify.send(player, "n_panjat_win", "@" .. gift, prize)
		Notify.broadcast("n_panjat_news", player.DisplayName, "@" .. gift)
	else
		places += 1
		local prize = prizeOf(data, game, Lomba.shares[places] or Lomba.shares[#Lomba.shares])
		EconomyService.addCash(player, prize, true, { sku = "lomba_balap" })
		Notify.send(player, "n_balap_win", places, string.format("%.1f", now - run.startAt), prize)
	end
end

-- One press. `stamp` is the server's clock as the player's own screen showed it; one that is too far off counts as now.
function LombaService.press(player: Player, stamp: any, now: number, rng: (() -> number)?): string?
	local run = runs[player]
	if not run or run.over or now < run.startAt or now < run.stunUntil or now - run.lastPress < Lomba.pause then
		return nil
	end
	run.lastPress = now
	local at = if type(stamp) == "number" and math.abs(stamp - now) <= Lomba.grace then stamp else now
	local game = Lomba.games[run.game]
	local width = Lomba.width(game, if run.game == "panjat" then others(player, "panjat") else 0)
	local verdict = Lomba.judge(Lomba.marker(game, run.progress / game.goal, at), width)
	if verdict == "miss" then
		run.progress = math.max(0, run.progress - game.slip)
		run.stunUntil = now + game.stun
		player:SetAttribute(FELL, now)
	else
		run.progress = math.min(game.goal, run.progress + (if verdict == "best" then game.best else game.step))
	end
	player:SetAttribute(DONE, run.progress)
	if run.progress >= game.goal then
		win(player, run, now, rng)
	end
	return verdict
end

function LombaService.tick(now: number)
	for player, run in table.clone(runs) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not player.Parent or not humanoid or humanoid.Health <= 0 or RaidService.isBusy(player) then
			LombaService.leave(player)
		elseif run.over then
			if now - run.over > 2.5 then
				LombaService.leave(player)
			end
		elseif now - run.startAt > Lomba.games[run.game].seconds then
			Notify.send(player, "n_lomba_late")
			LombaService.leave(player)
		end
	end
end

-- The places (the track itself is in the map: tools/studio/bengkel_build.luau, field) --------------------------------------------------------------------------------------------------------------

local function stand(folder: Instance, id: string, position: Vector3)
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
	local prompt = Props.prompt(part, id, "Ikut")
	prompt.MaxActivationDistance = 11
	prompt:SetAttribute("Objek", "prompt_lomba_" .. id)
	prompt:SetAttribute("Aksi", "prompt_lomba_join")
	prompt:SetAttribute("Buka", true)
	CollectionService:AddTag(prompt, "LapakPrompt")
	prompt.Triggered:Connect(function(player)
		if RateLimit.allow(player, "Lomba", 2) then
			LombaService.join(player, id, Workspace:GetServerTimeNow())
		end
	end)
end

function LombaService.start()
	local map = Workspace:FindFirstChild("JuraganMap")
	if not Lomba.enabled or not map or not map:FindFirstChild(Nongkrong.FOLDER) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Lomba"
	local track, pole = Lomba.track, Lomba.pole
	stand(folder, "panjat", Vector3.new(pole.x + 3.5, 3.5, pole.z - 3))
	local middle = track.z + track.lane * (track.lanes - 1) / 2
	stand(folder, "balap", Vector3.new(track.x + 3, 3.5, middle))
	folder.Parent = Workspace

	Remotes.Lomba_Act.OnServerEvent:Connect(function(player, action, stamp)
		if not RateLimit.allow(player, "Lomba_Act", 8) then
			return
		elseif action == "tekan" then
			LombaService.press(player, stamp, Workspace:GetServerTimeNow())
		elseif action == "keluar" then
			LombaService.leave(player)
		end
	end)
	Players.PlayerRemoving:Connect(LombaService.leave)
	task.spawn(function()
		while true do
			task.wait(0.5)
			LombaService.tick(Workspace:GetServerTimeNow())
		end
	end)
	print("[Lomba] panjat pinang and balap karung ready")
end

return LombaService
