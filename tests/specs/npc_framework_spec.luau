--!nocheck
-- NPC framework spec: raid/debt cutscene hooks.

return function(t, Env)
	local expect = t.expect
	local env, Hooks

	t:describe("Npc framework", function()
		t:beforeEach(function()
			env = Env.new()
			Hooks = env:require("server/Npc/CutsceneHooks")
			Hooks._reset()
		end)

		t:it("emits raid phase hooks for cutscene logic", function()
			local events = {}
			local off = Hooks.onRaid(function(event)
				table.insert(events, event)
			end)
			local player = { Name = "Tester" }
			Hooks.emitRaid({ kind = "raid", player = player, phase = "incoming", isViral = false })
			Hooks.emitRaid({ kind = "raid", player = player, phase = "choosing", isViral = false })
			Hooks.emitRaid({ kind = "raid", player = player, phase = "jail", isViral = false, outcome = "jail" })
			expect(#events):toBe(3)
			expect(events[1].phase):toBe("incoming")
			expect(events[2].phase):toBe("choosing")
			expect(events[3].outcome):toBe("jail")
			off()
			Hooks.emitRaid({ kind = "raid", player = player, phase = "cooldown" })
			expect(#events):toBe(3)
		end)

		t:it("emits debt collector state hooks for cutscene logic", function()
			local events = {}
			Hooks.onDebtCollector(function(event)
				table.insert(events, event)
			end)
			local player = { Name = "Debtor" }
			Hooks.emitDebtCollector({ kind = "debt_collector", player = player, state = "summoned", waiting = true })
			Hooks.emitDebtCollector({ kind = "debt_collector", player = player, state = "dismissed", waiting = false })
			expect(#events):toBe(2)
			expect(events[1].state):toBe("summoned")
			expect(events[1].waiting):toBe(true)
			expect(events[2].state):toBe("dismissed")
			expect(events[2].waiting):toBe(false)
		end)

		t:it("a throwing listener does not break the emitter or later listeners", function()
			Hooks._reset()
			local got = 0
			Hooks.onRaid(function()
				error("boom")
			end)
			Hooks.onRaid(function()
				got += 1
			end)
			Hooks.emitRaid({ kind = "raid", player = { Name = "T" }, phase = "incoming" })
			expect(got):toBe(1)
			Hooks._reset()
		end)
	end)
end
