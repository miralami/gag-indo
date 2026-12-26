-- Lapak (client): the panel of a stall (server Economy/LapakService sends what is in it), the little sign of the meal that is
-- working, and the one button of fishing. Also names the stalls' prompts, and keeps them hidden until the tutorial is done.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Lapak)
local Remotes = require(Shared.Remotes)
local Strings = require(Shared.Strings)

local Audio = require(script.Parent.Parent.Audio)
local Language = require(script.Parent.Parent.Language)
local Kit = require(script.Parent.Kit)
local NavBridge = require(script.Parent.NavBridge)
local Theme = require(script.Parent.Theme)
local Topbar = require(script.Parent.Topbar)

local Lapak = {}

local TAG = "LapakPrompt"
local WIDTH, HEIGHT = 460, 372

local player = Players.LocalPlayer

local function say(text: any): string
	return Strings.get(Language.current(), text.key, table.unpack(text.args or {}))
end

-- Prompts ------------------------------------------------------------------------------------------------------------

local function dressPrompt(prompt: Instance)
	if not prompt:IsA("ProximityPrompt") then
		return
	end
	local lang = Language.current()
	prompt.ObjectText = Strings.get(lang, tostring(prompt:GetAttribute("Objek")))
	prompt.ActionText = Strings.get(lang, tostring(prompt:GetAttribute("Aksi")))
	local owner = prompt:GetAttribute("Pemilik") -- the load of somebody's own vehicle is nobody else's business
	prompt.Enabled = prompt:GetAttribute("Buka") == true
		and player:GetAttribute("TutorialStep") == ""
		and (owner == nil or owner == player.UserId)
end

local function dressAll()
	for _, prompt in CollectionService:GetTagged(TAG) do
		dressPrompt(prompt)
	end
end

local function watchPrompts()
	local function added(prompt: Instance)
		dressPrompt(prompt)
		local page = prompt:GetAttribute("Halaman") -- a board or a barn: it opens a page of the phone
		if prompt:IsA("ProximityPrompt") and type(page) == "string" then
			prompt.Triggered:Connect(function()
				local Phone = require(script.Parent.Phone)
				if page == "kebun" then
					Phone.openTab("kebun")
				else
					Phone.openTas(page)
				end
			end)
		end
		for _, name in { "Buka", "Pemilik" } do
			prompt:GetAttributeChangedSignal(name):Connect(function()
				dressPrompt(prompt)
			end)
		end
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(added)
	for _, prompt in CollectionService:GetTagged(TAG) do
		added(prompt)
	end
	player:GetAttributeChangedSignal("TutorialStep"):Connect(dressAll)
	Language.bind(dressAll)
end

-- The panel ----------------------------------------------------------------------------------------------------------

local function mountPanel()
	local gui = Theme.screenGui("Lapak", 40)
	local card = Theme.card({
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.94, 0, 0.86, 0),
		Visible = false,
		Parent = gui,
	})
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(WIDTH, HEIGHT)
	limit.Parent = card
	local title = Kit.text("title", {
		Name = "Title",
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -76, 0, 34),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Parent = card,
	})
	local talk = Kit.text("body", {
		Name = "Talk",
		Position = UDim2.fromOffset(16, 44),
		Size = UDim2.new(1, -32, 0, 40),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.None,
		TextColor3 = Theme.inkSoft,
		Text = "",
		Parent = card,
	})
	local holder = Theme.new("Frame", {
		Name = "Rows",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 88),
		Size = UDim2.new(1, -20, 1, -96),
		Parent = card,
	})
	local view: any, at: Vector3? = nil, nil
	local waiting = false

	local function close()
		card.Visible = false
		view = nil
		Topbar.hide("lapak", false)
	end
	local x = Kit.closeButton({ Parent = card })
	x.Activated:Connect(close)

	local function draw()
		if not view then
			return
		end
		title.Text = say(view.title)
		talk.Text = say(view.talk)
		holder:ClearAllChildren()
		local list = Kit.list(holder, "List")
		for index, row in view.rows do
			local id = row.id
			Kit.row({
				parent = list,
				order = index,
				icon = row.icon,
				title = say(row.title),
				subtitle = if row.sub then say(row.sub) else nil,
				action = if row.button
					then {
						kind = if row.enabled then "primary" else "disabled",
						text = say(row.button),
						width = 112,
						onClick = function()
							if waiting or not view then
								return
							end
							waiting = true -- until the server answers with the new panel
							task.delay(1, function()
								waiting = false
							end)
							Audio.play("ui_click")
							Remotes.Lapak_Act:FireServer(view.id, id)
						end,
					}
					else nil,
			})
		end
	end

	Remotes.Lapak_Show.OnClientEvent:Connect(function(new: any, position: Vector3?)
		waiting = false
		if new.page then -- the phone sells these goods already
			require(script.Parent.Phone).openToko(new.page)
			return
		end
		local fresh = view == nil
		view, at = new, position
		draw()
		if fresh then
			card.Visible = true
			Topbar.hide("lapak", true, "right")
			Kit.open(card)
		end
	end)
	Language.bind(draw)
	NavBridge.register("Lapak", { root = card, default = x, onClose = close, closable = true })
	player:GetAttributeChangedSignal("InRaid"):Connect(function()
		if player:GetAttribute("InRaid") then
			close()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.4)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if view and at and root and root:IsA("BasePart") and (root.Position - at).Magnitude > Config.reach then
				close()
			end
		end
	end)
end

-- The meal that is working ---------------------------------------------------------------------------------------------

local function mountMeal()
	local gui = Theme.screenGui("Makan", 13)
	local chip: Frame? = nil
	local function refresh()
		if chip then
			chip:Destroy()
			chip = nil
		end
		local id, ends = player:GetAttribute("Makan"), player:GetAttribute("MakanSampai")
		if type(id) ~= "string" or type(ends) ~= "number" then
			return
		end
		local left = math.max(0, ends - os.time())
		chip = Kit.chip({
			Name = "Meal",
			Position = UDim2.fromOffset(8, 58),
			Height = 26,
			Text = Strings.get(
				Language.current(),
				"makan_chip",
				"@food_" .. id,
				string.format("%d:%02d", left // 60, left % 60)
			),
			Fill = Theme.senja,
			Parent = gui,
		})
	end
	player:GetAttributeChangedSignal("Makan"):Connect(refresh)
	player:GetAttributeChangedSignal("MakanSampai"):Connect(refresh)
	task.spawn(function()
		while true do
			task.wait(1)
			if chip or player:GetAttribute("Makan") then
				refresh()
			end
		end
	end)
end

-- Fishing: one big button ------------------------------------------------------------------------------------------------

local function mountFishing()
	local gui = Theme.screenGui("Mancing", 20)
	local holder, button = Kit.button("primary", {
		Name = "Pull",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.8, 0),
		Size = UDim2.fromOffset(220, 72),
		Text = "",
		Parent = gui,
	})
	button.TextSize = 24
	local stopHolder, stop = Kit.button("secondary", {
		Name = "Stop",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0.5, 122, 0.8, 0),
		Size = UDim2.fromOffset(92, 48),
		Text = "",
		Parent = gui,
	})
	holder.Visible, stopHolder.Visible = false, false
	local phase = "off"

	local function refresh()
		local lang = Language.current()
		holder.Visible, stopHolder.Visible = phase ~= "off", phase == "idle" or phase == "wait"
		if phase ~= "off" then
			button.Text = Strings.get(lang, "mancing_" .. phase)
		end
		stop.Text = Strings.get(lang, "mancing_stop")
		Kit.paint(button, if phase == "wait" then "secondary" else "primary")
		button.Active = true
	end
	button.Activated:Connect(function()
		if phase == "idle" then
			Remotes.Mancing_Cast:FireServer()
		elseif phase == "wait" or phase == "bite" then
			Remotes.Mancing_Pull:FireServer()
		end
	end)
	stop.Activated:Connect(function()
		Remotes.Mancing_Stop:FireServer()
	end)
	Remotes.Mancing_State.OnClientEvent:Connect(function(new: string)
		phase = new
		refresh()
		if new == "bite" then
			Audio.play("ui_click")
		end
	end)
	Language.bind(refresh)
	-- the button shakes while there is something on the hook
	RunService.RenderStepped:Connect(function()
		if holder.Visible then
			holder.Rotation = if phase == "bite" then math.sin(os.clock() * 40) * 3 else 0
		end
	end)
end

function Lapak.mount()
	watchPrompts()
	mountPanel()
	mountMeal()
	mountFishing()
end

return Lapak
