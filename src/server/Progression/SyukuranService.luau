--!strict
-- SyukuranService: from Juragan on, a new rank starts with a feast at Pak RT's, paid with cash of the game (Config/Game,
-- `syukuran`). RankService says which rank is due; this puts a second prompt beside Pak RT's and takes the money.

local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared.Config.Game)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local Props = require(script.Parent.Parent.World.Props)
local Village = require(script.Parent.Parent.World.Village)
local RankService = require(script.Parent.RankService)

local SyukuranService = {}

-- True: paid, and the rank is the player's. The rank changes in the same breath, so a second press finds nothing due.
function SyukuranService.pay(player: Player): boolean
	if not RateLimit.allow(player, "Syukuran", 1) then
		return false
	end
	local data = PlayerData.get(player)
	if not data then
		return false
	end
	if not EconomyService.near(player, Village.getPosition("pakrt"), GameConfig.npcDistance) then
		Notify.send(player, "n_too_far")
		return false
	end
	local rank = RankService.due(data)
	if not rank then
		Notify.send(player, "n_syukuran_none")
		return false
	end
	if not EconomyService.trySpend(player, GameConfig.syukuranCost(rank), { sku = "syukuran_" .. rank }) then
		return false
	end
	RankService.promote(player, rank)
	RankService.refresh(player) -- the next one may be due already
	if Village.pakrt then
		Village.pakrt:say("Alhamdulillah. Nasi kotaknya mana?", 4)
	end
	return true
end

function SyukuranService.start()
	local beside = Village.prompts.pakrt
	if not GameConfig.syukuran.enabled or not beside or not beside.Parent then
		return
	end
	local prompt = Props.prompt(beside.Parent, "Pak RT", "Syukuran naik pangkat")
	prompt.Name = "Syukuran"
	prompt.MaxActivationDistance = beside.MaxActivationDistance
	-- its own key and its own place on the screen: the cigarette money stays where it was
	prompt.KeyboardKeyCode = Enum.KeyCode.R
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonL1
	prompt.UIOffset = Vector2.new(0, -84)
	CollectionService:AddTag(prompt, "SyukuranPrompt") -- client/UI/Tiles translates it and hides it until a rank is due
	prompt.Triggered:Connect(function(player)
		SyukuranService.pay(player)
	end)
end

return SyukuranService
