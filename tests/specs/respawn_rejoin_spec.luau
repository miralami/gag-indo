--!nocheck
-- WORK_QUEUE item 13: respawn and rejoin. A character reset fires CharacterAdded again; every
-- handler that connects to it must connect exactly once per session, never once per respawn, and
-- the per-character work must run once each time. The HUD owns ScreenGuis with ResetOnSpawn=false so
-- a reset never destroys/rebuilds them. LUNE-ONLY; the 10-reset Studio loop is in the evidence report.

return function(t, Env, Fakes)
	local expect = t.expect

	-- FarmService --------------------------------------------------------------------------------
	-- onLoaded (once per session) registers one CharacterAdded handler that dresses each new character in what is worn
	-- (shared/Pakaian). Ten respawns keep one connection and dress ten bodies, each once.
	local function makeCosmetics()
		local env = Env.new()
		local playerData = Fakes.playerData()
		local dressed = {}

		env:mock("shared/Remotes", Fakes.remotes(env))
		env:mock("shared/Pakaian", {
			wear = function(character, equipped)
				table.insert(dressed, { character = character, hat = equipped.kepala })
			end,
		})
		env:mock("server/Data/PlayerData", playerData)
		env:mock("server/Net/Notify", Fakes.notify())
		env:mock("server/Net/RateLimit", Fakes.rateLimit(true))
		env:mock("server/Economy/EconomyService", {})

		local Cosmetics = env:require("server/Monetization/Cosmetics")
		Cosmetics.start()
		local player = Fakes.player(env)
		local data = playerData.set(player, Fakes.newData(env))
		data.equipped = { kepala = "peci" }
		data.tampilan = "desa" -- the clothes of the game are shown
		player.CharacterAdded = Env.newSignal()
		player.CharacterAppearanceLoaded = Env.newSignal()
		player.Character = nil
		playerData.fireLoaded(player, data)

		return { env = env, player = player, dressed = dressed }
	end

	t:describe("respawn: Cosmetics CharacterAdded (item 13)", function()
		t:it("connects CharacterAdded once; dresses each new body once", function()
			local fx = makeCosmetics()
			expect(#fx.player.CharacterAdded._handlers):toBe(1)
			for i = 1, 10 do
				local character = { Name = "Character" .. i, Parent = fx.env.services.Players }
				fx.player.Character = character
				fx.player.CharacterAdded:Fire(character)
				expect(#fx.dressed):toBe(i)
				expect(fx.dressed[i].character):toBe(character)
				expect(fx.dressed[i].hat):toBe("peci")
			end
			expect(#fx.player.CharacterAdded._handlers):toBe(1)
			expect(#fx.player.CharacterAppearanceLoaded._handlers):toBe(1)
		end)
	end)

	-- CameraFeel ---------------------------------------------------------------------------------
	-- start() is idempotent; its three character-scoped signals connect once. Ten reset cycles that
	-- fire CharacterAdded and CharacterRemoving must not grow any connection; stop() clears all.
	t:describe("respawn: CameraFeel character-scoped signals (item 13)", function()
		t:it("ten reset cycles keep one connection per owned signal", function()
			local env = Env.new()
			env.globals.TweenInfo = {
				new = function()
					return {}
				end,
			}
			env.services.TweenService = {
				Create = function()
					return { Play = function() end, Cancel = function() end }
				end,
			}
			local heartbeat = Env.newSignal()
			local characterAdded = Env.newSignal()
			local characterRemoving = Env.newSignal()
			env.services.RunService.Heartbeat = heartbeat
			env.services.Players.LocalPlayer = {
				Character = nil,
				CharacterAdded = characterAdded,
				CharacterRemoving = characterRemoving,
			}
			local CameraFeel = env:require("client/Feel/CameraFeel")
			CameraFeel.start()
			expect(#heartbeat._handlers):toBe(1)
			expect(#characterAdded._handlers):toBe(1)
			expect(#characterRemoving._handlers):toBe(1)

			for i = 1, 10 do
				local humanoid = {
					WalkSpeed = 16,
					MoveDirection = { Magnitude = 0 },
					IsA = function()
						return true
					end,
				}
				local character = {
					WaitForChild = function(_, name)
						if name == "Humanoid" then
							return humanoid
						end
					end,
				}
				characterRemoving:Fire(character) -- old character dies
				characterAdded:Fire(character) -- new character spawns
			end

			expect(#heartbeat._handlers):toBe(1)
			expect(#characterAdded._handlers):toBe(1)
			expect(#characterRemoving._handlers):toBe(1)
			CameraFeel.stop()
			expect(#heartbeat._handlers):toBe(0)
			expect(#characterAdded._handlers):toBe(0)
			expect(#characterRemoving._handlers):toBe(0)
		end)
	end)

	-- UI after reset -----------------------------------------------------------------------------
	-- Every HUD ScreenGui is created with ResetOnSpawn=false, so a character reset never destroys
	-- it; there is no UI teardown/rebuild to get wrong on respawn. LazyPages (separately spec'd)
	-- covers the deliberate page close→reopen rebuild for the phone's lazy app pages.
	t:describe("respawn: UI survives a character reset (item 13)", function()
		t:it("Theme.screenGui is ResetOnSpawn=false so the HUD is not destroyed on respawn", function()
			local env = Env.new()
			env.globals.Color3.fromHex = function()
				return { R = 0, G = 0, B = 0 }
			end
			env.services.TweenService = {
				Create = function()
					return { Play = function() end }
				end,
			}
			local playerGui = {}
			env.services.Players.LocalPlayer = {
				WaitForChild = function(_, name)
					if name == "PlayerGui" then
						return playerGui
					end
				end,
			}
			env.globals.Instance = {
				new = function(className)
					return { ClassName = className }
				end,
			}
			local Theme = env:require("client/UI/Theme")
			local gui = Theme.screenGui("HudGui", 1)
			expect(gui.ResetOnSpawn):toBe(false)
			expect(gui.Name):toBe("HudGui")
		end)
	end)
end
