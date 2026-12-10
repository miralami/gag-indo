--!strict
-- NpcDress: gives the three working NPCs (Pak RT, police, tengkulak) the dressed R15 body that the
-- map already shows at their spot, instead of the NpcFactory box rig standing on top of it.
--
-- Map layout v1.1 keeps every earlier LookDev folder in Workspace.JuraganMap.Village (owner's call),
-- so each NpcSpawn spot had a box rig plus one to four dressed rigs of the same person. At bind time,
-- in the designer world only, this module:
--   * moves the named dressed rig onto the NpcSpawn pivot and tags it NpcSpawn with the same role,
--     so Village wraps it (name tag, speech, PivotTo walk; every rig part is anchored);
--   * parks the box rig and the listed same-role duplicates in ServerStorage.NpcDressHidden.
-- Nothing is destroyed and the saved place is not edited: stop Play and everything is back.
-- The plan is an explicit table (no name or distance guessing). A missing rig is warned about and
-- that role keeps its box rig, so the game still works.

local NpcDress = {}

export type RigRef = { folder: string, name: string }
export type RolePlan = { promote: RigRef, hide: { RigRef } }

NpcDress.PROMOTED_ATTRIBUTE = "NpcDress"
NpcDress.HIDDEN_FOLDER = "NpcDressHidden"

NpcDress.PLAN = {
	pakrt = {
		promote = { folder = "LookDevModelsNpcsR7_npcs_r7", name = "R7_pak_rt" },
		hide = {
			{ folder = "LookDevModelsNpcsR6_npcs_r6", name = "R6_pak_rt" },
		},
	},
	polisi = {
		promote = { folder = "LookDevModelsNpcsR7_npcs_r7", name = "R7_polisi" },
		hide = {
			{ folder = "LookDevModelsNpcsR6_npcs_r6", name = "R6_polisi" },
			{ folder = "LookDevModelsNpcsR5_npcs_r5", name = "R5_polisi" },
			{ folder = "LookDevSpawnDressingR5_spawn_r5", name = "R5_polisi" },
		},
	},
	tengkulak = {
		promote = { folder = "LookDevModelsNpcsR8_npcs_r8", name = "R8_tengkulak" },
		hide = {},
	},
} :: { [string]: RolePlan }

local function find(village: any, ref: RigRef): any?
	local folder = village:FindFirstChild(ref.folder)
	return folder and folder:FindFirstChild(ref.name)
end

-- The box rig already carries the localized name tag and speech bubble (NpcFactory.build); move them
-- to the dressed rig so NpcFactory.wrap reuses them instead of labelling it with the model name.
local BILLBOARDS = { "NameTag", "Speech" }

function NpcDress.moveBillboards(box: any, rig: any)
	local from = box.PrimaryPart
	local to = rig.PrimaryPart
	if not from or not to then
		return
	end
	for _, name in BILLBOARDS do
		local gui = from:FindFirstChild(name)
		if gui and not to:FindFirstChild(name) then
			gui.Parent = to
			if gui:IsA("BillboardGui") then
				gui.Adornee = to
			end
		end
	end
end

-- deps: spawns (list of tagged NpcSpawn models), addTag(inst), removeTag(inst), hiddenParent(),
-- warn(text). Returns one line per action, for the console and the evidence file.
function NpcDress.apply(village: any, deps: any): { string }
	local report = {}
	if not village then
		return report
	end
	local byRole = {}
	for _, model in deps.spawns do
		local role = model:GetAttribute("Npc")
		if role and not model:GetAttribute(NpcDress.PROMOTED_ATTRIBUTE) and byRole[role] == nil then
			byRole[role] = model
		end
	end
	for role, plan in NpcDress.PLAN do
		local box = byRole[role]
		if box then
			local rig = find(village, plan.promote)
			if not rig then
				deps.warn(`[NpcDress] {role}: missing {plan.promote.folder}.{plan.promote.name}, box rig kept`)
				table.insert(report, `{role}: missing rig, box kept`)
			else
				rig:PivotTo(box:GetPivot())
				NpcDress.moveBillboards(box, rig)
				rig:SetAttribute("Npc", role)
				rig:SetAttribute(NpcDress.PROMOTED_ATTRIBUTE, "promoted")
				deps.addTag(rig)
				deps.removeTag(box)
				box.Parent = deps.hiddenParent()
				table.insert(report, `{role}: promoted {plan.promote.name}, box parked`)
				for _, ref in plan.hide do
					local dup = find(village, ref)
					if dup then
						dup.Parent = deps.hiddenParent()
						table.insert(report, `{role}: parked duplicate {ref.folder}.{ref.name}`)
					else
						deps.warn(`[NpcDress] {role}: duplicate {ref.folder}.{ref.name} not found`)
					end
				end
			end
		end
	end
	return report
end

return NpcDress
