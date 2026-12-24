--!strict
-- KentonganSound: one knock from the drum for every hit the server counts (Shared/Kentongan), louder the closer you are.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AudioConfig = require(Shared.Config.Audio)
local Kentongan = require(Shared.Kentongan)

local KentonganSound = {}

local VOICES = 4 -- quick hits ring over each other

local function attach(drum: Instance)
	local def = AudioConfig.sounds[Kentongan.SOUND]
	if not drum:IsA("BasePart") or not def then
		return
	end
	local voices: { Sound } = {}
	for i = 1, VOICES do
		local sound = Instance.new("Sound")
		sound.Name = "Ketukan" .. i
		sound.SoundId = "rbxassetid://" .. def.id
		sound.Volume = Kentongan.VOLUME
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = Kentongan.HEARD_FULL
		sound.RollOffMaxDistance = Kentongan.HEARD_UNTIL
		sound.PlaybackRegionsEnabled = true
		sound.SoundGroup = SoundService:FindFirstChild("JD_sting") :: SoundGroup? -- made by client/Audio
		sound.Parent = drum
		voices[i] = sound
	end
	drum:GetAttributeChangedSignal(Kentongan.HITS):Connect(function()
		local count = drum:GetAttribute(Kentongan.HITS)
		if type(count) ~= "number" then
			return
		end
		local from, to = Kentongan.knock(count)
		local sound = voices[count % VOICES + 1]
		sound:Stop()
		sound.PlaybackRegion = NumberRange.new(from, to)
		sound:Play()
	end)
end

function KentonganSound.start()
	for _, drum in CollectionService:GetTagged(Kentongan.TAG) do
		attach(drum)
	end
	CollectionService:GetInstanceAddedSignal(Kentongan.TAG):Connect(attach)
end

return KentonganSound
