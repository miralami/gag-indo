--!nocheck
-- UI declutter 2026-12-23: repeated notifications merge and at most two stay up.

return function(t, Env)
	local expect = t.expect

	t:describe("Player text", function()
		-- A note to developers ("A wink at dramatic Indonesian TV news.") shipped in the raid banner.
		t:it("keeps developer notes out of what players read", function()
			local source = require("@lune/fs").readFile("src/shared/Strings.luau")
			expect(source:find("A wink at", 1, true)):toBeNil()
			expect(source:find("TODO", 1, true)):toBeNil()
		end)
	end)

	t:describe("Onboarding guide", function()
		t:it("leads a new player to the market on the sell step", function()
			local Onboarding = Env.new():require("shared/Config/Onboarding")
			expect(Onboarding.steps[Onboarding.index.sell].target):toBe("PasarPrompt")
		end)
	end)

	t:describe("ToastPolicy", function()
		t:it("merges a repeat into one counted toast and keeps three at most", function()
			local Policy = Env.new():require("client/UI/ToastPolicy")
			local list, toast = {}, nil
			for _ = 1, 3 do
				list, toast = Policy.push(list, "Rice planted!")
			end
			expect(#list):toBe(1)
			expect(Policy.display(toast)):toBe("Rice planted!  x3")
			list = Policy.push(list, "Sold!")
			list = Policy.push(list, "Seeds bought")
			expect(#list):toBe(3)
			list = Policy.push(list, "Full sack")
			expect(#list):toBe(3)
			expect(list[1].text):toBe("Sold!")
			expect(#Policy.push(list, "On a phone", Policy.maxOnPhone)):toBe(2)
		end)
	end)
end
