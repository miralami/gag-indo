--!strict
-- A ground line and a floating label that lead a new player to where the tutorial step happens, so
-- "sell your harvest" does not leave them looking for the market.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Onboarding = require(Shared.Config.Onboarding)
local Strings = require(Shared.Strings)

local Language = require(script.Parent.Parent.Language)
local Theme = require(script.Parent.Parent.UI.Theme)

local Guide = {}

local player = Players.LocalPlayer

local function targetPosition(tag: string): Vector3?
	for _, prompt in CollectionService:GetTagged(tag) do
		local holder = prompt.Parent
		if holder and holder:IsA("BasePart") then
			return holder.Position
		elseif holder and holder:IsA("Attachment") then
			return holder.WorldPosition
		end
	end
	return nil
end

function Guide.start()
	local marker: Part? = nil
	local beam: Beam? = nil
	local fromAttachment: Attachment? = nil

	local function clear()
		if marker then
			marker:Destroy()
			marker = nil
		end
		if beam then
			beam:Destroy()
			beam = nil
		end
		if fromAttachment then
			fromAttachment:Destroy()
			fromAttachment = nil
		end
	end

	local function refresh()
		local step = Onboarding.steps[Onboarding.index[player:GetAttribute("TutorialStep") or ""] or 0]
		local tag = step and step.target
		local position = tag and targetPosition(tag)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not step or not position or not root or player:GetAttribute("InJail") then
			clear()
			return
		end
		if marker and fromAttachment and fromAttachment.Parent == root then
			return
		end
		clear()

		local part = Instance.new("Part")
		part.Name = "TutorialMarker"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.Transparency = 1
		part.Size = Vector3.new(1, 1, 1)
		part.Position = position
		part.Parent = workspace

		local to = Instance.new("Attachment")
		to.Parent = part
		local from = Instance.new("Attachment")
		from.Position = Vector3.new(0, -2, 0)
		from.Parent = root

		local line = Instance.new("Beam")
		line.Attachment0 = from
		line.Attachment1 = to
		line.Color = ColorSequence.new(Theme.padi)
		line.Width0 = 0.7
		line.Width1 = 0.7
		line.FaceCamera = true
		line.LightInfluence = 0
		line.Transparency = NumberSequence.new(0.25)
		line.Parent = part

		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(120, 34)
		billboard.StudsOffset = Vector3.new(0, 7, 0)
		billboard.AlwaysOnTop = true
		billboard.Parent = part
		local label = Theme.label({
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.padi,
			TextColor3 = Theme.ink,
			TextScaled = false,
			TextSize = 16,
			Text = Strings.get(Language.current(), "prompt_pasar"),
			Parent = billboard,
		})
		Theme.corner(label, 8)

		marker, beam, fromAttachment = part, line, from
	end

	-- The character and the streamed-in stall can both arrive after the step does.
	local elapsed = 0
	RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed >= 0.5 then
			elapsed = 0
			refresh()
		end
	end)
end

return Guide
