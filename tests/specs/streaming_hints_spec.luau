--!nocheck
-- StreamingHints: server hints that keep raids, plots and NPCs correct if StreamingEnabled is
-- turned on (docs/testing/STREAMING_AUDIT.md). Every engine call is guarded, so a missing API or a
-- bad instance never breaks the caller.

return function(t, Env)
	local expect = t.expect
	local StreamingHints

	t:describe("StreamingHints", function()
		t:beforeEach(function()
			local env = Env.new()
			StreamingHints = env:require("server/World/StreamingHints")
		end)

		t:it("adds and removes the plot owner as a persistent player", function()
			local added, removed = {}, {}
			local model = {
				AddPersistentPlayer = function(_, p)
					table.insert(added, p)
				end,
				RemovePersistentPlayer = function(_, p)
					table.insert(removed, p)
				end,
			}
			local player = { Name = "owner" }
			StreamingHints.keepForOwner(model, player)
			StreamingHints.releaseOwner(model, player)
			expect(added[1]):toBe(player)
			expect(removed[1]):toBe(player)
		end)

		t:it("never throws on nil or broken instances", function()
			local broken = setmetatable({}, {
				__index = function()
					error("boom")
				end,
				__newindex = function()
					error("boom")
				end,
			})
			StreamingHints.persistent(nil)
			StreamingHints.persistent(broken)
			StreamingHints.keepForOwner(broken, {})
			StreamingHints.releaseOwner(nil, {})
			StreamingHints.streamAround(nil, { { x = 1, y = 2, z = 3 } })
			expect(true):toBe(true)
		end)
	end)
end
