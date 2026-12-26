-- PatroliMeter: the guard is in your yard (Config/Patroli). A pinned notice in the one column of notices (UI/Kabar): yellow while he
-- only looks round (and only for an owner who is near: at the market it lay over the stalls' buttons), a red alarm with a filling bar once he is suspicious. Gone the moment he leaves.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Strings = require(Shared.Strings)

local Audio = require(script.Parent.Parent.Audio)
local Language = require(script.Parent.Parent.Language)
local Kabar = require(script.Parent.Kabar)

local PatroliMeter = {}

local NEAR = 90 -- studs from the middle of the yard

local function atHome(player: Player): boolean
	local map = Workspace:FindFirstChild("JuraganMap")
	local plot = map and map:FindFirstChild("Plot_" .. tostring(player:GetAttribute("PlotIndex")))
	local base = plot and plot:FindFirstChild("Base")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not base or not base:IsA("BasePart") or not root or not root:IsA("BasePart") then
		return true
	end
	return (root.Position - base.Position).Magnitude < NEAR
end

function PatroliMeter.mount()
	local player = Players.LocalPlayer
	local alarmed = false
	local function refresh()
		local value = player:GetAttribute("Curiga") or 0
		local lang = Language.current()
		if player:GetAttribute("PatroliDi") ~= true then
			alarmed = false
			Kabar.unpin("hansip")
			return
		end
		local alarm = value > 0
		if alarm and not alarmed then
			Audio.play("sting_raid")
		end
		alarmed = alarm
		if not alarm and not atHome(player) then
			Kabar.unpin("hansip")
			return
		end
		Kabar.pin("hansip", {
			level = if alarm then "bahaya" else "penting",
			icon = if alarm then "sus" else "mandor",
			title = Strings.get(lang, if alarm then "patroli_curious" else "patroli_here"),
			text = Strings.get(lang, if alarm then "patroli_curious_do" else "patroli_here_do", math.floor(value)),
			progress = if alarm then value / 100 else nil,
		})
	end
	player:GetAttributeChangedSignal("Curiga"):Connect(refresh)
	player:GetAttributeChangedSignal("PatroliDi"):Connect(refresh)
	Language.bind(refresh)
	refresh()
	task.spawn(function() -- the owner comes and goes while he is there
		while true do
			task.wait(1)
			if player:GetAttribute("PatroliDi") == true then
				refresh()
			end
		end
	end)
end

return PatroliMeter
