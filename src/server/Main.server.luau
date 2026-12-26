-- Server bootstrap. Starts services in a fixed order (TECH.md §3).
-- Requiring a module must not yield; all work happens in start().

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
require(Shared.Remotes) -- creates the RemoteEvents before any client asks for them

local PlayerData = require(script.Parent.Data.PlayerData)
local LiveConfig = require(script.Parent.Live.LiveConfig)
local SeasonService = require(script.Parent.Season.SeasonService)
local AdminService = require(script.Parent.Live.AdminService)
local State = require(script.Parent.Net.State)
local RemoteGuards = require(script.Parent.Net.RemoteGuards)
local Village = require(script.Parent.World.Village)
local PlotService = require(script.Parent.Farm.PlotService)
local RankService = require(script.Parent.Progression.RankService)
local EconomyService = require(script.Parent.Economy.EconomyService)
local MarketService = require(script.Parent.Economy.MarketService)
local ShopService = require(script.Parent.Economy.ShopService)
local ToolService = require(script.Parent.Farm.ToolService)
local StorageService = require(script.Parent.Farm.StorageService)
local WorkerService = require(script.Parent.Farm.WorkerService)
local PesananService = require(script.Parent.Economy.PesananService)
local LapakService = require(script.Parent.Economy.LapakService)
local MakanService = require(script.Parent.World.MakanService)
local UkuranService = require(script.Parent.World.UkuranService)
local LombaService = require(script.Parent.World.LombaService)
local MancingService = require(script.Parent.World.MancingService)
local MesinService = require(script.Parent.Farm.MesinService)
local MesinVisual = require(script.Parent.World.MesinVisual)
local KebunService = require(script.Parent.Farm.KebunService)
local LahanService = require(script.Parent.Farm.LahanService)
local JemuranService = require(script.Parent.Farm.JemuranService)
local FarmService = require(script.Parent.Farm.FarmService)
local TenagaService = require(script.Parent.Farm.TenagaService)
local SyukuranService = require(script.Parent.Progression.SyukuranService)
local SusService = require(script.Parent.Law.SusService)
local CheatService = require(script.Parent.Law.CheatService)
local EvidenceService = require(script.Parent.Law.EvidenceService)
local RaidService = require(script.Parent.Law.RaidService)
local PatroliService = require(script.Parent.Law.PatroliService)
local BribeService = require(script.Parent.Law.BribeService)
local NeighborService = require(script.Parent.Progression.NeighborService)
local OnboardingService = require(script.Parent.Progression.OnboardingService)
local PembukaanService = require(script.Parent.Progression.PembukaanService)
local FirstSession = require(script.Parent.Progression.FirstSession)
local QuestService = require(script.Parent.Progression.QuestService)
local DebtService = require(script.Parent.Economy.DebtService)
local DebtCollector = require(script.Parent.Economy.DebtCollector)
local NpcFactory = require(script.Parent.World.NpcFactory)
local WarungService = require(script.Parent.World.WarungService)
local MotorService = require(script.Parent.Vehicle.MotorService)
local FootballService = require(script.Parent.World.FootballService)
local AngkotService = require(script.Parent.World.AngkotService)
local BengkelService = require(script.Parent.World.BengkelService)
local GarasiService = require(script.Parent.Vehicle.GarasiService)
local NongkrongService = require(script.Parent.World.NongkrongService)
local DudukService = require(script.Parent.World.DudukService)
local KebunDunia = require(script.Parent.World.KebunDunia)
local KentonganService = require(script.Parent.World.KentonganService)
local CabaiEvent = require(script.Parent.Events.CabaiEvent)
local Passes = require(script.Parent.Monetization.Passes)
local Receipts = require(script.Parent.Monetization.Receipts)
local Items = require(script.Parent.Monetization.Items)
local Cosmetics = require(script.Parent.Monetization.Cosmetics)
local LeaderboardService = require(script.Parent.Social.LeaderboardService)

-- World first: plots are added to the folder Village creates.
LiveConfig.start() -- attributes + admin state exist before any service reads them
SeasonService.start() -- growth multipliers for the current season/anomaly
Village.build()
PlotService.build()

-- RaidService must not require SusService (SusService already requires RaidService),
-- so the reset is injected once here.
RaidService.bindSus({
	set = SusService.setSus,
	add = SusService.add,
})

-- Raids resolve as a fine when a player leaves, before the profile is released.
RaidService.init()

-- Pinjol guardrails: no borrowing during a raid, and a visible collector at the plot.
DebtService.bindRaid({
	isBusy = function(player)
		return RaidService.isBusy(player)
	end,
})
DebtCollector.bindBody(NpcFactory.villager)
DebtService.bindCollector({
	summon = function(player)
		DebtCollector.summon(player)
	end,
	dismiss = function(player)
		DebtCollector.dismiss(player)
	end,
})

-- Nobody runs in the middle of a raid.
TenagaService.bindRaid({
	isBusy = function(player)
		return RaidService.isBusy(player)
	end,
})

MarketService.start() -- price board before anyone can sell
EconomyService.start()
ShopService.start() -- shelves must exist before State's first snapshot
ToolService.start()
StorageService.start()
FarmService.start()
WorkerService.start()
UkuranService.start() -- the size of players (Config/Ukuran)
LapakService.start() -- off unless Config/Lapak says so (beyond MVP)
MakanService.start() -- off unless Config/Makanan says so (beyond MVP)
LombaService.start() -- off unless Config/Lomba says so (beyond MVP)
MancingService.start() -- off unless Config/Mancing says so (beyond MVP)
PesananService.start() -- off unless Config/Pesanan says so (beyond MVP)
MesinVisual.start() -- before the machines, which tell it what stands where
MesinService.start() -- off unless Config/Mesin says so (beyond MVP)
KebunDunia.start() -- with KebunService: what a player owns, seen in the world
KebunService.start() -- off unless Config/Kebun says so
LahanService.start() -- off unless Config/Lahan says so (beyond MVP)
JemuranService.start() -- off unless Config/Jemuran says so (beyond MVP)
TenagaService.start() -- off unless Config/Tenaga says so (beyond MVP)
RankService.start()
SyukuranService.start() -- off unless Config/Game says so
SusService.start()
CheatService.start()
EvidenceService.start()
BribeService.start()
PatroliService.start() -- off unless Config/Patroli says so (beyond MVP)
NeighborService.start()
OnboardingService.start()
PembukaanService.start()
FirstSession.start()
QuestService.start()
DebtService.start()
WarungService.start()
CabaiEvent.start()
MotorService.start() -- off unless Config/Motor says so
AngkotService.start() -- off unless Config/Angkot says so (beyond MVP)
FootballService.start()
BengkelService.start()
GarasiService.start() -- off unless Config/Garasi says so (beyond MVP); after the workshop, the stalls and the bikes
NongkrongService.start() -- before the seats, which look for its models
DudukService.start()
KentonganService.start()
RemoteGuards.start()
State.start()
AdminService.start()
require(script.Parent.Testing.Harness).start() -- Studio-only playtest hooks (docs/testing/HARNESS.md)
Passes.start()
Receipts.start()
Items.start()
Cosmetics.start()
LeaderboardService.start()
PlayerData.start() -- last: loads profiles, which fires onLoaded callbacks registered above

-- Shipping sky/ground look default
pcall(require, script.Parent.World.ShippingLookR7)

print("[JuraganDesa] server started")
