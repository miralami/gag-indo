--!nocheck
-- NpcDress: the three working NPCs take over the dressed R15 rig at their spot; the box rig and the
-- listed same-role duplicates are parked, never destroyed; a missing rig keeps the box (T3, 2026-12-10).

return function(t, Env)
	local expect = t.expect
	local NpcDress

	local function node(name, attrs)
		local n = { Name = name, Parent = nil, _children = {}, _attrs = attrs or {}, _pivot = nil }
		function n:FindFirstChild(child)
			return self._children[child]
		end
		function n:GetAttribute(k)
			return self._attrs[k]
		end
		function n:SetAttribute(k, v)
			self._attrs[k] = v
		end
		function n:GetPivot()
			return self._pivot
		end
		function n:PivotTo(cf)
			self._pivot = cf
		end
		return n
	end

	local function add(parent, child)
		parent._children[child.Name] = child
		child.Parent = parent
		return child
	end

	local function world()
		local village = node("Village")
		for _, plan in NpcDress.PLAN do
			local refs = { plan.promote }
			for _, ref in plan.hide do
				table.insert(refs, ref)
			end
			for _, ref in refs do
				local folder = village:FindFirstChild(ref.folder) or add(village, node(ref.folder))
				add(folder, node(ref.name))
			end
		end
		local spawns = {}
		for role in NpcDress.PLAN do
			local box = node("NpcSpawn_" .. role, { Npc = role })
			box._pivot = "pivot_" .. role
			table.insert(spawns, box)
		end
		return village, spawns
	end

	local function deps(spawns)
		local d = { spawns = spawns, tagged = {}, untagged = {}, warnings = {}, hidden = { Name = "NpcDressHidden" } }
		d.addTag = function(inst)
			d.tagged[inst] = true
		end
		d.removeTag = function(inst)
			d.untagged[inst] = true
		end
		d.hiddenParent = function()
			return d.hidden
		end
		d.warn = function(text)
			table.insert(d.warnings, text)
		end
		return d
	end

	t:describe("NpcDress", function()
		t:beforeEach(function()
			local env = Env.new()
			NpcDress = env:require("server/World/NpcDress")
		end)

		t:it("plans exactly the three working NPC roles", function()
			local roles = {}
			for role, plan in NpcDress.PLAN do
				table.insert(roles, role)
				expect(type(plan.promote.folder)):toBe("string")
				expect(type(plan.promote.name)):toBe("string")
			end
			table.sort(roles)
			expect(table.concat(roles, ",")):toBe("pakrt,polisi,tengkulak")
		end)

		t:it("promotes the dressed rig onto the spawn pivot and parks box and duplicates", function()
			local village, spawns = world()
			local d = deps(spawns)
			NpcDress.apply(village, d)
			for _, box in spawns do
				local role = box:GetAttribute("Npc")
				local plan = NpcDress.PLAN[role]
				local rig = village:FindFirstChild(plan.promote.folder):FindFirstChild(plan.promote.name)
				expect(rig:GetPivot()):toBe("pivot_" .. role)
				expect(rig:GetAttribute("Npc")):toBe(role)
				expect(d.tagged[rig]):toBe(true)
				expect(d.untagged[box]):toBe(true)
				expect(box.Parent):toBe(d.hidden)
			end
			expect(#d.warnings):toBe(0)
		end)

		t:it("is idempotent: a second bind finds no box left to replace", function()
			local village, spawns = world()
			local d = deps(spawns)
			NpcDress.apply(village, d)
			-- Second bind: the tagged NpcSpawn models are now the promoted rigs.
			local promoted = {}
			for rig in d.tagged do
				table.insert(promoted, rig)
			end
			expect(#promoted):toBe(3)
			local report = NpcDress.apply(village, deps(promoted))
			expect(#report):toBe(0)
		end)

		t:it("keeps the box rig and warns when the dressed rig is missing", function()
			local village, spawns = world()
			village._children[NpcDress.PLAN.tengkulak.promote.folder]._children[NpcDress.PLAN.tengkulak.promote.name] =
				nil
			local d = deps(spawns)
			NpcDress.apply(village, d)
			local tengkulakBox
			for _, box in spawns do
				if box:GetAttribute("Npc") == "tengkulak" then
					tengkulakBox = box
				end
			end
			expect(tengkulakBox.Parent):toBeNil()
			expect(d.untagged[tengkulakBox]):toBeNil()
			expect(#d.warnings):toBe(1)
		end)

		t:it("does nothing without a Village folder", function()
			expect(#NpcDress.apply(nil, deps({}))):toBe(0)
		end)
	end)
end
