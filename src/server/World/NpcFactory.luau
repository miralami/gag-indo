-- NpcFactory: blocky, big-headed caricature NPCs (GDD §8) built from anchored parts.
-- No Humanoid and no animations: NPCs are moved with Model:PivotTo in a short walk loop,
-- which is deterministic, cheap and works with StreamingEnabled.
--
--   local pakrt = NpcFactory.build({ name = "Pak RT", position = Vector3.new(...) })
--   pakrt:say("Kok cepet banget panennya ya…", 5)
--   pakrt:walkTo(somewhere, 16) -- yields until it arrives
--
-- Designer maps: model a character, tag it NpcSpawn with attribute Npc = "pakrt", and
-- Village.bind() wraps it with NpcFactory.wrap(model) so services get the same API.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Pakaian = require(Shared.Pakaian)
local Ukuran = require(Shared.Config.Ukuran)

local Map = require(script.Parent.Map)
local Props = require(script.Parent.Props)
local NpcWalk = require(script.Parent.NpcWalk)

local NpcFactory = {}
local Npc = {}
Npc.__index = Npc

local INK = Props.palette("tinta")

local function addPart(
	model: Model,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Props.part({
		Name = name,
		Size = size,
		CFrame = cf,
		Color = color,
		Material = material or Enum.Material.Fabric,
		CanCollide = false,
		CanQuery = false,
	})
	p.Parent = model
	return p
end

-- Attach the Npc API (name tag, speech, walk) to an existing model and tag it for the map.
function NpcFactory.wrap(model: Model, info: { name: string?, subtitle: string?, npc: string? }?): any
	local opts = info or {}
	if not model.PrimaryPart then
		local primary = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
		model.PrimaryPart = primary :: BasePart?
	end
	local anchor = model.PrimaryPart

	Map.add(model, Map.TAGS.Npc)
	if opts.npc then
		model:SetAttribute("Npc", opts.npc)
	end

	local displayName = opts.name or model.Name
	local outline = model:FindFirstChild("InkContour") :: Highlight?
	if not outline then
		outline = Instance.new("Highlight")
		outline.Name = "InkContour"
		outline.Adornee = model
		outline.FillTransparency = 1
		outline.OutlineColor = INK
		outline.OutlineTransparency = 0.5
		outline.DepthMode = Enum.HighlightDepthMode.Occluded
		outline.Parent = model
	end
	local nameLabel: TextLabel? = nil
	local speechLabel: TextLabel? = nil
	if anchor then
		-- Idempotent: build() wraps once and Village wraps the same model again. Reuse the
		-- billboards that already exist so a name tag is never drawn twice on one NPC.
		local existingName = anchor:FindFirstChild("NameTag")
		local existingSpeech = anchor:FindFirstChild("Speech")
		local nameTag = existingName and existingName:FindFirstChild("Label") :: TextLabel?
		if not nameTag then
			nameTag = Props.billboard(anchor, 4.4, Vector2.new(260, 60), { name = "NameTag", maxDistance = 70 })
			nameTag.Text = displayName .. (if opts.subtitle then " · " .. opts.subtitle else "")
			nameTag.TextColor3 = Color3.fromRGB(255, 236, 180)
		end
		-- One short name, small and only from nearby: "Pak RT · Ketua RT 01" ran off a phone screen and hid the man.
		nameTag.Text = Props.shortName(nameTag.Text)
		nameTag.TextSize = 16
		local tagGui = nameTag.Parent :: any
		if tagGui then
			tagGui.MaxDistance = 26
			tagGui.StudsOffset = Vector3.new(0, 3.7, 0)
		end
		Props.outline(nameTag)
		nameLabel = nameTag

		local speech = existingSpeech and existingSpeech:FindFirstChild("Label") :: TextLabel?
		if not speech then
			speech = Props.billboard(anchor, 6.4, Vector2.new(320, 90), { name = "Speech" })
			speech.TextColor3 = Color3.new(1, 1, 1)
			speech.TextWrapped = true
		end
		Props.outline(speech)
		speechLabel = speech
	end

	return setmetatable({
		model = model,
		head = model:FindFirstChild("Head") :: BasePart?,
		mouth = model:FindFirstChild("Mouth") :: BasePart?,
		torso = anchor,
		nameLabel = nameLabel,
		speechLabel = speechLabel,
		walkToken = 0,
		speechToken = 0,
		homeCFrame = model:GetPivot(),
	}, Npc)
end

-- config: name, subtitle?, npc?, position (feet), shirt, skin, cap?, peci?, parent?
function NpcFactory.build(config)
	local model = Instance.new("Model")
	model.Name = config.name

	local shirt = config.shirt or Color3.fromRGB(90, 120, 160)
	local skin = config.skin or Color3.fromRGB(196, 150, 105)
	local feet = CFrame.new(config.position)

	local torsoCF = feet * CFrame.new(0, 3.0, 0)
	local torso = addPart(model, "Torso", Vector3.new(2.4, 2.6, 1.2), torsoCF, shirt, Enum.Material.Fabric)
	local headCF = feet * CFrame.new(0, 5.7, 0)
	local head = addPart(model, "Head", Vector3.new(2.8, 2.8, 2.8), headCF, skin, Enum.Material.SmoothPlastic)
	local leftArm = addPart(model, "LeftArm", Vector3.new(0.8, 2.4, 0.9), torsoCF * CFrame.new(-1.6, 0, 0), shirt)
	local rightArm = addPart(model, "RightArm", Vector3.new(0.8, 2.4, 0.9), torsoCF * CFrame.new(1.6, 0, 0), shirt)
	addPart(
		model,
		"LeftLeg",
		Vector3.new(0.95, 1.8, 0.95),
		feet * CFrame.new(-0.6, 0.9, 0),
		Color3.fromRGB(60, 60, 75),
		Enum.Material.Fabric
	)
	addPart(
		model,
		"RightLeg",
		Vector3.new(0.95, 1.8, 0.95),
		feet * CFrame.new(0.6, 0.9, 0),
		Color3.fromRGB(60, 60, 75),
		Enum.Material.Fabric
	)

	-- Face (front is -Z)
	addPart(
		model,
		"EyeL",
		Vector3.new(0.28, 0.4, 0.1),
		headCF * CFrame.new(-0.5, 0.2, -1.08),
		Color3.fromRGB(20, 20, 20)
	)
	addPart(
		model,
		"EyeR",
		Vector3.new(0.28, 0.4, 0.1),
		headCF * CFrame.new(0.5, 0.2, -1.08),
		Color3.fromRGB(20, 20, 20)
	)
	addPart(
		model,
		"Mouth",
		Vector3.new(0.8, 0.14, 0.1),
		headCF * CFrame.new(0, -0.55, -1.08),
		Color3.fromRGB(120, 60, 60)
	)
	if config.mustache then
		addPart(
			model,
			"Mustache",
			Vector3.new(1.1, 0.22, 0.16),
			headCF * CFrame.new(0, -0.3, -1.1),
			Color3.fromRGB(30, 25, 20)
		)
	end
	if config.cap then
		local cap = addPart(model, "Cap", Vector3.new(2.5, 0.5, 2.5), headCF * CFrame.new(0, 1.15, 0), config.cap)
		local brim =
			addPart(model, "CapBrim", Vector3.new(2.5, 0.14, 0.9), headCF * CFrame.new(0, 1.15, -1.5), config.cap)
		cap.CanQuery = false
		brim.CanQuery = false
	elseif config.peci then
		addPart(model, "Peci", Vector3.new(2.1, 0.75, 2.1), headCF * CFrame.new(0, 1.3, 0), Color3.fromRGB(25, 25, 30))
	end

	model.PrimaryPart = torso
	model.Parent = config.parent or workspace

	local npc = NpcFactory.wrap(model, {
		name = config.name,
		subtitle = config.subtitle,
		npc = config.npc,
	})
	npc.head = head
	npc.arms = { leftArm, rightArm }
	return npc
end

local WALK_ANIMATION, IDLE_ANIMATION = "rbxassetid://507777826", "rbxassetid://507766388" -- Roblox's own R15 walk and idle
local WALK_PACE = 14.5 -- studs a second at which that walk does not slide

-- Starts the breathing and answers with the walk, ready to play.
local function animate(humanoid: any): any
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local function track(id: string, priority: Enum.AnimationPriority)
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local loaded = animator:LoadAnimation(animation)
		loaded.Priority, loaded.Looped = priority, true
		return loaded
	end
	track(IDLE_ANIMATION, Enum.AnimationPriority.Idle):Play()
	return track(WALK_ANIMATION, Enum.AnimationPriority.Movement)
end

-- A dressed villager instead of the box figure: a copy of a rig in ReplicatedStorage.VillageLife.Templates in other clothes, with
-- a walk. nil when the place has no such rig; the caller then builds the box figure.
-- config: name, template, position (feet), shirt and trousers (picture ids), looks (shared/Pakaian, on the head). Without a shirt the
-- rig keeps the clothes and the hat it has.
function NpcFactory.villager(config): any?
	local life = ReplicatedStorage:FindFirstChild("VillageLife")
	local templates = life and life:FindFirstChild("Templates")
	local template = templates and templates:FindFirstChild(config.template)
	if not template or not template:FindFirstChild("HumanoidRootPart") or not template:FindFirstChild("Head") then
		return nil
	end
	local model = template:Clone()
	model.Name = config.name
	model:ScaleTo(model:GetScale() * Ukuran.PERSON)
	local root = model.HumanoidRootPart
	model.PrimaryPart = root
	for _, item in model:GetDescendants() do
		if item:IsA("Accessory") and config.shirt then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = item == root, false, false, false
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.EvaluateStateMachine = false
	if config.shirt then
		Pakaian.picture(model, config.shirt, config.trousers)
	end
	model:PivotTo(CFrame.new(config.position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)))
	local extras = Instance.new("Folder")
	extras.Name = Pakaian.FOLDER
	extras.Parent = model
	for _, look in config.looks or {} do
		Pakaian.build(look, model.Head, extras)
	end
	model.Parent = workspace

	local npc = NpcFactory.wrap(model, { name = config.name })
	npc.walk = animate(humanoid)
	return npc
end

-- Gives the dressed rig that works at a hub the size of everybody else (Config/Ukuran), a breath and a walk; it stood stiff and slid
-- over the ground, a head taller than the player.
function NpcFactory.enliven(npc: any)
	local model = npc.model
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if npc.walk or not humanoid or not root or not model:FindFirstChild("UpperTorso") then
		return
	end
	local size = Ukuran.PERSON / model:GetScale()
	local stands = humanoid.HipHeight + root.Size.Y / 2
	model:ScaleTo(Ukuran.PERSON)
	model:PivotTo(model:GetPivot() - Vector3.new(0, stands * (1 - size), 0)) -- the feet stay on the ground
	npc.homeCFrame = model:GetPivot()
	npc.stands = stands * size
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored, item.CanCollide, item.CanTouch = item == root, false, false
		elseif item:IsA("LuaSourceContainer") then
			item:Destroy() -- the avatar's own Animate would fight over the same joints
		end
	end
	humanoid.EvaluateStateMachine = false
	npc.walk = animate(humanoid)
end

function Npc:getPosition(): Vector3
	local pivot = self.model.PrimaryPart
	return if pivot then pivot.Position else self.homeCFrame.Position
end

function Npc:say(text: string, seconds: number?)
	if not self.speechLabel then
		return
	end
	self.speechToken += 1
	local token = self.speechToken
	if self.mouth then
		self.mouth.Size = if string.find(text, "!", 1, true)
			then Vector3.new(0.45, 0.35, 0.1)
			elseif string.find(text, "?", 1, true) then Vector3.new(0.55, 0.2, 0.1)
			else Vector3.new(0.8, 0.14, 0.1)
	end
	self.speechLabel.Text = text
	task.delay(seconds or 4, function()
		if self.speechToken == token and self.speechLabel.Parent then
			self.speechLabel.Text = ""
			if self.mouth then
				self.mouth.Size = Vector3.new(0.8, 0.14, 0.1)
			end
		end
	end)
end

function Npc:lookAt(point: Vector3)
	local pivot = self.model:GetPivot()
	local flat = Vector3.new(point.X, pivot.Position.Y, point.Z)
	if (flat - pivot.Position).Magnitude > 0.1 then
		self.model:PivotTo(CFrame.lookAt(pivot.Position, flat))
	end
end

function Npc:stop()
	self.walkToken += 1
end

-- Yields. `speed` is studs/second (default 14). Delegates to the shared walker, which adds stuck
-- detection, a timeout and a teleport fallback so the NPC always reaches its goal (item 18).
function Npc:walkTo(target: Vector3, speed: number?, toY: number?)
	self.walkToken += 1
	local token = self.walkToken
	local walk = self.walk
	if walk then
		walk:Play(0.2, 1, (speed or 14) / WALK_PACE / Ukuran.PERSON)
	end
	local arrived = NpcWalk.walkTo(self.model, target, speed, function()
		return self.walkToken ~= token
	end, walk ~= nil, toY)
	if walk and self.walkToken == token then
		walk:Stop(0.25)
	end
	return arrived
end

-- How high this one's middle is when it stands at `position`; nil when that is not known.
function Npc:heightAt(position: Vector3): number?
	if not self.stands then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { self.model }
	params.RespectCanCollide = true
	local hit = workspace:Raycast(position + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), params)
	return if hit then hit.Position.Y + self.stands else nil
end

-- Teleport instantly (used to reset police after a raid).
function Npc:teleport(position: Vector3)
	self.walkToken += 1
	local pivot = self.model:GetPivot()
	self.model:PivotTo(CFrame.new(position) * (pivot - pivot.Position))
end

return NpcFactory
