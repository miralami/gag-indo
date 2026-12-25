--!strict
-- Buruh tani (v2 PLAN §3.4). A hired NPC harvests ready crops straight into the gudang
-- while you are online, and takes a wage per item. He stops when the gudang is full or the
-- cash runs out.
--
-- Values are starting points for the balance sheet.

local Worker = {}

Worker.hireCost = 150 -- paid up front for one shift
Worker.hireSeconds = 300 -- five minutes
Worker.wagePerItem = 2 -- deducted per harvested item
Worker.intervalSeconds = 20 -- between passes
Worker.maxItemsPerPass = 5

-- One farm hand per job, each hired for his own shift. `key` is where the end of the shift lives in `data.worker`.
--   panen   ripe crops to the gudang     tanam   seeds from the bag into empty slots     angkut   sack to the gudang
--   bajak   hoes tired ground, a whole ridge at a time, paid per slot (Config/Tanah)
-- They bridge the time between doing it by hand and owning the machine for it (Config/Mesin).
Worker.jobOrder = { "panen", "bajak", "tanam", "angkut" }
Worker.jobs = {
	panen = { key = "hiredUntil", items = Worker.maxItemsPerPass },
	bajak = { key = "bajakUntil", items = 6, rank = "petani" },
	tanam = { key = "tanamUntil", items = 5, rank = "petani" },
	angkut = { key = "angkutUntil", items = 10, rank = "petani" },
} :: { [string]: { key: string, items: number, rank: string? } }

return Worker
