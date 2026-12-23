-- MotorTub: the front of a becak. It carries either a second player or baskets that show what is in the driver's
-- own sack. The baskets are only a picture of the sack: nothing is moved, stored or priced differently.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Motor)
local Crops = require(Shared.Config.Crops)
local MotorRide = require(Shared.MotorRide)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RaidService = require(script.Parent.Parent.Law.RaidService)
local Notify = require(script.Parent.Parent.Net.Notify)
local Props = require(script.Parent.Parent.World.Props)

local MotorTub = {}

local RATTAN = Color3.fromRGB(172, 126, 74)

export type Tub = {
	seat: Seat,
	prompt: ProximityPrompt,
	spots: { Vector3 },
	root: BasePart,
	scale: number,
	centreHeight: number,
	baskets: { BasePart },
	shown: string,
	passenger: Player?,
}

local function sit(tub: Tub, player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local body = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if tub.seat.Occupant or not humanoid or not body or humanoid.Health <= 0 or humanoid.SeatPart then
		return
	end
	if RaidService.isBusy(player) or (body.Position - tub.seat.Position).Magnitude > Config.reach + 6 then
		return
	end
	tub.seat:Sit(humanoid)
end

-- `changed` runs after somebody sat down (their player) or got up (nil, and who left).
function MotorTub.attach(
	model: Model,
	root: BasePart,
	kind: Config.Kind,
	scale: number,
	changed: (Player?, Player?) -> ()
): Tub?
	local shape = kind.tub
	if not shape then
		return nil
	end
	local offset = CFrame.new(Vector3.new(0, shape.seatHeight - kind.body.centreHeight, shape.seatAhead) * scale)
	local seat = Instance.new("Seat")
	seat.Name = "Penumpang"
	seat.Transparency = 1
	seat.CastShadow = false
	seat.CanCollide = false
	seat.CanTouch = false -- only the prompt seats a player
	seat.CanQuery = false
	seat.Massless = true
	seat.Size = Vector3.new(1.6, 0.3, 1) * scale
	seat.CFrame = root.CFrame * offset * CFrame.Angles(0, math.pi, 0) -- a seat looks along -Z, the becak along +Z
	local hold = Instance.new("WeldConstraint")
	hold.Part0 = root
	hold.Part1 = seat
	hold.Parent = seat
	seat.Parent = model

	local spot = Instance.new("Attachment")
	spot.Name = "NaikDepan"
	spot.Position = Vector3.new(0, shape.seatHeight + 0.6 - kind.body.centreHeight, shape.seatAhead + 1.4) * scale
	spot.Parent = root
	local prompt = Props.prompt(spot, kind.prompt.object, "Duduk")
	prompt.MaxActivationDistance = Config.reach
	CollectionService:AddTag(prompt, "BecakSitPrompt") -- client/UI/Tiles puts it in the player's language

	local tub: Tub = {
		seat = seat,
		prompt = prompt,
		spots = shape.baskets,
		root = root,
		scale = scale,
		centreHeight = kind.body.centreHeight,
		baskets = {},
		shown = "",
		passenger = nil,
	}
	prompt.Triggered:Connect(function(player)
		sit(tub, player)
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local humanoid = seat.Occupant
		local player = humanoid and Players:GetPlayerFromCharacter(humanoid.Parent)
		local left = tub.passenger
		tub.passenger = player
		prompt.Enabled = humanoid == nil
		if player then
			Notify.send(player, "n_becak_sit")
		end
		changed(player, left)
	end)
	return tub
end

local function basket(tub: Tub, at: Vector3, colour: Color3)
	local function piece(name: string, size: Vector3, lift: number, tint: Color3, material: Enum.Material)
		local part = Props.part({
			Name = name,
			Size = size * tub.scale,
			Color = tint,
			Material = material,
			Anchored = false,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			Massless = true,
			CFrame = tub.root.CFrame * CFrame.new((at + Vector3.new(0, lift - tub.centreHeight, 0)) * tub.scale),
		})
		local hold = Instance.new("WeldConstraint")
		hold.Part0 = tub.root
		hold.Part1 = part
		hold.Parent = part
		part.Parent = tub.seat.Parent
		table.insert(tub.baskets, part)
	end
	piece("Keranjang", Vector3.new(1.02, 0.5, 0.74), 0.25, RATTAN, Enum.Material.WoodPlanks)
	piece("Bibir", Vector3.new(1.1, 0.1, 0.82), 0.48, RATTAN:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Wood)
	piece("Isi", Vector3.new(0.86, 0.22, 0.58), 0.6, colour, Enum.Material.SmoothPlastic)
end

-- Show the driver's sack, or nothing while somebody sits there or nobody drives.
function MotorTub.showLoad(tub: Tub, driver: Player?)
	local data = driver and not tub.seat.Occupant and PlayerData.get(driver)
	local load = MotorRide.baskets(if data then data.produce else nil, Config.itemsPerBasket, #tub.spots)
	local shown = table.concat(load, ",")
	if shown == tub.shown then
		return
	end
	tub.shown = shown
	for _, part in tub.baskets do
		part:Destroy()
	end
	table.clear(tub.baskets)
	for index, cropId in load do
		local crop = Crops.list[cropId]
		basket(tub, tub.spots[index], if crop then crop.color else RATTAN)
	end
end

-- The police take a passenger off as they take a driver off.
function MotorTub.tend(tub: Tub, driver: Player?)
	local passenger, humanoid = tub.passenger, tub.seat.Occupant
	if passenger and humanoid and RaidService.isBusy(passenger) then
		humanoid.Sit = false
	end
	MotorTub.showLoad(tub, driver)
end

return MotorTub
