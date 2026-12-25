-- Cabut!: the hands of this player in the field (rules in Config/Tani). Everything happens on the plant itself, there is
-- no card and no bar: press and hold a ripe plant, it shakes, stands still under the word "CABUT!!!", let go. A press on an empty slot plants.
--
-- It starts at the press, not at the server's answer, so the shaking is never late. The server has seen the same press
-- and decides; when it refuses (too far, sack full) only the movement was for nothing.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PetakLayout = require(Shared.PetakLayout)
local Remotes = require(Shared.Remotes)
local Strings = require(Shared.Strings)
local Tani = require(Shared.Config.Tani)

local Audio = require(script.Parent.Parent.Audio)
local ActionFeel = require(script.Parent.Parent.Feel.ActionFeel)
local AlatTangan = require(script.Parent.Parent.Feel.AlatTangan)
local TaniFeel = require(script.Parent.Parent.Feel.TaniFeel)
local Kit = require(script.Parent.Parent.UI.Kit)
local Language = require(script.Parent.Parent.Language)

local Cabut = {}

local LEAN = math.rad(16) -- of the plant, at the wildest
local LIFT = 0.35 -- studs it has come out of the ground when it stands still
local WAIT_FOR_CROP = 2 -- seconds a seedling may take to arrive from the server

local player = Players.LocalPlayer

type Pull = { tile: BasePart, at: number, still: number, done: boolean, shaking: RBXScriptConnection? }
local current: Pull? = nil

local function face(tile: BasePart)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.SeatPart then
		return
	end
	local at = Vector3.new(tile.Position.X, root.Position.Y, tile.Position.Z)
	if (at - root.Position).Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, at)
	end
end

-- Planting -----------------------------------------------------------------------------------------------------------

local function show(crop: Instance, hidden: boolean)
	local parts = crop:GetDescendants()
	table.insert(parts, crop)
	for _, part in parts do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

-- The server plants the whole swing at once; here the seedlings come up one after another.
local function follow(tile: BasePart, delay: number)
	local due = os.clock() + delay
	local connection: RBXScriptConnection
	connection = tile.ChildAdded:Connect(function(child)
		if child.Name ~= "Crop" then
			return
		end
		connection:Disconnect()
		show(child, true)
		task.delay(math.max(0, due - os.clock()), function()
			show(child, false)
			ActionFeel.onPlant(tile, true)
		end)
	end)
	task.delay(WAIT_FOR_CROP, function()
		connection:Disconnect()
	end)
end

local function plant(tile: BasePart)
	face(tile)
	TaniFeel.play(player.Character, "plant")
	ActionFeel.setLastTile(tile)
	local plot, index = tile.Parent, tile:GetAttribute("TileIndex")
	if not plot or type(index) ~= "number" then
		return
	end
	-- the plough (Config/Mesin) plants the whole bed; without it only this slot
	local plough = player:GetAttribute("Mesin_tanam") ~= nil
	if Tani.satuSatu and not plough then
		return
	end
	local order = 0
	-- a slot nothing is planted in just stops waiting
	for _, other in PetakLayout.slotsOf(index) do
		local neighbour = plot:FindFirstChild("Tile_" .. other)
		if other ~= index and neighbour and neighbour:GetAttribute("State") == "empty" then
			order += if table.find(PetakLayout.rowOf(index), other) then 1 else 0.5
			follow(neighbour :: BasePart, TaniFeel.PLANT_SECONDS / 2 + order * Tani.susul)
		end
	end
end

-- Hoe and bucket ------------------------------------------------------------------------------------------------------

local DROPS = ColorSequence.new(Color3.fromRGB(150, 205, 240))
local swungAt = -math.huge

local function splash(tile: BasePart)
	local attachment = Instance.new("Attachment")
	attachment.Name = "Air"
	attachment.Position = Vector3.new(0, tile.Size.Y / 2 + 2.2, 0)
	attachment.Parent = tile
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = DROPS
	emitter.Size = NumberSequence.new(0.45, 0.2)
	emitter.Speed = NumberRange.new(2, 5)
	emitter.SpreadAngle = Vector2.new(75, 75)
	emitter.Acceleration = Vector3.new(0, -26, 0)
	emitter.Lifetime = NumberRange.new(0.4, 0.6)
	emitter.Rate = 0
	emitter.Parent = attachment
	emitter:Emit(40)
	task.delay(1, function()
		attachment:Destroy()
	end)
end

local function needs(tile: BasePart, action: string): boolean
	if action == "hoe" then
		return tile:GetAttribute("Lelah") == true
	end
	return tile:GetAttribute("Haus") == true or tile:GetAttribute("Kering") == true
end

-- What the main button of this slot asks the hands to take: the hoe, the watering can or nothing.
local function toolFor(tile: BasePart): string?
	local state = tile:GetAttribute("State")
	if state == "empty" and tile:GetAttribute("Mentah") then
		return "hoe"
	elseif (state == "empty" and tile:GetAttribute("Kering")) or (state == "growing" and tile:GetAttribute("Haus")) then
		return "water"
	end
	return nil
end

-- One swing over this slot, or the bed for who has the plough. The server decides what it did; this is only the look.
local function swing(tile: BasePart, action: string)
	local index = tile:GetAttribute("TileIndex")
	local plot = tile.Parent
	if type(index) ~= "number" or not plot or player:GetAttribute("Capek") or os.clock() - swungAt < Tani.jedaTanam then
		return
	end
	swungAt = os.clock()
	face(tile)
	TaniFeel.play(player.Character, action)
	local wide = player:GetAttribute("Mesin_tanam") ~= nil
	local reached: { BasePart } = {}
	for _, other in if wide then PetakLayout.slotsOf(index) else { index } do
		local neighbour = plot:FindFirstChild("Tile_" .. other)
		if neighbour and neighbour:IsA("BasePart") and needs(neighbour, action) then
			table.insert(reached, neighbour)
		end
	end
	local seconds = if action == "hoe" then TaniFeel.HOE_SECONDS else TaniFeel.WATER_SECONDS
	task.delay(seconds * TaniFeel.HIT, function()
		for order, slot in reached do
			if action == "hoe" then
				ActionFeel.onPlant(slot, order > 1)
			else
				splash(slot)
			end
		end
		if action == "water" then
			Audio.play("ui_click")
		end
	end)
end

-- Harvest ------------------------------------------------------------------------------------------------------------

-- Leans the plant about its foot. Answers with what puts it back.
local function shake(pull: Pull): () -> ()
	local crop = pull.tile:FindFirstChild("Crop")
	if not crop or not crop:IsA("BasePart") then
		return function() end
	end
	local foot = pull.tile.CFrame * CFrame.new(0, pull.tile.Size.Y / 2, 0)
	local home: { [BasePart]: CFrame } = { [crop] = foot:ToObjectSpace(crop.CFrame) }
	for _, piece in crop:GetDescendants() do
		if piece:IsA("BasePart") then
			home[piece] = foot:ToObjectSpace(piece.CFrame)
		end
	end
	local function set(lean: number, lift: number)
		local moved = foot * CFrame.new(0, lift, 0) * CFrame.Angles(lean * 0.6, 0, lean)
		for part, offset in home do
			if part.Parent then
				part.CFrame = moved * offset
			end
		end
	end
	pull.shaking = RunService.Heartbeat:Connect(function()
		local elapsed = os.clock() - pull.at
		set(Tani.goyang(elapsed, pull.still) * LEAN, math.min(1, elapsed / pull.still) * LIFT)
	end)
	return function()
		set(0, 0)
	end
end

-- "CABUT!!!" over the plant: it pops up the moment the hand may let go. Answers with what takes it away.
local function shout(tile: BasePart): () -> ()
	local gui = Instance.new("BillboardGui")
	gui.Name = "Aba"
	gui.Size = UDim2.fromOffset(260, 64)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local text = Kit.outlined({
		Size = UDim2.fromScale(1, 1),
		Text = Strings.get(Language.current(), "cabut_now"),
		TextSize = 44,
		TextColor3 = Kit.boldColor("coin"),
		Outline = 4,
		Parent = gui,
	})
	-- readable from the first frame: it only settles, it does not grow out of nothing
	local size = Instance.new("UIScale")
	size.Scale = 1.35
	size.Parent = text
	gui.Adornee = tile
	gui.Parent = player:FindFirstChildOfClass("PlayerGui") or tile
	TweenService:Create(size, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	return function()
		gui:Destroy()
	end
end

local function sparkle(tile: BasePart)
	local attachment = Instance.new("Attachment")
	attachment.Name = "Pas"
	attachment.Position = Vector3.new(0, tile.Size.Y / 2 + 1, 0)
	attachment.Parent = tile
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 236, 150))
	emitter.LightEmission = 0.8
	emitter.Size = NumberSequence.new(0.7, 0)
	emitter.Speed = NumberRange.new(5, 9)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Lifetime = NumberRange.new(0.35, 0.6)
	emitter.Rate = 0
	emitter.Parent = attachment
	emitter:Emit(24)
	task.delay(1, function()
		attachment:Destroy()
	end)
end

local function pull(tile: BasePart)
	local tarik = Tani.cabut.tarik
	local mine: Pull = {
		tile = tile,
		at = os.clock(),
		still = tarik[1] + math.random() * (tarik[2] - tarik[1]),
		done = false,
		shaking = nil,
	}
	current = mine
	face(tile)
	TaniFeel.play(player.Character, "harvest", mine.still, mine.still + Tani.cabut.pas)
	local putBack = shake(mine)
	local hush: (() -> ())? = nil
	task.delay(mine.still, function()
		if not mine.done then
			hush = shout(tile)
		end
	end)

	local function finish(released: number)
		if mine.done then
			return
		end
		mine.done = true
		if current == mine then
			current = nil
		end
		if mine.shaking then
			mine.shaking:Disconnect()
		end
		putBack()
		if hush then
			hush()
		end
		TaniFeel.stop(player.Character)
		local score = Tani.nilai(released, mine.still)
		ActionFeel.setLastTile(tile)
		if score > 0 then
			Audio.play(Tani.cabut.bunyi)
			sparkle(tile)
		else
			ActionFeel.onHarvest(tile, "biasa")
		end
		task.delay(math.max(0, Tani.cabut.paling - released), function()
			Remotes.Farm_Complete:FireServer(score)
		end)
	end
	Cabut.letGo = function()
		finish(os.clock() - mine.at)
	end
	-- held on: it comes out by itself, as a miss
	task.delay(mine.still + Tani.cabut.pas + 0.02, function()
		finish(math.huge)
	end)
end

Cabut.letGo = function() end

local function mayPlant(tile: BasePart): boolean
	local plan = tile:GetAttribute("Rencana")
	local seed = if type(plan) == "string" and (player:GetAttribute("Seed_" .. plan) or 0) > 0
		then plan
		else player:GetAttribute("SelectedSeed") or "padi"
	return (player:GetAttribute("Seed_" .. seed) or 0) > 0
end

local function sackFull(): boolean
	local count, room = player:GetAttribute("HarvestCount"), player:GetAttribute("SackCapacity")
	return type(count) == "number" and type(room) == "number" and count >= room
end

function Cabut.mount()
	if Tani.minigameLama then
		return
	end
	TaniFeel.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		local tile = prompt.Parent
		if who ~= player or not tile or not tile:IsA("BasePart") or not CollectionService:HasTag(tile, "Tile") then
			return
		end
		local plot = tile.Parent
		if current or not plot or plot:GetAttribute("OwnerUserId") ~= player.UserId then
			return
		end
		if prompt.Name == "Cangkul" then
			swing(tile, "hoe")
			return
		end
		local state, tool = tile:GetAttribute("State"), toolFor(tile)
		if tool then
			swing(tile, tool)
		elseif state == "empty" and mayPlant(tile) then
			plant(tile)
		elseif state == "ready" and not sackFull() then
			pull(tile)
		end
	end)
	-- The tool is in the hand as soon as the slot in reach asks for it, not only during the swing.
	local shown: BasePart?, changed: RBXScriptConnection? = nil, nil
	local function take()
		AlatTangan.carry(player.Character, if shown and shown.Parent then toolFor(shown) else nil)
	end
	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		local tile = prompt.Parent
		if
			prompt.Name ~= "Prompt"
			or not tile
			or not tile:IsA("BasePart")
			or not CollectionService:HasTag(tile, "Tile")
		then
			return
		end
		if changed then
			changed:Disconnect()
		end
		shown, changed = tile, tile.AttributeChanged:Connect(take)
		take()
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		if shown and prompt.Name == "Prompt" and prompt.Parent == shown then
			if changed then
				changed:Disconnect()
			end
			shown, changed = nil, nil
			take()
		end
	end)
	ProximityPromptService.PromptTriggerEnded:Connect(function(prompt: ProximityPrompt, who: Player)
		if who == player and current and prompt.Parent == current.tile then
			Cabut.letGo()
		end
	end)
end

return Cabut
