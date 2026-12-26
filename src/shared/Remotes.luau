-- Single list of every RemoteEvent (TECH.md §5).
-- The server creates them; clients wait for them (bounded).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	-- client -> server (requests only; the server decides)
	"Farm_SelectSeed", -- (cropId: string)
	"Farm_Complete", -- (score: number) -- minigame result 0..1
	"Farm_Auto", -- (tile: number, action: "plant"|"harvest", cropId: string?)
	"Shop_BuySeed", -- (cropId: string, amount: number)
	"Storage_Deposit", -- () -- move clean produce from the sack to the gudang
	"Storage_Withdraw", -- () -- move everything back to the sack
	"Tool_Buy", -- (lineId: string) -- buy the next tier of one tool
	"Mesin_Buy", -- (lineId: string) -- buy the next machine of one line (Config/Mesin)
	"Pesanan_Send", -- (orderId: number) -- send goods on an order (Config/Pesanan)
	"Pesanan_Reject", -- (orderId: number) -- take an untouched order off the board
	"Lapak_Act", -- (stallId: string, rowId: string) -- press a row of a stall's panel (Config/Lapak)
	"Kebun_Plan", -- (bed: number, cropId: string) -- what grows on a bed; "" for any seed (Config/Kebun)
	"Kebun_Buy", -- ("slot"|"tanah"|"bibit") -- the next piece of land, or the seeds the beds lack, from the farm's page
	"Tas_Act", -- (action: "simpan"|"ambil"|"kunci"|"pegang", from: "karung"|"gudang", key: string) -- one stack of the bag
	"Lomba_Act", -- (action: "tekan"|"keluar", stamp: number?) -- a press in a lobby game (Config/Lomba), or give up
	"Angkot_Ride", -- (car: number) -- get on that angkot (Config/Angkot); 0 to get off
	"Tenaga_Lari", -- (on: boolean) -- start or stop running (Config/Tenaga)
	"Mancing_Cast", -- () -- cast again from the same spot (Config/Mancing)
	"Mancing_Pull", -- () -- the float went under
	"Mancing_Stop", -- () -- put the rod away
	"Mesin_Toggle", -- (lineId: string) -- switch an automatic machine on or off
	"Worker_Hire", -- (job: "panen"|"tanam"|"angkut"?) -- hire a buruh tani for one shift (Config/Worker)
	"Market_Sell", -- (cropId: "all", channel: "pasar"|"gelap")
	"Cheat_Apply", -- (cheatId: string, tile: number?, targetUserId: number?)
	"Bribe_RT", -- ()
	"Raid_Choose", -- ("denda"|"amplop")
	"Evidence_Record", -- (eventId: string)
	"Evidence_Report", -- (tokenId: string)
	"Item_Use", -- ("amplopPremium"|"jaminanKilat")
	"Cosmetic_Buy", -- (itemId: string)
	"Cosmetic_Equip", -- (itemId: string) -- put on, or take off when worn
	"Cosmetic_Look", -- ("asli"|"desa") -- own Roblox character, or the clothes of the game over it
	"Pembukaan_Done", -- () -- the opening film was seen or skipped
	"Water_Neighbor", -- (targetUserId: number) -- gotong royong, +Nama Baik
	"State_Request", -- () -- ask for a fresh snapshot (join, respawn, hot reload)
	"Admin_Command", -- ({ action: string, value: any }) -- allowlisted users only
	"Harness_Command", -- ({ action: string, value: any }) -- Studio playtest driver only (MASTER_PLAN 0.3)

	-- server -> client
	"Notify", -- (key: string, params: {any}?)
	"Minigame_Start", -- (action, tile, cropId)
	"Minigame_Cancel", -- (tile: number)
	"Evidence_Offer", -- (eventId, cheaterName, cheatId, expiresAt)
	"Evidence_Token", -- (tokenId, cheatId, expiresAt)
	"Evidence_Remove", -- (tokenId)
	"Debt_Borrow", -- (amount: number)
	"Debt_Repay", -- (amount: number?)
	"Quest_ClaimDaily", -- () -- claim login streak reward
	"Quest_ClaimTask", -- (taskId: string) -- claim finished daily task
	"Leaderboard_Data", -- (boards: table) -- server -> client: top lists
	"Lapak_Show", -- (view: table) -- open or refresh a stall's panel
	"Mancing_State", -- (phase: "wait"|"bite"|"idle"|"off", detail: any?)
	"Raid_Start", -- (payload: table)
	"Raid_End", -- (outcome: string)
	"Jail_State", -- (secondsLeft: number)
	"State_Snapshot", -- ({ version, sections }) -- full structured state on join
	"State_Patch", -- ({ [section]: value }) -- changed sections only
	"Admin_Result", -- ({ ok, message?, data? })
	"Harness_Result", -- ({ ok, message?, data? }) -- server -> client: playtest harness reply
}

local Remotes: { [string]: RemoteEvent } = {}

if RunService:IsServer() then
	if ReplicatedStorage:FindFirstChild("Remotes") then
		-- Studio hot-reload: reuse the folder so re-running the bootstrap never leaves
		-- duplicate remotes behind (clients would bind to the wrong instance).
		ReplicatedStorage.Remotes:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		Remotes[name] = remote
	end
	folder.Parent = ReplicatedStorage
else
	local folder = ReplicatedStorage:WaitForChild("Remotes", 30)
	assert(folder, "[Remotes] Remotes folder never replicated")
	for _, name in NAMES do
		local remote = folder:WaitForChild(name, 10)
		assert(remote, "[Remotes] missing remote " .. name)
		Remotes[name] = remote :: RemoteEvent
	end
end

return Remotes
