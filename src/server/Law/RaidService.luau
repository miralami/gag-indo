-- RaidService: per-player raid state machine (GDD §5.3, TECH.md §6).
--   idle -> incoming (cutscene, then the police walk until they are near the plot) -> choosing (20 s) -> resolving -> cooldown
-- A player who leaves mid-raid is fined in PlayerData's beforeRelease hook.
--
-- Sus is owned by SusService, so this module receives a tiny API via bindSus() in Main
-- (that keeps SusService -> RaidService a one-way dependency).

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Law = require(Shared.Config.Law)
local RaidCutscene = require(Shared.Config.RaidCutscene)
local Tenaga = require(Shared.Config.Tenaga)

-- The client plays the raid cutscene during "incoming"; choosing starts when it ends so the
-- 20 s choice window is never eaten by the cutscene. Floor of 3 s keeps the old minimum.
local INCOMING_SECONDS = math.max(3, RaidCutscene.totalDuration())
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local Notify = require(script.Parent.Parent.Net.Notify)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local RankService = require(script.Parent.Parent.Progression.RankService)
local FarmService = require(script.Parent.Parent.Farm.FarmService)
local PlotService = require(script.Parent.Parent.Farm.PlotService)
local Village = require(script.Parent.Parent.World.Village)
local Analytics = require(script.Parent.Parent.Analytics.Analytics)
local BadgeService = require(script.Parent.Parent.Progression.BadgeService)
local CutsceneHooks = require(script.Parent.Parent.Npc.CutsceneHooks)
local StreamingHints = require(script.Parent.Parent.World.StreamingHints)

local STEP_OUT = 34 -- studs the officers walk out of the station before they turn to the farm

local RaidService = {}
RaidService.INCOMING_SECONDS = INCOMING_SECONDS

-- Seconds from the start of a raid until the choice opens: the officers set off when their close-up ends, and the
-- choice waits until they are near the plot, so the 20 s never runs out while they are still on the road.
function RaidService.choiceDelay(distance: number): number
	local walk = math.max(0, distance - Law.policeNear) / Law.policeSpeed
	return math.max(INCOMING_SECONDS, RaidCutscene.endOf("zoom3") + walk)
end

local function policeDistance(target: Vector3): number
	local officer = Village.police and Village.police[1]
	if not officer then
		return 0
	end
	local from = officer:getPosition()
	return math.sqrt((from.X - target.X) ^ 2 + (from.Z - target.Z) ^ 2)
end

type Raid = {
	state: string, -- incoming | choosing | resolving | jail
	isViral: boolean,
	fine: number,
	amplop: number,
	deadline: number,
	jailUntil: number?,
	returnCFrame: CFrame?,
	respawn: RBXScriptConnection?,
	token: number,
}

local raids: { [Player]: Raid } = {}
local nextToken = 0

local susApi: { set: (Player, number) -> (), add: (Player, number, string?) -> () }? = nil

function RaidService.bindSus(api)
	susApi = api
end

-- A damaged or old save may lack these tables; never index through nil.
local function ensureTables(data)
	if type(data.cooldowns) ~= "table" then
		data.cooldowns = {}
	end
	if type(data.stats) ~= "table" then
		data.stats = {}
	end
end

local function isActive(raid: Raid?): boolean
	return raid ~= nil and (raid.state == "incoming" or raid.state == "choosing" or raid.state == "resolving")
end

-- Assigning a literal directly to the field would narrow its type to that one value for the
-- rest of the function; going through a `string` parameter keeps it a plain string.
local function setState(raid: Raid, state: string)
	raid.state = state
end

-- `raid.state == "incoming"` narrows the field for the rest of the scope, which then breaks
-- later comparisons; asking through a function keeps each check independent.
local function isState(raid: Raid, state: string): boolean
	return raid.state == state
end

function RaidService.isBusy(player: Player): boolean
	local raid = raids[player]
	return isActive(raid) or (raid ~= nil and raid.state == "jail")
end

function RaidService.getState(player: Player): string
	local raid = raids[player]
	return if raid then raid.state else "idle"
end

function RaidService.isViral(player: Player): boolean
	local raid = raids[player]
	return raid ~= nil and raid.isViral
end

local function computeAmounts(data): (number, number)
	local cash = data.cash or 0
	local fine = math.clamp(math.floor(cash * Law.finePercent), Law.fineMin, Law.fineMax)
	local amplop = math.clamp(math.floor(cash * Law.amplopPercent), 1, Law.amplopMax)
	return fine, amplop
end

local function policeGoTo(position: Vector3, line: string?)
	local police = Village.police
	for i, npc in police do
		task.spawn(function()
			if line and i == 1 then
				npc:say(line, 4)
			end
			local goal = position + Vector3.new((i - 1) * 4 - 2, 0, 3)
			-- off the porch first, into the street before the camera: the farms lie behind the station
			local home = npc.homeCFrame
			if npc.stands and (npc:getPosition() - home.Position).Magnitude < 3 then
				local street = home.Position + home.LookVector * STEP_OUT
				if not npc:walkTo(street, Law.policeSpeed, npc:heightAt(street)) then
					return -- called off, or sent elsewhere
				end
			end
			npc:walkTo(goal, Law.policeSpeed, if npc.stands then npc:heightAt(goal) else nil)
		end)
	end
end

local function policeReturn()
	task.wait(1.5)
	for _, npc in Village.police do
		task.spawn(function()
			npc:walkTo(npc.homeCFrame.Position, 16, if npc.stands then npc.homeCFrame.Position.Y else nil)
			-- back at the post: face the way they stood, unless another raid already sent them off
			local model = npc.model
			if model and (model:GetPivot().Position - npc.homeCFrame.Position).Magnitude < 1 then
				model:PivotTo(npc.homeCFrame)
			end
		end)
	end
end

local function applyOutcomeMessages(player: Player, outcome: string, amount: number)
	if outcome == "denda" then
		Notify.send(player, "n_raid_fine", amount)
	elseif outcome == "amplop" then
		Notify.send(player, "n_raid_amplop_ok")
	elseif outcome == "amplop_fail" then
		Notify.send(player, "n_raid_amplop_fail", amount)
	elseif outcome == "jail" then
		Notify.send(player, "n_raid_jail", Law.jailSeconds)
	end
end

local function resetRaid(player: Player, raid: Raid, outcome: string)
	local data = PlayerData.get(player)
	local finalState = if outcome == "jail" then "jail" else "cooldown"
	setState(raid, finalState)
	player:SetAttribute("InRaid", false)
	if data then
		ensureTables(data)
		data.cooldowns.raidSafeUntil = os.time() + Law.raidCooldown
		data.stats.raids = (data.stats.raids or 0) + 1
		local penalty = if raid.isViral then Law.namaBaikViral else Law.namaBaikCaught
		RankService.addNamaBaik(player, penalty)
	end
	if susApi then
		susApi.set(player, Law.raidResetSus)
	end
	CutsceneHooks.emitRaid({
		kind = "raid",
		player = player,
		phase = finalState,
		isViral = raid.isViral,
		outcome = outcome,
	})
	Remotes.Raid_End:FireClient(player, outcome)
	Notify.send(player, "n_raid_over", Law.raidResetSus)
	if outcome ~= "jail" then
		raids[player] = nil
		task.spawn(policeReturn)
	end
end

function RaidService.releaseFromJail(player: Player): boolean
	local raid = raids[player]
	if not raid or not isState(raid, "jail") or not raid.jailUntil then
		return false
	end
	raid.jailUntil = nil
	if raid.respawn then
		raid.respawn:Disconnect()
		raid.respawn = nil
	end
	raids[player] = nil
	player:SetAttribute("InJail", false)
	local character = player.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = Tenaga.jalan
		end
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and raid.returnCFrame then
			root.CFrame = raid.returnCFrame + Vector3.new(0, 3, 0)
		end
	end
	Remotes.Jail_State:FireClient(player, 0)
	Notify.send(player, "jail_out")
	task.spawn(policeReturn)
	return true
end

local function sendToJail(player: Player, raid: Raid)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	-- Always start the timer, even if the character is mid-respawn: otherwise the raid
	-- would stay in "jail" forever and block every later raid for this player.
	raid.jailUntil = os.time() + Law.jailSeconds
	setState(raid, "jail")
	player:SetAttribute("InJail", true)
	local function hold(body: Model)
		local bodyRoot = body:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not bodyRoot then
			return
		end
		bodyRoot.CFrame = CFrame.new(Village.getPosition("ronda") + Vector3.new(0, 2, 0))
		local humanoid = body:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = 0
		end
	end
	if character and root then
		raid.returnCFrame = root.CFrame
		hold(character)
	end
	-- A reset respawns at the plot (FarmService, after 0.2 s); put the prisoner back (BUG-046).
	if player.CharacterAdded then
		raid.respawn = player.CharacterAdded:Connect(function(body)
			task.delay(0.5, function()
				if raid.jailUntil ~= nil then
					hold(body)
				end
			end)
		end)
	end
	Remotes.Jail_State:FireClient(player, Law.jailSeconds)

	task.spawn(function()
		while raid.jailUntil ~= nil and player.Parent == Players do
			local remaining = raid.jailUntil - os.time()
			Remotes.Jail_State:FireClient(player, math.max(0, remaining))
			if remaining <= 0 then
				RaidService.releaseFromJail(player)
				return
			end
			task.wait(1)
		end
	end)
end

local function resolveChoice(player: Player, choice: string, timedOut: boolean?)
	local raid = raids[player]
	local data = PlayerData.get(player)
	if not raid or not data or raid.state ~= "choosing" then
		return
	end
	if choice == "amplop" and raid.isViral then
		Notify.send(player, "n_viral_case")
		return
	end
	setState(raid, "resolving")
	raid.jailUntil = nil

	if timedOut then
		Notify.send(player, "raid_timeout")
	end

	if choice == "amplop" then
		local cost = raid.amplop
		if data.cash < cost then
			if data.cash > 0 then
				EconomyService.trySpend(player, data.cash, { sku = "raid_amplop" })
			end
			applyOutcomeMessages(player, "jail", 0)
			sendToJail(player, raid)
			resetRaid(player, raid, "jail")
			return
		end
		EconomyService.trySpend(player, cost, { sku = "raid_amplop" })
		if math.random() < Law.amplopSuccess then
			applyOutcomeMessages(player, "amplop", cost)
			resetRaid(player, raid, "amplop")
		else
			local penalty = math.floor(raid.fine * Law.amplopFailMultiplier)
			if data.cash >= penalty then
				EconomyService.trySpend(player, penalty, { sku = "raid_denda" })
				applyOutcomeMessages(player, "amplop_fail", penalty)
				resetRaid(player, raid, "amplop_fail")
			else
				if data.cash > 0 then
					EconomyService.trySpend(player, data.cash, { sku = "raid_denda" })
				end
				applyOutcomeMessages(player, "jail", 0)
				sendToJail(player, raid)
				resetRaid(player, raid, "jail")
			end
		end
		return
	end

	-- Pay the fine, or go to the guard post when there isn't enough cash.
	if data.cash >= raid.fine then
		EconomyService.trySpend(player, raid.fine, { sku = "raid_denda" })
		applyOutcomeMessages(player, "denda", raid.fine)
		resetRaid(player, raid, "denda")
	else
		if data.cash > 0 then
			EconomyService.trySpend(player, data.cash, { sku = "raid_denda" })
		end
		applyOutcomeMessages(player, "jail", 0)
		sendToJail(player, raid)
		resetRaid(player, raid, "jail")
	end
end

function RaidService.start(player: Player, isViral: boolean)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local existing = raids[player]
	if isActive(existing) or (existing and existing.state == "jail") then
		return
	end
	ensureTables(data)
	local skipCooldown = isViral or (data.sus or 0) >= Law.susMax
	if not skipCooldown and os.time() < (data.cooldowns.raidSafeUntil or 0) then
		return
	end

	local fine, amplop = computeAmounts(data)
	nextToken += 1
	local raid: Raid = {
		state = "incoming",
		isViral = isViral,
		fine = fine,
		amplop = amplop,
		deadline = 0,
		jailUntil = nil,
		returnCFrame = nil,
		token = nextToken,
	}
	raids[player] = raid
	player:SetAttribute("InRaid", true)
	Analytics.track(player, "raid_started", if isViral then 2 else 1, { if isViral then "viral" else "normal" })

	-- Confiscate hot produce before the player can sell it.
	local hot = FarmService.confiscateHotTiles(player) + EconomyService.removeHotHarvest(player)
	if hot > 0 then
		Notify.send(player, "n_confiscated", hot)
	end

	-- The cutscene frames the Pak RT and police spots far from the plot; with streaming on, ask for
	-- those regions first so the shots are not bare ground (STREAMING_AUDIT.md).
	StreamingHints.streamAround(player, { RaidCutscene.focusAnchors.kades, RaidCutscene.focusAnchors.police_chief })
	local plot = PlotService.getPlotOf(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local target = if plot then plot.spawnCFrame.Position elseif root then root.Position else Vector3.new(0, 0, 0)
	local choiceDelay = RaidService.choiceDelay(policeDistance(target) + STEP_OUT)
	Remotes.Raid_Start:FireClient(player, {
		phase = "incoming",
		walking = choiceDelay > INCOMING_SECONDS + 0.5, -- the client gives the screen back until they are near
		isViral = isViral,
		fine = fine,
		amplop = amplop,
	})
	CutsceneHooks.emitRaid({ kind = "raid", player = player, phase = "incoming", isViral = isViral })
	if isViral then -- the raid itself announces the rest (client UI/RaidOverlay)
		Notify.send(player, "n_viral")
	end
	BadgeService.award(player, "first_raid")

	-- The officers leave when their own close-up is over; sent off at once, the camera showed an empty porch.
	task.delay(RaidCutscene.endOf("zoom3"), function()
		if raids[player] == raid and isActive(raid) then
			policeGoTo(target, if isViral then "VIRAL! Buka, Pak!" else "Operasi! Buka ladangnya!")
		end
	end)

	-- Look where the officers really are: their walk runs slower than its speed on a busy server. The cap covers
	-- officers who were called away to someone else's raid.
	local latest = os.clock() + choiceDelay * 1.6
	local function openChoice()
		local current = raids[player]
		if current ~= raid or not isState(raid, "incoming") then
			return
		end
		if policeDistance(target) > Law.policeNear and os.clock() < latest then
			task.delay(0.25, openChoice)
			return
		end
		setState(raid, "choosing")
		raid.deadline = os.time() + Law.raidChoiceTimeout
		Remotes.Raid_Start:FireClient(player, {
			phase = "choosing",
			isViral = isViral,
			fine = fine,
			amplop = amplop,
			timeout = Law.raidChoiceTimeout,
		})
		CutsceneHooks.emitRaid({ kind = "raid", player = player, phase = "choosing", isViral = isViral })

		task.delay(Law.raidChoiceTimeout, function()
			local still = raids[player]
			if still == raid and isState(raid, "choosing") then
				resolveChoice(player, "denda", true)
			end
		end)
	end
	task.delay(INCOMING_SECONDS, openChoice)
end

local function onChoose(player: Player, choice: any)
	if not RateLimit.allow(player, "Raid_Choose", 2) then
		return
	end
	if not PlayerData.get(player) then
		return
	end
	if choice ~= "denda" and choice ~= "amplop" then
		return
	end
	local raid = raids[player]
	if not raid or not isState(raid, "choosing") then
		return
	end
	resolveChoice(player, choice)
end

-- Runs inside PlayerData.beforeRelease: MUST NOT yield.
function RaidService.resolveOnLeave(player: Player, data)
	local raid = raids[player]
	if not raid then
		return
	end
	if isActive(raid) then
		local fine = raid.fine
		data.cash = math.max(0, (data.cash or 0) - fine)
		ensureTables(data)
		data.cooldowns.raidSafeUntil = os.time() + Law.raidCooldown
		data.stats.raids = (data.stats.raids or 0) + 1
		local penalty = if raid.isViral then Law.namaBaikViral else Law.namaBaikCaught
		data.namaBaik = math.clamp((data.namaBaik or Law.namaBaikStart) + penalty, 0, Law.namaBaikMax)
	end
	raids[player] = nil
end

function RaidService.init()
	Remotes.Raid_Choose.OnServerEvent:Connect(onChoose)
	PlayerData.onBeforeRelease(RaidService.resolveOnLeave)
end

return RaidService
