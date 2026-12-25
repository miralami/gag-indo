--!strict
-- WarungService: the warung is the village hangout (GDD §8). Nongkrong shows a random
-- rumor; the VIP Warung pass gets a VIP line. The gossip is pure flavor; the menu
-- that comes with it belongs to LapakService.

local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local LapakService = require(script.Parent.Parent.Economy.LapakService)
local Village = require(script.Parent.Village)

local WarungService = {}

local RUMORS = {
	"warung_rumor_1",
	"warung_rumor_2",
	"warung_rumor_3",
	"warung_rumor_4",
}

local function onWarung(player: Player)
	if not RateLimit.allow(player, "Warung", 1, 1) then
		return
	end
	local key = if player:GetAttribute("Pass_VIPWarung") then "warung_vip" else RUMORS[math.random(#RUMORS)]
	Notify.send(player, key)
	LapakService.show(player, "warung") -- the menu (Config/Lapak); nothing happens while it is off
end

function WarungService.start()
	Village.onWarung(onWarung)
	LapakService.place("warung", Village.getPosition("warung"))
end

return WarungService
