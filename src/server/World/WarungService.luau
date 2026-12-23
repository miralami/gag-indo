--!strict
-- WarungService: the warung is the village hangout (GDD §8). Nongkrong shows a random
-- rumor; the VIP Warung pass gets a VIP line. Pure flavor: no cash, no Sus, no saves.

local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local Village = require(script.Parent.Village)

local WarungService = {}

-- Text: Strings.warung_rumor_1 and up. Add a line there, then its key here.
WarungService.RUMORS = {
	"warung_rumor_1",
	"warung_rumor_2",
	"warung_rumor_3",
	"warung_rumor_4",
	"warung_rumor_5",
	"warung_rumor_6",
	"warung_rumor_7",
	"warung_rumor_8",
	"warung_rumor_9",
	"warung_rumor_10",
	"warung_rumor_11",
	"warung_rumor_12",
}

local function onWarung(player: Player)
	if not RateLimit.allow(player, "Warung", 1, 1) then
		return
	end
	local key = if player:GetAttribute("Pass_VIPWarung")
		then "warung_vip"
		else WarungService.RUMORS[math.random(#WarungService.RUMORS)]
	Notify.send(player, key)
end

function WarungService.start()
	Village.onWarung(onWarung)
end

return WarungService
