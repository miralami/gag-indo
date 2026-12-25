--!nocheck
-- Tenaga (Config/Tenaga, server Farm/TenagaService) and the feast that opens a rank (Progression/SyukuranService).
return function(t, Env, Fakes)
	local expect = t.expect

	t:describe("Tenaga rules", function()
		local env, Tenaga
		t:beforeEach(function()
			env = Env.new()
			Tenaga = env:require("shared/Config/Tenaga")
		end)

		t:it("still works with 1 left, and locks only at 0", function()
			local state = { isi = 3, capek = false, saat = 0 }
			Tenaga.spend(state, 2)
			expect(state.isi):toBe(1)
			expect(state.capek):toBe(false)
			Tenaga.spend(state, 2) -- less left than it costs: done all the same
			expect(state.isi):toBe(0)
			expect(state.capek):toBe(true)
		end)

		t:it("is still locked at 49 and free at 50", function()
			local state = { isi = 0, capek = true, saat = 0 }
			Tenaga.eat(state, 500, 49)
			expect(state.capek):toBe(true)
			Tenaga.eat(state, 500, 1)
			expect(state.capek):toBe(false)
		end)

		t:it("fills in the promised time at every rank, and leaves a surplus alone", function()
			for _, max in Tenaga.maks do
				for place, seconds in Tenaga.pulih do
					local state = { isi = 0, capek = true, saat = 0 }
					Tenaga.rest(state, max, place, seconds)
					expect(math.abs(state.isi - max) < 1e-6):toBe(true)
				end
			end
			local state = { isi = 480, capek = false, saat = 0 }
			Tenaga.eat(state, 500, 250)
			expect(state.isi):toBe(500 + Tenaga.surplus)
			Tenaga.rest(state, 500, "diam", 600)
			expect(state.isi):toBe(500 + Tenaga.surplus)
		end)

		t:it("costs half for a perfect swing only", function()
			expect(Tenaga.cost("plant", 1)):toBe(1)
			expect(Tenaga.cost("plant", 0.5)):toBe(2)
			expect(Tenaga.cost("harvest", nil)):toBe(2)
		end)

		t:it("repairs whatever a save says", function()
			for _, bad in { "x", { isi = 0 / 0 }, { isi = "9" }, {} } do
				expect(Tenaga.repair(bad, "petani").isi):toBe(650)
			end
			expect(Tenaga.repair({ isi = 9999 }, "gurem").isi):toBe(600)
			expect(Tenaga.repair({ isi = 0, capek = false }, "gurem").capek):toBe(true)
			expect(Tenaga.repair({ isi = 80, capek = true }, "gurem").capek):toBe(false)
		end)

		t:it("knows every dish, and gives every rank its own maximum", function()
			local Makanan = env:require("shared/Config/Makanan")
			local Game = env:require("shared/Config/Game")
			for id in Makanan.list do
				expect((Tenaga.makanan[id] or 0) > 0):toBe(true)
			end
			for _, rank in Game.rankOrder do
				expect(Tenaga.maks[rank] ~= nil):toBe(true)
			end
		end)
	end)

	t:describe("TenagaService", function()
		local env, Tenaga, Service, notify, playerData, player, data, humanoid, root, busy

		local function setup()
			env = Env.new()
			busy = false
			playerData, notify = Fakes.playerData(), Fakes.notify()
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("shared/Remotes", Fakes.remotes(env))
			Tenaga = env:require("shared/Config/Tenaga")
			Service = env:require("server/Farm/TenagaService")
			Service.bindRaid({
				isBusy = function()
					return busy
				end,
			})
			player = Fakes.player(env)
			data = playerData.set(player, Fakes.newData(env))
			humanoid = { WalkSpeed = 16 }
			root = { Position = env.Vector3.new(0, 0, 0) }
			player.Character = {
				FindFirstChildOfClass = function()
					return humanoid
				end,
				FindFirstChild = function()
					return root
				end,
			}
		end
		t:beforeEach(setup)

		local function set(isi, capek)
			data.tenaga = { isi = isi, capek = capek == true, saat = 0 }
		end
		local function step(seconds, dx)
			env:advance(seconds)
			root.Position = env.Vector3.new(root.Position.X + (dx or 0), 0, 0)
			Service.step(player, seconds)
		end
		local function seat(tempat, lahan)
			return {
				GetAttribute = function(_, name)
					return if name == "Tempat" then tempat elseif name == "Lahan" then lahan else nil
				end,
			}
		end

		t:it("locks the field at 0 and says so", function()
			set(1)
			expect(Service.blocked(player)):toBe(false)
			Service.swing(player, "plant")
			expect(data.tenaga.isi):toBe(0)
			expect(player:GetAttribute("Capek")):toBe(true)
			expect(notify.keys(player)):toContain("n_capek")
			expect(Service.blocked(player)):toBe(true)
			set(49, true)
			expect(Service.blocked(player)):toBe(true)
			set(50, true)
			expect(Service.blocked(player)):toBe(false)
		end)

		t:it("does nothing when switched off", function()
			Tenaga.enabled = false
			set(0, true)
			expect(Service.blocked(player)):toBe(false)
			data.tenaga = { isi = 9, capek = false, saat = 0 }
			Service.swing(player, "plant")
			expect(data.tenaga.isi):toBe(9)
		end)

		t:it("rests only after standing still a while, never while walking or in the minigame", function()
			Service.working(player)
			set(100)
			step(1)
			step(1, 16)
			expect(data.tenaga.isi):toBe(100)
			step(1) -- just stopped
			expect(data.tenaga.isi):toBe(100)
			step(Tenaga.jeda + 1)
			expect(data.tenaga.isi > 100):toBe(true)
			set(100)
			Service.working(player)
			step(5)
			expect(data.tenaga.isi):toBe(100)
		end)

		t:it("rests better on one's own land and best at a warung", function()
			player:SetAttribute("PlotIndex", 3)
			expect(Service.placeOf(player, nil)):toBe("diam")
			expect(Service.placeOf(player, seat("bangku", 3))):toBe("lahan")
			expect(Service.placeOf(player, seat("bangku", 4))):toBe("duduk")
			expect(Service.placeOf(player, seat("pos_ronda"))):toBe("warung")
			expect(Service.placeOf(player, seat(nil))):toBe("diam") -- a bike
			set(100)
			humanoid.SeatPart = seat("pos_ronda")
			step(6)
			expect(math.abs(data.tenaga.isi - 150) < 1e-6):toBe(true)
		end)

		t:it("runs, pays only while moving, and falls back to a walk when worn out", function()
			Service.working(player) -- no rest in between
			set(3)
			step(1)
			Service.run(player, true)
			expect(humanoid.WalkSpeed):toBe(Tenaga.lari.speed)
			step(1)
			expect(data.tenaga.isi):toBe(3)
			step(1, 24)
			expect(data.tenaga.isi):toBe(2)
			step(2, 48)
			expect(data.tenaga.capek):toBe(true)
			expect(player:GetAttribute("Lari")):toBe(nil)
			expect(humanoid.WalkSpeed):toBe(Tenaga.jalan)
			Service.run(player, true)
			expect(humanoid.WalkSpeed):toBe(Tenaga.jalan)
		end)

		t:it("never frees a prisoner, and does not run in a raid or on a bike", function()
			humanoid.WalkSpeed = 0
			Service.run(player, true)
			expect(humanoid.WalkSpeed):toBe(0)
			humanoid.WalkSpeed, busy = 16, true
			Service.run(player, true)
			expect(player:GetAttribute("Lari")):toBe(nil)
			busy = false
			Service.run(player, true)
			expect(player:GetAttribute("Lari")):toBe(true)
			humanoid.WalkSpeed = 0 -- caught while running
			step(1, 24)
			expect(player:GetAttribute("Lari")):toBe(nil)
			expect(humanoid.WalkSpeed):toBe(0)
			humanoid.WalkSpeed, humanoid.SeatPart = 16, seat(nil)
			Service.run(player, true)
			expect(player:GetAttribute("Lari")):toBe(nil)
		end)

		t:it("counts the time away as standing still", function()
			set(100, false)
			data.tenaga.saat = env.wallTime - 60
			Service.onLoaded(player)
			expect(math.abs(data.tenaga.isi - 200) < 1e-6):toBe(true)
		end)

		t:it("makes one chew between meals", function()
			set(0, true)
			env:advance(100)
			expect(Service.mayEat(player)):toBe(true)
			Service.eat(player, "gorengan")
			expect(data.tenaga.isi):toBe(60)
			expect(player:GetAttribute("Capek")):toBe(false)
			expect(Service.mayEat(player)):toBe(false)
			env:advance(Tenaga.jedaMakan + 1)
			expect(Service.mayEat(player)):toBe(true)
		end)
	end)

	t:describe("Tenaga in the save (v12)", function()
		t:it("gives an old save a full bar of its rank", function()
			local env = Env.new()
			env:mock("server/Packages/ProfileStore", {
				New = function()
					return {}
				end,
			})
			local PlayerData = env:require("server/Data/PlayerData")
			for rank, max in env:require("shared/Config/Tenaga").maks do
				-- what Reconcile leaves behind before migrate runs
				local data = { version = 11, rank = rank, tenaga = { isi = 500, capek = false, saat = 0 } }
				PlayerData.migrate(data)
				expect(data.version):toBe(PlayerData.CURRENT_VERSION)
				expect(data.tenaga.isi):toBe(max)
				expect(data.rank):toBe(rank)
			end
			local kept = { version = 12, rank = "gurem", tenaga = { isi = 7, capek = true, saat = 5 } }
			PlayerData.migrate(kept)
			expect(kept.tenaga.isi):toBe(7)
			expect(kept.tenaga.capek):toBe(true)
		end)
	end)

	t:describe("Syukuran naik pangkat", function()
		local env, Game, Rank, Feast, player, data, near, notify
		t:beforeEach(function()
			env = Env.new()
			near = true
			local playerData = Fakes.playerData()
			notify = Fakes.notify()
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/Analytics/Analytics", Fakes.analytics())
			env:mock("server/Progression/FirstSession", { onRankUp = function() end })
			env:mock("server/World/Props", {})
			env:mock("server/World/Village", {
				prompts = {},
				getPosition = function()
					return env.Vector3.new(0, 0, 0)
				end,
			})
			env:mock("server/Economy/EconomyService", {
				near = function()
					return near
				end,
				trySpend = function(p, amount)
					local d = playerData.get(p)
					if d.cash < amount then
						return false
					end
					d.cash -= amount
					return true
				end,
			})
			Game = env:require("shared/Config/Game")
			Rank = env:require("server/Progression/RankService")
			Feast = env:require("server/Progression/SyukuranService")
			player = Fakes.player(env)
			data = playerData.set(player, Fakes.newData(env))
			data.lifetimeEarned = Game.rankRequirements.juragan.lifetimeEarned
			data.tilesOwned = Game.rankRequirements.juragan.tilesOwned
			data.cash = 6000
			Rank.refresh(player)
		end)

		t:it("is paid once, and only then is the rank there", function()
			expect(data.rank):toBe("petani")
			expect(Feast.pay(player)):toBe(true)
			expect(data.rank):toBe("juragan")
			expect(data.cash):toBe(3500)
			expect(player:GetAttribute("SyukuranUntuk")):toBe(nil)
			expect(Feast.pay(player)):toBe(false)
			expect(data.cash):toBe(3500)
			expect(notify.last().key):toBe("n_syukuran_none")
		end)

		t:it("does not happen without the money, or from afar", function()
			data.cash = 2499
			expect(Feast.pay(player)):toBe(false)
			data.cash, near = 6000, false
			expect(Feast.pay(player)):toBe(false)
			expect(data.rank):toBe("petani")
			expect(data.cash):toBe(6000)
		end)

		t:it("leaves a rank that is already there alone", function()
			data.rank, data.lifetimeEarned = "tuanTanah", 0
			Rank.refresh(player)
			expect(data.rank):toBe("tuanTanah")
			expect(player:GetAttribute("SyukuranUntuk")):toBe(nil)
			expect(data.cash):toBe(6000)
		end)
	end)
end
