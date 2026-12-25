--!nocheck
-- T3: Farm failure-path specs/fixes.

return function(t, Env, Fakes)
	local expect = t.expect

	local function makeFarmEnv()
		local env = Env.new()
		local advanced, quests, harvested, notifications = {}, {}, {}, {}
		local remotes = Fakes.remotes(env)
		local playerData = Fakes.playerData()
		local notify = Fakes.notify()
		local rateLimit = Fakes.rateLimit(true)

		local cf = setmetatable({}, {
			__mul = function()
				return cf
			end,
		})
		local function newPart(name)
			local node = {
				Name = name,
				_children = {},
				_attributes = {},
				CFrame = cf,
				Size = env.Vector3.new(6, 0.5, 6),
				Position = env.Vector3.new(0, 0, 0),
			}
			function node:SetAttribute(k, v)
				self._attributes[k] = v
			end
			function node:GetAttribute(k)
				return self._attributes[k]
			end
			function node:FindFirstChild(n)
				return self._children[n]
			end
			function node:Destroy() end
			function node:Emit() end
			return node
		end
		local tile1 = newPart("Tile_1")
		tile1._children.Prompt = { Enabled = false }
		local tile2 = newPart("Tile_2")
		tile2._children.Prompt = { Enabled = false }
		local plot =
			{ index = 1, tiles = { [1] = tile1, [2] = tile2 }, spawnCFrame = { Position = env.Vector3.new(0, 0, 0) } }
		local tilePrompt

		env.globals.Instance = {
			new = function(className)
				return newPart(className)
			end,
		}
		env.globals.CFrame = {
			Angles = function()
				return cf
			end,
			new = function()
				return cf
			end,
		}
		env.globals.Color3.fromHex = function()
			return {}
		end
		for _, name in { "NumberRange", "NumberSequence", "ColorSequence", "Vector2" } do
			env.globals[name] = {
				new = function()
					return {}
				end,
			}
		end
		local vectorMeta = getmetatable(env.Vector3.new(0, 0, 0))
		vectorMeta.__mul = function(a, b)
			return env.Vector3.new(a.X * b, a.Y * b, a.Z * b)
		end

		env:mock("shared/Remotes", remotes)
		env:mock("server/Data/PlayerData", playerData)
		env:mock("server/Net/Notify", notify)
		env:mock("server/Net/RateLimit", rateLimit)
		env:mock("server/Net/State", { touch = function() end })
		local runtime = { musim = "kemarau", anomali = "none", cuaca = "cerah" }
		env:mock("server/Live/LiveConfig", {
			getRuntime = function()
				return runtime
			end,
		})
		env:mock("server/Analytics/Analytics", {
			track = function(...)
				table.insert(harvested, { kind = "track", args = table.pack(...) })
			end,
			log = function() end,
		})
		env:mock("server/Economy/EconomyService", {
			hasRank = function()
				return true
			end,
			sync = function() end,
			addHarvest = function(_, cropId, quality, options)
				table.insert(harvested, { cropId = cropId, quality = quality, options = options })
			end,
			near = function()
				return true
			end,
			refreshRank = function() end,
			addCash = function() end,
			trySpend = function(_, amount)
				-- spend is tested elsewhere; default true
				return amount ~= nil
			end,
		})
		env:mock("server/Progression/AlmanakService", {
			record = function()
				return nil
			end,
		})
		env:mock("server/Progression/BadgeService", { award = function() end })
		env:mock("server/Progression/OnboardingService", {
			advance = function(_, step)
				advanced[step] = (advanced[step] or 0) + 1
			end,
		})
		env:mock("server/Progression/QuestService", {
			progress = function(_, action)
				quests[action] = (quests[action] or 0) + 1
			end,
		})
		env:mock("server/Farm/PlotService", {
			getPlotOf = function()
				return plot
			end,
			getPlot = function()
				return plot
			end,
			onTilePrompt = function(cb)
				tilePrompt = cb
			end,
			claim = function()
				return plot
			end,
			teleportToPlot = function() end,
		})

		local Produce = env:require("shared/Produce")
		local GameConfig = env:require("shared/Config/Game")
		local StorageService = env:require("server/Farm/StorageService")
		local FarmService = env:require("server/Farm/FarmService")

		local player = Fakes.player(env)
		plot.owner = player
		local data = playerData.set(player, Fakes.newData(env))

		return {
			env = env,
			runtime = runtime,
			player = player,
			data = data,
			plot = plot,
			remotes = remotes,
			notify = notify,
			rateLimit = rateLimit,
			playerData = playerData,
			Produce = Produce,
			GameConfig = GameConfig,
			StorageService = StorageService,
			FarmService = FarmService,
			harvested = harvested,
			getTilePrompt = function()
				return tilePrompt
			end,
		}
	end

	t:describe("Tanah in the field (Config/Tanah)", function()
		local fx, Tanah
		local function press(index, action)
			fx.env:advance(2) -- the hands are free again
			fx.getTilePrompt()(fx.player, 1, index, action)
		end
		t:beforeEach(function()
			fx = makeFarmEnv()
			fx.env.globals.task.spawn = function() end
			fx.FarmService.start()
			fx.player.CharacterAdded = fx.env.newSignal()
			fx.playerData.fireLoaded(fx.player, fx.data)
			Tanah = fx.env:require("shared/Config/Tanah")
			fx.data.tanah = {} -- hoed; the first bed has a test of its own
			fx.FarmService.refresh(fx.player)
			fx.data.stats.harvests = 50
			fx.data.items.seed_padi = 50
			fx.data.tenaga = { isi = 100, capek = false, saat = 0 }
		end)

		local function ripe(index, crop)
			fx.data.tiles["t" .. index] = {
				crop = crop or "padi",
				plantedAt = fx.env.wallTime - 60,
				growSeconds = 5,
				quality = 1,
				fate = "biasa",
			}
		end

		t:it("gets tired after five harvests, slot by slot, and one swing puts one slot right", function()
			fx.runtime.musim = "pancaroba"
			for _ = 1, Tanah.cangkul.tiapPanen do
				expect(fx.plot.tiles[1]:GetAttribute("Lelah")):toBeNil()
				for index = 1, 2 do
					ripe(index)
					fx.data.produce = {}
					expect(fx.FarmService.commitAttempt(fx.player, { tile = index, action = "harvest" }, 1)):toBe(true)
				end
			end
			expect(fx.plot.tiles[1]:GetAttribute("Lelah")):toBe(true)
			expect(fx.plot.tiles[2]:GetAttribute("Lelah")):toBe(true)
			local told = 0
			for _, note in fx.notify.sent do
				told += if note.key == "n_tanah_lelah" then 1 else 0
			end
			expect(told):toBe(1)

			press(1, nil) -- planting still works
			expect(fx.data.tiles.t1.crop):toBe("padi")
			local before = fx.data.tenaga.isi
			press(1, "hoe")
			expect(before - fx.data.tenaga.isi):toBe(2)
			expect(fx.plot.tiles[1]:GetAttribute("Lelah")):toBeNil()
			expect(fx.plot.tiles[2]:GetAttribute("Lelah")):toBe(true) -- only the one under the hoe
			expect(fx.data.tiles.t1.crop):toBe("padi") -- nothing on it was hurt
			press(1, "hoe") -- good ground costs nothing
			expect(before - fx.data.tenaga.isi):toBe(2)
		end)

		t:it("gives a newcomer one whole wild bed that takes no seed before the hoe", function()
			fx.data.tanah, fx.data.tanahAwal, fx.data.stats.harvests = {}, false, 0
			fx.playerData.fireLoaded(fx.player, fx.data)
			expect(fx.data.tilesOwned):toBe(12)
			expect(Tanah.mentah(fx.data, 1) and Tanah.mentah(fx.data, 12)):toBe(true)
			expect(fx.plot.tiles[1]:GetAttribute("Mentah")):toBe(true)
			local plant = { tile = 1, action = "plant", cropId = "padi" }
			expect(fx.FarmService.commitAttempt(fx.player, plant, 1)):toBe(false)
			expect(fx.FarmService.plantAuto(fx.player, 12)):toBe(0)
			press(1, nil) -- the main button is the hoe here
			expect(fx.data.tiles.t1):toBeNil()
			expect(fx.plot.tiles[1]:GetAttribute("Mentah")):toBeNil()
			expect(Tanah.mentah(fx.data, 2)):toBe(true) -- the slot beside it still waits
			press(1, nil)
			expect(fx.data.tiles.t1.crop):toBe("padi")

			for slot = 2, 12 do
				Tanah.gemburkan(fx.data, slot)
			end
			fx.playerData.fireLoaded(fx.player, fx.data) -- the next visit
			expect(Tanah.mentah(fx.data, 1)):toBe(false)
		end)

		t:it("is refused when worn out, too often, or for somebody else's plot", function()
			Tanah.buka(fx.data, 1)
			fx.data.tenaga = { isi = 0, capek = true, saat = 0 }
			press(1, "hoe")
			expect(Tanah.panen(fx.data, 1)):toBe(Tanah.BARU)
			fx.data.tenaga = { isi = 100, capek = false, saat = 0 }
			fx.plot.owner = nil
			press(1, "hoe")
			expect(Tanah.panen(fx.data, 1)):toBe(Tanah.BARU)
			fx.plot.owner = fx.player
			press(1, "hoe")
			fx.getTilePrompt()(fx.player, 1, 4, "hoe")
			expect(Tanah.panen(fx.data, 1)):toBe(0)
		end)

		t:it("wants the hoe on a newly bought bed; the plough hoes before it plants", function()
			fx.runtime.musim = "pancaroba"
			fx.data.tilesOwned = 12
			fx.data.cash = 1e9
			fx.plot.tiles[13] = fx.plot.tiles[1]
			fx.FarmService.buyNextSlot(fx.player)
			expect(fx.data.tilesOwned):toBe(13)
			expect(Tanah.lelah(fx.data, 13)):toBe(true)
			expect(Tanah.lelah(fx.data, 1)):toBe(false)
			fx.data.mesin = { owned = { tanam = "bajak" }, off = {} }
			fx.FarmService.commitAttempt(fx.player, { tile = 13, action = "plant", cropId = "padi" }, 1)
			expect(Tanah.lelah(fx.data, 13)):toBe(false)
		end)

		t:it("lets the farm hand do as many slots as he may", function()
			fx.data.tilesOwned = 12
			Tanah.buka(fx.data, 1)
			expect(fx.FarmService.hoeAuto(fx.player, 5)):toBe(5)
			expect(fx.FarmService.hoeAuto(fx.player, 100)):toBe(7)
			expect(fx.FarmService.hoeAuto(fx.player, 100)):toBe(0)
		end)

		t:it("slows an unwatered plant in the dry by the season's own penalty, once; one bucket lifts it", function()
			Tanah.siram.dulu = false
			fx.runtime.musim = "pancaroba"
			press(1, nil)
			local normal = fx.data.tiles.t1.growSeconds
			fx.data.tiles = {}
			fx.runtime.musim = "kemarau"
			press(1, nil)
			press(2, nil)
			local entry = fx.data.tiles.t1
			expect(entry.growSeconds):toBe(math.floor(normal / 0.75 + 0.5))
			expect(fx.plot.tiles[1]:GetAttribute("Haus")):toBe(true)
			local before = fx.data.tenaga.isi
			press(1, nil)
			expect(before - fx.data.tenaga.isi):toBe(2)
			expect(entry.haus):toBeNil()
			expect(fx.data.tiles.t2.haus ~= nil):toBe(true) -- one bucket, one plant
			expect(entry.growSeconds < normal / 0.75):toBe(true)
			expect(entry.growSeconds >= normal):toBe(true)
			press(1, nil) -- nothing left to water
			expect(before - fx.data.tenaga.isi):toBe(2)
		end)

		t:it("takes no seed by hand in dry soil before the water; the helpers plant it dry", function()
			local plant = { tile = 1, action = "plant", cropId = "padi" }
			fx.FarmService.refresh(fx.player)
			expect(fx.plot.tiles[1]:GetAttribute("Kering")):toBe(true)
			expect(fx.FarmService.commitAttempt(fx.player, plant, 1)):toBe(false)
			local before = fx.data.tenaga.isi
			press(1, nil) -- the can
			expect(fx.data.tiles.t1):toBeNil()
			expect(before - fx.data.tenaga.isi):toBe(2)
			expect(fx.plot.tiles[1]:GetAttribute("Kering")):toBeNil()
			press(1, nil) -- the seed
			expect(fx.data.tiles.t1.crop):toBe("padi")
			expect(fx.data.tiles.t1.haus):toBeNil()
			fx.FarmService.tick()
			expect(fx.data.tiles.t1.haus):toBeNil() -- its water is not forgotten
			fx.data.tiles = {}
			fx.FarmService.refresh(fx.player)
			expect(fx.plot.tiles[1]:GetAttribute("Kering")):toBe(true) -- used up by that plant
			expect(fx.FarmService.plantAuto(fx.player, 1)):toBe(1)
			expect(fx.data.tiles.t1.haus ~= nil):toBe(true)
		end)

		t:it("makes growing plants thirsty when the dry begins, once, and not again after the bucket", function()
			fx.runtime.musim = "pancaroba"
			press(1, nil)
			fx.FarmService.tick()
			local entry = fx.data.tiles.t1
			local normal = entry.growSeconds
			fx.runtime.musim = "kemarau"
			fx.FarmService.tick()
			fx.FarmService.tick()
			expect(entry.haus ~= nil):toBe(true)
			local slow = entry.growSeconds
			expect(slow > normal and slow <= math.ceil(normal / 0.75)):toBe(true)
			fx.FarmService.refresh(fx.player)
			expect(entry.growSeconds):toBe(slow)
			press(1, nil)
			fx.FarmService.refresh(fx.player)
			expect(entry.haus):toBeNil()
			expect(entry.growSeconds < slow):toBe(true)
		end)

		t:it("holds for a newcomer only when the season was set by hand in Studio", function()
			Tanah.siram.dulu = false
			fx.data.stats.harvests = 1
			press(1, nil)
			expect(fx.data.tiles.t1.haus):toBeNil()
			fx.env.services.RunService.IsStudio = function()
				return true
			end
			fx.runtime.seasonSource = "override"
			press(2, nil)
			expect(fx.data.tiles.t2.haus ~= nil):toBe(true)
		end)

		t:it("needs no bucket with a sprinkler or a pump, in the first session, or once the rain is back", function()
			Tanah.siram.dulu = false
			press(1, nil)
			expect(fx.data.tiles.t1.haus ~= nil):toBe(true)
			fx.FarmService.tick()
			fx.data.tools.gembor = "sprinkler" -- bought while it grows
			fx.FarmService.tick()
			expect(fx.data.tiles.t1.haus):toBeNil()
			press(2, nil)
			expect(fx.data.tiles.t2.haus):toBeNil()

			fx.data.tools, fx.data.tiles = {}, {}
			fx.data.mesin = { owned = { air = "pompa" }, off = {} }
			press(1, nil)
			expect(fx.data.tiles.t1.haus):toBeNil()

			fx.data.mesin, fx.data.tiles = { owned = {}, off = {} }, {}
			fx.data.stats.harvests = 1
			press(1, nil)
			expect(fx.data.tiles.t1.haus):toBeNil()

			fx.data.stats.harvests, fx.data.tiles = 50, {}
			press(1, nil)
			fx.FarmService.tick()
			fx.runtime.musim = "hujan"
			fx.FarmService.tick()
			expect(fx.data.tiles.t1.haus):toBeNil()
		end)
	end)

	t:describe("Farm failure paths (T3)", function()
		t:it("rejects invalid seed selection and invalid complete payloads", function()
			local fx = makeFarmEnv()
			fx.env.globals.task.spawn = function() end
			fx.FarmService.start()
			fx.remotes.Farm_SelectSeed.OnServerEvent:Fire(fx.player, 123)
			fx.remotes.Farm_SelectSeed.OnServerEvent:Fire(fx.player, "not_a_crop")
			expect(fx.player:GetAttribute("SelectedSeed")):toBe(nil)

			-- No pending attempt: should be ignored safely.
			fx.remotes.Farm_Complete.OnServerEvent:Fire(fx.player, 1)
			fx.remotes.Farm_Complete.OnServerEvent:Fire(fx.player, 0 / 0)
			fx.remotes.Farm_Complete.OnServerEvent:Fire(fx.player, math.huge)
			fx.remotes.Farm_Complete.OnServerEvent:Fire(fx.player, "x")
		end)

		t:it("rejects commitAttempt with malformed args without mutating save", function()
			local fx = makeFarmEnv()
			local seeds = fx.data.items.seed_padi
			expect(fx.FarmService.commitAttempt(fx.player, nil, 1)):toBe(false)
			expect(fx.FarmService.commitAttempt(fx.player, { tile = "1", action = "plant" }, 1)):toBe(false)
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "water" }, 1)):toBe(false)
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 0 / 0)):toBe(
				false
			)
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, "1")):toBe(
				false
			)
			expect(fx.data.items.seed_padi):toBe(seeds)
			expect(next(fx.data.tiles or {}) == nil):toBe(true)
		end)

		t:it("does not harvest into sack past capacity and refuses when sack full", function()
			local fx = makeFarmEnv()
			fx.env.globals.task.spawn = function() end
			-- Fill sack to capacity.
			for _ = 1, fx.GameConfig.sackBaseCapacity do
				fx.Produce.add(fx.data.produce, "jagung", 1)
			end
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)):toBe(
				true
			)
			local entry = fx.data.tiles.t1
			entry.plantedAt = fx.env.wallTime - entry.growSeconds
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "harvest" }, 1)):toBe(false)
			expect(fx.data.tiles.t1 ~= nil):toBe(true)
			expect(fx.Produce.count(fx.data.produce)):toBe(fx.GameConfig.sackBaseCapacity)
		end)

		t:it("plants and harvests one slot per press", function()
			local fx = makeFarmEnv()
			fx.data.items.seed_padi = 2
			expect(
				fx.FarmService.commitAttempt(fx.player, { tile = 2, action = "plant", cropId = "padi", row = true }, 1)
			):toBe(true)
			expect(fx.data.tiles.t2 ~= nil):toBe(true)
			expect(fx.data.tiles.t1 == nil and fx.data.tiles.t3 == nil):toBe(true) -- only the slot that was pressed
			expect(fx.data.items.seed_padi):toBe(1)
			fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi", row = true }, 1)
			expect(fx.data.items.seed_padi):toBe(0)
			fx.data.stats.harvests = 9 -- past the promised first harvests
			for _, key in { "t1", "t2" } do
				fx.data.tiles[key].plantedAt = fx.env.wallTime - fx.data.tiles[key].growSeconds
			end
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "harvest", row = true }, 1)):toBe(true)
			expect(fx.data.tiles.t1):toBe(nil)
			expect(fx.data.tiles.t2 ~= nil):toBe(true) -- ripe too, but not pulled
		end)

		t:it("skips time for growing plants only, never past ripe", function()
			local fx = makeFarmEnv()
			fx.data.items.seed_padi = 2
			for tile = 1, 2 do
				fx.FarmService.commitAttempt(fx.player, { tile = tile, action = "plant", cropId = "padi" }, 1)
			end
			local a, b, now = fx.data.tiles.t1, fx.data.tiles.t2, fx.env.wallTime
			b.plantedAt = now - b.growSeconds - 50 -- ripe already
			expect(fx.FarmService.skipTime(fx.player, 5)):toBe(1)
			expect(a.plantedAt):toBe(now - 5)
			expect(b.plantedAt):toBe(now - b.growSeconds - 50)
			expect(fx.FarmService.skipTime(fx.player, math.huge)):toBe(1)
			expect(a.plantedAt + a.growSeconds):toBe(now)
			expect(fx.FarmService.skipTime(fx.player, 60)):toBe(0)
		end)

		t:it("works the whole bed in one go with the machines for it (Config/Mesin)", function()
			local fx = makeFarmEnv()
			fx.data.tilesOwned, fx.data.items.seed_padi, fx.data.stats.harvests = 14, 20, 9
			fx.data.mesin = { owned = { tanam = "bajak", panen = "sabit_besar" }, off = {} }
			fx.FarmService.commitAttempt(fx.player, { tile = 2, action = "plant", cropId = "padi", row = true }, 1)
			expect(fx.data.items.seed_padi):toBe(8)
			expect(fx.data.tiles.t12 ~= nil):toBe(true)
			expect(fx.data.tiles.t13):toBeNil() -- the next bed
			for _, entry in fx.data.tiles do
				entry.plantedAt = 0
			end
			fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "harvest", row = true }, 1)
			expect(next(fx.data.tiles)):toBeNil()
		end)

		t:it("keeps the tier secret until the plant has sprouted, then shows only a rare one", function()
			local fx = makeFarmEnv()
			fx.data.stats.harvests = 9
			fx.data.tanah = {}
			fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)
			local entry, tile = fx.data.tiles.t1, fx.plot.tiles[1]
			expect(type(entry.fate)):toBe("string")
			entry.fate = "sultan"
			fx.FarmService.refresh(fx.player)
			expect(tile:GetAttribute("Tier")):toBeNil()
			fx.env:advance(math.ceil(entry.growSeconds / 3))
			fx.FarmService.refresh(fx.player)
			expect(tile:GetAttribute("State")):toBe("growing")
			expect(tile:GetAttribute("Tier")):toBe("sultan")
			fx.data.stats.harvests = 1 -- the promised Super still comes as a surprise
			fx.FarmService.refresh(fx.player)
			expect(tile:GetAttribute("Tier")):toBeNil()
			fx.data.stats.harvests, entry.fate = 9, "bagus"
			fx.FarmService.refresh(fx.player)
			expect(tile:GetAttribute("Tier")):toBeNil()
		end)

		t:it("tells the village about a Sultan once, when it sprouts", function()
			local fx = makeFarmEnv()
			fx.env.globals.task.spawn = function() end
			fx.FarmService.start()
			fx.player.CharacterAdded = fx.env.newSignal()
			fx.playerData.fireLoaded(fx.player, fx.data)
			fx.data.stats.harvests = 9
			fx.data.tanah = {}
			fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)
			local entry = fx.data.tiles.t1
			entry.fate = "sultan"
			fx.FarmService.tick()
			expect(#fx.notify.broadcasts):toBe(0)
			fx.env:advance(math.ceil(entry.growSeconds / 3))
			fx.FarmService.tick()
			fx.FarmService.tick()
			expect(#fx.notify.broadcasts):toBe(1)
			fx.env:advance(entry.growSeconds)
			fx.FarmService.tick()
			expect(fx.plot.tiles[1]:GetAttribute("State")):toBe("ready")
			expect(#fx.notify.broadcasts):toBe(1)
		end)

		t:it("harvests the tier that was shown, and leaves rare plants to the player's own hand", function()
			local fx = makeFarmEnv()
			fx.data.stats.harvests = 9
			for index, fate in { "langka", "biasa" } do
				fx.data.tiles["t" .. index] =
					{ crop = "padi", plantedAt = fx.env.wallTime - 60, growSeconds = 50, quality = 1, fate = fate }
			end
			expect(#fx.FarmService.readyTiles(fx.player)):toBe(2)
			expect(fx.FarmService.readyForHelp(fx.player)):toEqual({ 2 })
			fx.env:advance(200)
			expect(#fx.FarmService.readyForHelp(fx.player)):toBe(2) -- nobody came: the farm must not fill up
			fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "harvest" }, fx.GameConfig.autoQuality)
			for _, rec in fx.harvested do
				if rec.cropId then
					expect(rec.options.tier):toBe("langka")
				end
			end
		end)

		t:it(
			"plants by itself: the selected seed first, then the dearest one left, only in empty owned slots",
			function()
				local fx = makeFarmEnv()
				fx.data.tilesOwned = 5
				fx.data.items.seed_padi, fx.data.items.seed_cabai, fx.data.items.seed_jagung = 1, 1, 9
				fx.data.tiles.t1 = { crop = "padi", plantedAt = 0, growSeconds = 1 }
				expect(fx.FarmService.emptySlots(fx.data)):toBe(4)
				expect(fx.FarmService.plantAuto(fx.player, 3)):toBe(3)
				expect(fx.data.tiles.t2.crop):toBe("padi")
				expect(fx.data.tiles.t3.crop):toBe("cabai")
				expect(fx.data.tiles.t4.crop):toBe("jagung")
				expect(fx.FarmService.plantAuto(fx.player, 99)):toBe(1)
				expect(fx.FarmService.plantAuto(fx.player, 99)):toBe(0)
			end
		)

		t:it("harvestToStorage refuses when missing/invalid/not ready/full", function()
			local fx = makeFarmEnv()
			expect(fx.FarmService.harvestToStorage(fx.player, "1")):toBe(false)
			expect(fx.FarmService.harvestToStorage(fx.player, 99)):toBe(false)

			fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)
			expect(fx.FarmService.harvestToStorage(fx.player, 1)):toBe(false) -- still growing

			local entry = fx.data.tiles.t1
			entry.plantedAt = fx.env.wallTime - entry.growSeconds
			-- Fill gudang to current capacity (floor behavior respected).
			local cap = fx.StorageService.capacity(fx.player, fx.data)
			for _ = 1, cap do
				fx.Produce.add(fx.data.gudang.stacks, "jagung", 1)
			end
			expect(fx.FarmService.harvestToStorage(fx.player, 1)):toBe(false)
			expect(fx.data.tiles.t1 ~= nil):toBe(true)
		end)

		t:it("applyOplosan and confiscateHotTiles ignore invalid states", function()
			local fx = makeFarmEnv()
			expect(fx.FarmService.applyOplosan(fx.player, 1)):toBe(false)
			expect(fx.FarmService.confiscateHotTiles(fx.player)):toBe(0)

			fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)
			local entry = fx.data.tiles.t1
			-- Ready crop cannot be oplosan'd.
			entry.plantedAt = fx.env.wallTime - entry.growSeconds
			expect(fx.FarmService.applyOplosan(fx.player, 1)):toBe(false)

			-- Hot tile confiscation removes it.
			entry.plantedAt = fx.env.wallTime
			entry.growSeconds = 999
			expect(fx.FarmService.applyOplosan(fx.player, 1)):toBe(true)
			expect(fx.FarmService.applyOplosan(fx.player, 1)):toBe(false)
			expect(fx.FarmService.confiscateHotTiles(fx.player)):toBe(1)
			expect(fx.data.tiles.t1):toBe(nil)
		end)

		t:it("stealWater fails safely when no opposing growing tiles", function()
			local fx = makeFarmEnv()
			local other = Fakes.player(fx.env)
			local otherData = fx.playerData.set(other, Fakes.newData(fx.env))
			-- No plot for other in this mock -> should fail.
			expect(fx.FarmService.stealWater(fx.player, other)):toBe(false)
		end)

		-- BUG-034: the shift was applied before both sides were checked, so a one-sided Curi Air gave free
		-- growth or froze a neighbour's crops, with no cooldown because it returned false.
		t:it("stealWater changes nothing unless both farms have growing crops (BUG-034)", function()
			for _, side in { "attacker", "victim" } do
				local fx = makeFarmEnv()
				local other = Fakes.player(fx.env)
				local otherData = fx.playerData.set(other, Fakes.newData(fx.env))
				local data = if side == "attacker" then fx.data else otherData
				data.tiles = { t1 = { crop = "padi", plantedAt = fx.env.wallTime, growSeconds = 600, quality = 1 } }
				expect(fx.FarmService.stealWater(fx.player, other)):toBe(false)
				expect(data.tiles.t1.plantedAt):toBe(fx.env.wallTime)
			end
		end)

		-- BUG-040: the farm hand moved oplosan crops into the gudang, where raids do not look.
		t:it("the farm hand leaves a hot crop on its tile (BUG-040)", function()
			local fx = makeFarmEnv()
			fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)
			local entry = fx.data.tiles.t1
			entry.plantedAt = fx.env.wallTime - entry.growSeconds
			entry.hot = true
			expect(fx.FarmService.harvestToStorage(fx.player, 1)):toBe(false)
			expect(fx.data.tiles.t1 ~= nil):toBe(true)
		end)

		-- BUG-036: a crown was parented to the tile and one was left behind on every redraw. Every piece of
		-- a crop now hangs under the one "Crop" part.
		t:it("hangs every crop piece under the crop so it goes with it (BUG-036)", function()
			local fx = makeFarmEnv()
			local made = {}
			local new = fx.env.globals.Instance.new
			fx.env.globals.Instance.new = function(className)
				local part = new(className)
				table.insert(made, part)
				return part
			end
			fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)
			local pieces = 0
			for _, part in made do
				if part.Name == "Piece" then
					pieces += 1
					expect(part.Parent.Name):toBe("Crop")
				end
			end
			expect(pieces):toBeAtLeast(2)
		end)

		-- BUG-035: spending, raids and lost crops never re-checked the seed floor, only join, harvest
		-- and tile purchase did.
		t:it("the ready tick gives a seed to a player who has just gone broke (BUG-035)", function()
			local fx = makeFarmEnv()
			fx.env.globals.task.spawn = function() end
			fx.FarmService.start()
			fx.data.cash = 100
			fx.data.items = {}
			fx.player.CharacterAdded = { Connect = function() end }
			fx.playerData.fireLoaded(fx.player, fx.data)
			fx.data.cash = 9
			fx.FarmService.tick()
			expect(fx.data.items.seed_padi):toBe(1)
		end)

		-- item 19: `tiles` has dynamic keys, so SaveSanitize deliberately skips it. A damaged
		-- numeric field in a planted tile must never throw at a read site; FarmService repairs it
		-- to a finite value in place before arithmetic. -3 is finite and intentionally preserved.
		local BAD = { "oops", {}, 0 / 0, math.huge, -math.huge, true, -3 }
		local function isFinite(n)
			return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
		end

		t:it("refresh survives damaged plantedAt/growSeconds and repairs them in place", function()
			for _, bad in ipairs(BAD) do
				local fx = makeFarmEnv()
				fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)
				local entry = fx.data.tiles.t1
				entry.plantedAt = bad
				entry.growSeconds = bad
				-- Must not throw; refreshTile reads the ready timestamp.
				fx.FarmService.refresh(fx.player)
				expect(isFinite(entry.plantedAt)):toBe(true)
				expect(isFinite(entry.growSeconds)):toBe(true)
			end
		end)

		t:it("readyTiles and harvestToStorage survive damaged growSeconds", function()
			for _, bad in ipairs(BAD) do
				local fx = makeFarmEnv()
				fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)
				local entry = fx.data.tiles.t1
				entry.growSeconds = bad
				local ready = fx.FarmService.readyTiles(fx.player)
				expect(type(ready)):toBe("table")
				expect(isFinite(entry.growSeconds)):toBe(true)
				-- harvestToStorage also reads the ready timestamp in its guard.
				fx.FarmService.harvestToStorage(fx.player, 1)
				expect(isFinite(entry.growSeconds)):toBe(true)
			end
		end)

		t:it("harvest commit survives damaged quality/plantedAt and records a finite quality", function()
			for _, bad in ipairs(BAD) do
				local fx = makeFarmEnv()
				fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)
				local entry = fx.data.tiles.t1
				entry.quality = bad
				entry.plantedAt = bad
				entry.growSeconds = 0
				local ok = fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "harvest" }, 1)
				expect(ok):toBe(true)
				-- No NaN/inf may leak into the economy's harvest quality.
				local last = fx.harvested[#fx.harvested]
				expect(isFinite(last.quality)):toBe(true)
			end
		end)
	end)

	t:describe("Storage/Worker/Tool failure paths (T3)", function()
		t:it("Storage publish/deposit/withdraw handle missing data safely", function()
			local env = Env.new()
			local notify = Fakes.notify()
			env:mock("shared/Remotes", Fakes.remotes(env))
			env:mock("server/Data/PlayerData", Fakes.playerData())
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/Economy/EconomyService", { sync = function() end })
			local StorageService = env:require("server/Farm/StorageService")
			local player = Fakes.player(env)
			expect(StorageService.depositAll(player)):toBe(0)
			expect(StorageService.withdrawAll(player)):toBe(0)
			StorageService.publish(player, nil)
		end)

		t:it("Storage capacity is read-only and respects pass/base floor without deleting stored items (R1)", function()
			local env = Env.new()
			local notify = Fakes.notify()
			local playerData = Fakes.playerData()
			local rateLimit = Fakes.rateLimit(true)
			env:mock("shared/Remotes", Fakes.remotes(env))
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", rateLimit)
			env:mock("server/Economy/EconomyService", { sync = function() end })
			local Produce = env:require("shared/Produce")
			local Game = env:require("shared/Config/Game")
			local StorageService = env:require("server/Farm/StorageService")
			local player = Fakes.player(env)
			local data = playerData.set(player, Fakes.newData(env))

			-- (a) normal save: stored capacity = base; pass on -> pass capacity, pass off -> base
			expect(data.gudang.capacity):toBe(Game.gudangBaseCapacity)
			player:SetAttribute("Pass_GudangBesar", true)
			expect(StorageService.capacity(player, data)):toBe(Game.gudangPassCapacity)
			expect(data.gudang.capacity):toBe(Game.gudangBaseCapacity)
			player:SetAttribute("Pass_GudangBesar", false)
			expect(StorageService.capacity(player, data)):toBe(Game.gudangBaseCapacity)
			expect(data.gudang.capacity):toBe(Game.gudangBaseCapacity)

			-- (b) repeated calls do not mutate save
			local cap = data.gudang.capacity
			local used = Produce.count(data.gudang.stacks)
			StorageService.capacity(player, data)
			StorageService.capacity(player, data)
			StorageService.publish(player, data)
			expect(data.gudang.capacity):toBe(cap)
			expect(Produce.count(data.gudang.stacks)):toBe(used)

			-- (c) items above base capacity remain, but new deposits are rejected when full vs base
			for _ = 1, Game.gudangBaseCapacity do
				Produce.add(data.gudang.stacks, "padi", 1)
			end
			expect(Produce.count(data.gudang.stacks)):toBe(Game.gudangBaseCapacity)
			Produce.add(data.produce, "padi", 1)
			expect(StorageService.depositAll(player)):toBe(0)
			expect(Produce.count(data.gudang.stacks)):toBe(Game.gudangBaseCapacity)
			expect(Produce.count(data.produce)):toBe(1)
			expect(notify.keys(player)):toContain("n_gudang_full")
		end)

		t:it("Legacy save with stored capacity 120 keeps 120 and never deletes items (R1 a2)", function()
			local env = Env.new()
			local notify = Fakes.notify()
			local playerData = Fakes.playerData()
			local rateLimit = Fakes.rateLimit(true)
			env:mock("shared/Remotes", Fakes.remotes(env))
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", rateLimit)
			env:mock("server/Economy/EconomyService", { sync = function() end })
			local Produce = env:require("shared/Produce")
			local Game = env:require("shared/Config/Game")
			local StorageService = env:require("server/Farm/StorageService")
			local player = Fakes.player(env)
			local data = playerData.set(player, Fakes.newData(env))

			-- Save written by the old code: stored capacity 120, items above base stacked.
			data.gudang.capacity = 120
			for _ = 1, 100 do
				Produce.add(data.gudang.stacks, "padi", 1)
			end
			local used = Produce.count(data.gudang.stacks)

			-- Pass off: intentionally keeps the legacy 120 (compatibility), items untouched.
			expect(StorageService.capacity(player, data)):toBe(120)
			expect(data.gudang.capacity):toBe(120)
			expect(Produce.count(data.gudang.stacks)):toBe(used)
		end)

		t:it("R2: a prompt on a foreign plot never plants or harvests", function()
			local fx = makeFarmEnv()
			fx.env.globals.task.spawn = function() end
			fx.FarmService.start()
			local other = Fakes.player(fx.env)
			fx.plot.owner = other
			fx.getTilePrompt()(fx.player, 1, 1)
			expect(fx.data.tiles.t1):toBe(nil)
			expect(fx.data.items.seed_padi ~= nil):toBe(true)
			-- A foreign-owned plot must also not accept a Farm_Complete for a pending attempt.
			fx.remotes.Farm_Complete.OnServerEvent:Fire(fx.player, 1)
			expect(fx.data.tiles.t1):toBe(nil)
		end)

		t:it("R2: double plant on the same tile is rejected and costs one seed", function()
			local fx = makeFarmEnv()
			local seeds = fx.data.items.seed_padi
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)):toBe(
				true
			)
			local afterFirst = fx.data.items.seed_padi
			expect(afterFirst):toBe(seeds - 1)
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)):toBe(
				false
			)
			expect(fx.data.items.seed_padi):toBe(afterFirst)
		end)

		t:it("R2: double harvest pays out once", function()
			local fx = makeFarmEnv()
			fx.env.globals.task.spawn = function() end
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)):toBe(
				true
			)
			local entry = fx.data.tiles.t1
			entry.plantedAt = fx.env.wallTime - entry.growSeconds
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "harvest" }, 1)):toBe(true)
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "harvest" }, 1)):toBe(false)
			local harvests = 0
			for _, rec in fx.harvested do
				if rec.cropId ~= nil then
					harvests += 1
				end
			end
			expect(harvests):toBe(1)
		end)

		t:it("R2: clock skew (planted in the future) never ripens early", function()
			local fx = makeFarmEnv()
			fx.env.globals.task.spawn = function() end
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "plant", cropId = "padi" }, 1)):toBe(
				true
			)
			local entry = fx.data.tiles.t1
			entry.plantedAt = fx.env.wallTime + 3600
			expect(fx.FarmService.commitAttempt(fx.player, { tile = 1, action = "harvest" }, 1)):toBe(false)
			expect(fx.FarmService.harvestToStorage(fx.player, 1)):toBe(false)
			expect(fx.data.tiles.t1 ~= nil):toBe(true)
			local ready = fx.FarmService.readyTiles(fx.player)
			expect(#ready):toBe(0)
		end)

		t:it("R2: a pending attempt is dropped when the player leaves", function()
			local fx = makeFarmEnv()
			fx.env.globals.task.spawn = function() end
			fx.FarmService.start()
			fx.data.tiles.t1 = { crop = "padi", plantedAt = fx.env.wallTime - 900, growSeconds = 60, quality = 1 }
			fx.getTilePrompt()(fx.player, 1, 1) -- sets pending harvest
			fx.env.services.Players.PlayerRemoving:Fire(fx.player)
			fx.env:advance(1)
			fx.remotes.Farm_Complete.OnServerEvent:Fire(fx.player, 1)
			expect(fx.data.tiles.t1 ~= nil):toBe(true)
		end)

		local function press(old)
			local fx = makeFarmEnv()
			fx.env.globals.task.spawn = function() end
			fx.Tani = fx.env:require("shared/Config/Tani")
			fx.Tani.minigameLama = old == true
			fx.starts = {}
			fx.remotes.Minigame_Start.FireClient = function(_, _, action)
				table.insert(fx.starts, action)
			end
			fx.FarmService.start()
			fx.press = fx.getTilePrompt()
			fx.ripe = function()
				fx.data.tiles.t1 =
					{ crop = "padi", plantedAt = fx.env.wallTime - 900, growSeconds = 60, quality = 1, fate = "biasa" }
			end
			fx.letGo = function(score, after)
				fx.env:advance(after)
				fx.remotes.Farm_Complete.OnServerEvent:Fire(fx.player, score)
			end
			return fx
		end

		t:it("Cabut: one press plants, with nothing to fail, but not twice in a breath", function()
			local fx = press()
			fx.press(fx.player, 1, 1)
			expect(fx.data.tiles.t1 ~= nil):toBe(true)
			expect(#fx.starts):toBe(0)
			fx.data.tiles = {}
			fx.press(fx.player, 1, 1)
			expect(next(fx.data.tiles)):toBe(nil)
			fx.env:advance(fx.Tani.jedaTanam + 0.1)
			fx.press(fx.player, 1, 1)
			expect(fx.data.tiles.t1 ~= nil):toBe(true)
		end)

		t:it("Cabut: every pull harvests, but only a believable perfect one can lift", function()
			for _, case in { { 1, 0.8, true }, { 0, 0.8, false }, { 1, 0.05, false }, { 1, 20, false } } do
				local fx = press()
				fx.GameConfig.handLift = { biasa = 1 } -- the lift itself is certain
				fx.ripe()
				fx.press(fx.player, 1, 1)
				fx.letGo(case[1], case[2])
				expect(fx.data.tiles.t1):toBe(nil)
				expect(table.find(fx.notify.keys(fx.player), "n_tier_up") ~= nil):toBe(case[3])
			end
		end)

		t:it("Cabut: the switch brings the old minigames back", function()
			local fx = press(true)
			fx.press(fx.player, 1, 1)
			expect(fx.data.tiles.t1):toBe(nil)
			expect(fx.starts[1]):toBe("plant")
			fx.letGo(1, 1)
			expect(fx.data.tiles.t1 ~= nil):toBe(true)
		end)

		t:it("Worker tick/hire handle missing data and inactive states", function()
			local env = Env.new()
			local notify = Fakes.notify()
			local playerData = Fakes.playerData()
			env:mock("shared/Remotes", Fakes.remotes(env))
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
			env:mock("server/Farm/FarmService", {
				readyTiles = function()
					return {}
				end,
				harvestToStorage = function()
					return false
				end,
			})
			env:mock("server/Farm/StorageService", {
				used = function()
					return 0
				end,
				capacity = function()
					return 40
				end,
			})
			env:mock("server/Economy/EconomyService", {
				trySpend = function()
					return true
				end,
				sync = function() end,
			})
			local WorkerService = env:require("server/Farm/WorkerService")
			local player = Fakes.player(env)
			expect(WorkerService.hire(player)):toBe(false)
			expect(WorkerService.tick(player)):toBe(0)
		end)

		t:it("ToolService effects tolerate nil/unknown data and buy rejects missing data", function()
			local env = Env.new()
			local notify = Fakes.notify()
			local playerData = Fakes.playerData()
			local rateLimit = Fakes.rateLimit(true)
			env:mock("shared/Remotes", Fakes.remotes(env))
			env:mock("server/Data/PlayerData", playerData)
			env:mock("server/Net/Notify", notify)
			env:mock("server/Net/RateLimit", rateLimit)
			env:mock("server/Analytics/Analytics", Fakes.analytics())
			env:mock("server/Events/CabaiEvent", {
				multiplier = function()
					return 1
				end,
				isActive = function()
					return false
				end,
				start = function() end,
			})
			env:mock("server/World/Village", {
				getPosition = function()
					return env.Vector3.new(0, 0, 0)
				end,
				onPasar = function() end,
			})
			env:mock("server/Season/SeasonService", {
				growSeconds = function(base)
					return base
				end,
				musim = function()
					return "hujan"
				end,
			})
			local ToolService = env:require("server/Farm/ToolService")
			local player = Fakes.player(env)
			expect(ToolService.growMultiplier(nil)):toBe(1)
			expect(ToolService.plantBonus(nil)):toBe(0)
			expect(ToolService.buy(player, "cangkul")):toBe(false)
			rateLimit.allow = function()
				return false
			end
			playerData.set(player, Fakes.newData(env))
			expect(ToolService.buy(player, "cangkul")):toBe(false)
		end)
	end)
end
