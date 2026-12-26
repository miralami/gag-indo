-- HUD while one plays: money, Sus and Nama Baik in the top strip (UI/Topbar), what to do now at the left, the seeds as a hotbar.
-- Where things stand: shared/HudLayout. Reads player attributes set by the server; sends only the wish to hold a seed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local Law = require(Shared.Config.Law)
local GameConfig = require(Shared.Config.Game)
local Tiers = require(Shared.Config.Tiers)
local Strings = require(Shared.Strings)
local KabarConfig = require(Shared.Config.Kabar)
local HudLayout = require(Shared.HudLayout)
local NextGoal = require(Shared.NextGoal)
local Mesin = require(Shared.Config.Mesin)
local Remotes = require(Shared.Remotes)
local Visuals = require(Shared.Config.Visuals)

local Audio = require(script.Parent.Parent.Audio)
local Icons = require(script.Parent.Icons)
local Theme = require(script.Parent.Theme)
local Topbar = require(script.Parent.Topbar)
local Kabar = require(script.Parent.Kabar)
local Kit = require(script.Parent.Kit)
local ActionFeel = require(script.Parent.Parent.Feel.ActionFeel)
local MomentGuard = require(script.Parent.Parent.Feel.MomentGuard)
local Language = require(script.Parent.Parent.Language)

-- A rarity reveal holds the fidelity tier steady for about as long as its toast is on screen.
local REVEAL_MOMENT_SECONDS = 3.6

-- Register "sack" fallback in Visuals.icons if missing.
if not Visuals.icons["sack"] then
	Visuals.icons["sack"] = { id = 0, text = "K", token = "bambu" }
end

local player = Players.LocalPlayer

local Hud = {}

-- Global / exported language change listener for UI coordination.
Hud.onLanguageChanged = nil :: ((string) -> ())?
Hud.currentLang = "id"

-- Set by Hud.mount; the phone opens the seed shop through Hud.openShop().
local openShopFn: (() -> ())? = nil
local setLanguageFn: ((string) -> ())? = nil

function Hud.openShop()
	if openShopFn then
		openShopFn()
	end
end

function Hud.setLanguage(lang: string)
	if setLanguageFn then
		setLanguageFn(lang)
	end
end

local function susColor(sus: number): Color3
	if sus >= 80 then
		return Theme.merah
	elseif sus >= 60 then
		return Theme.genteng
	elseif sus >= 30 then
		return Theme.inkSoft
	end
	return Theme.ink
end

function Hud.mount(initialLang: string?)
	-- Default language is Indonesian ("id").
	local activeLang = if initialLang == "en" then "en" else "id"
	Hud.currentLang = activeLang

	local t = function(key: string, ...: any): string
		return Strings.get(activeLang, key, ...)
	end

	local compact = Kit.mode() == "compact"
	local HUD = Visuals.kit.hud
	local gui = Theme.screenGui("Hud", 10)
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- its top edge is the foot of the strip
	local revealToken = 0
	local revealMoment = MomentGuard.new()
	gui.Destroying:Connect(revealMoment.finish)

	---------------------------------------------------------------- top strip
	-- A tap on a pill explains what it counts (hud_tip_*): the icons carry no words.
	local function makeChip(name: string, order: number, iconName: string, tipKey: string, drop: number?)
		local chip, label = Kit.hudPill({
			Name = name,
			LayoutOrder = order,
			Icon = iconName,
			Parent = Topbar.side("Left"),
		})
		chip:SetAttribute("Drop", drop)
		chip.Activated:Connect(function()
			Theme.toast(t(tipKey))
		end)
		return chip, label
	end
	local cashChip, cashLabel = makeChip("CashChip", 1, "cash", "hud_tip_cash")
	local susChip, susLabel = makeChip("SusChip", 2, "sus", "hud_tip_sus")
	local namaBaikChip, namaBaikLabel = makeChip("NamaBaikChip", 3, "reputation", "hud_tip_namabaik", 2)

	---------------------------------------------------------------- left column
	local column = Theme.new("Frame", {
		Name = "Column",
		Position = UDim2.fromOffset(HUD.edge, 4),
		Size = UDim2.fromOffset(if compact then HUD.goal.compact else HUD.goal.regular, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Theme.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, HUD.gap) }),
	})
	local function columnCard(name: string, order: number, fill: Color3): Frame
		return Theme.new("Frame", {
			Name = name,
			LayoutOrder = order,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = fill,
			BorderSizePixel = 0,
			Visible = false,
			Parent = column,
		}, {
			Theme.corner(nil, Visuals.kit.radius.card),
			Theme.new("UIStroke", { Color = Theme.ink, Thickness = HUD.stroke }),
			Theme.new("UIPadding", {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
				PaddingTop = UDim.new(0, 6),
				PaddingBottom = UDim.new(0, 7),
			}),
			Theme.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
		})
	end
	local function columnText(role: string, order: number, parent: Instance): TextLabel
		return Kit.text(role, {
			LayoutOrder = order,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = "",
			TextWrapped = true, -- never cut off: the card grows with its words
			TextTruncate = Enum.TextTruncate.None,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = parent,
		})
	end

	-- Harga Cabai Meroket
	local eventChip = columnCard("CabaiEvent", 2, Kit.boldColor("take"))
	local eventLabel = columnText("rowTitle", 1, eventChip)

	local function updateEventLabel()
		local multiplier = GameConfig.cabaiEventMultiplier
		local endsAt = ReplicatedStorage:GetAttribute("CabaiEventEndsAt")
		if type(endsAt) ~= "number" or endsAt <= 0 then
			eventLabel.Text = t("hud_event_cabai_on", multiplier)
			return
		end
		local left = math.max(0, math.ceil(endsAt - os.time()))
		eventLabel.Text =
			t("hud_event_cabai_left", multiplier, string.format("%d:%02d", math.floor(left / 60), left % 60))
	end

	local function refreshEvent()
		eventChip.Visible = ReplicatedStorage:GetAttribute("CabaiEvent") == true
		if eventChip.Visible then
			updateEventLabel()
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal("CabaiEvent"):Connect(refreshEvent)
	ReplicatedStorage:GetAttributeChangedSignal("CabaiEventEndsAt"):Connect(refreshEvent)
	refreshEvent()

	local function refreshStats()
		local cash = player:GetAttribute("Cash") or 0
		local short = if compact then HudLayout.short(cash, activeLang) else nil
		cashLabel.Text = if short then "Rp " .. short else t("cash_label", cash)
		local sus = player:GetAttribute("Sus") or 0
		susLabel.Text = tostring(sus)
		susLabel.TextColor3 = susColor(sus)
		namaBaikLabel.Text = tostring(player:GetAttribute("NamaBaik") or 50)
		-- Only what says something is on screen: no suspicion and an untouched reputation are noise (the phone still shows them).
		Topbar.want(cashChip, true)
		Topbar.want(susChip, sus > 0)
		Topbar.want(namaBaikChip, (player:GetAttribute("NamaBaik") or Law.namaBaikStart) ~= Law.namaBaikStart)
	end

	---------------------------------------------------------------- tutorial guide card
	local tutorialCard = columnCard("TutorialGuide", 1, Kit.boldColor("cream"))
	local tutorialTitle = columnText("caption", 1, tutorialCard)
	tutorialTitle.TextColor3 = Kit.boldColor("genteng")
	local tutorialText = columnText("rowTitle", 2, tutorialCard)

	-- A rank goal shows for a while when it changes, then gets out of the way; the cash pill brings
	-- it back. Tutorial steps stay until done.
	local shownGoal = ""
	local goalToken = 0
	local function peekGoal()
		goalToken += 1
		local mine = goalToken
		tutorialCard.Visible = not player:GetAttribute("InJail")
		task.delay(8, function()
			if mine == goalToken and not string.find(shownGoal, "tutorial", 1, true) then
				tutorialCard.Visible = false
			end
		end)
	end
	cashChip.Activated:Connect(peekGoal)

	local function refreshGoal()
		local stepId = player:GetAttribute("TutorialStep")
		local mesin = {}
		for _, lineId in Mesin.order do
			mesin[lineId] = player:GetAttribute("Mesin_" .. lineId)
		end
		local goal = NextGoal.pick({
			cash = player:GetAttribute("Cash"),
			mesin = mesin,
			tutorialStep = if type(stepId) == "string" then stepId else nil,
			syukuran = player:GetAttribute("SyukuranUntuk"),
			rank = player:GetAttribute("Rank"),
			lifetimeEarned = player:GetAttribute("LifetimeEarned"),
			tilesOwned = player:GetAttribute("TilesOwned"),
		})
		tutorialTitle.Text = if goal.kind == "tutorial" then t("tutorial_card_title") else t("goal_card_title")
		tutorialText.Text = t(goal.key, table.unpack(goal.params))
		local identity = goal.kind .. ":" .. goal.key
		if identity ~= shownGoal then
			shownGoal = identity
			peekGoal()
		end
	end
	refreshGoal()

	---------------------------------------------------------------- seed bar (bottom)
	local slot = if compact then HUD.slot.compact else HUD.slot.regular
	local seedBar = Theme.new("ScrollingFrame", {
		Name = "SeedBar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.new(if compact then 0.44 else 0.6, 0, 0, slot + 8), -- between the thumbs
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		Parent = gui,
	}, {
		Theme.new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }),
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})

	type Slot = {
		button: TextButton,
		icon: GuiObject,
		name: TextLabel,
		count: TextLabel,
		lock: GuiObject,
		ring: UIStroke,
	}
	local slots: { [string]: Slot } = {}
	for i, cropId in Crops.order do
		local button = Theme.new("TextButton", {
			Name = cropId,
			LayoutOrder = i,
			Size = UDim2.fromOffset(slot, slot),
			BackgroundColor3 = Kit.boldColor("cream"),
			BorderSizePixel = 0,
			Text = "",
			Parent = seedBar,
		}, { Theme.corner(nil, Visuals.kit.radius.card) })
		Kit.plainSelection(button)
		local ring = Theme.new("UIStroke", {
			Color = Theme.ink,
			Thickness = HUD.stroke,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = button,
		})
		local function picture(name: string): GuiObject
			return Icons.make(name, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 5),
				Size = UDim2.fromOffset(slot - 24, slot - 24),
				Parent = button,
			})
		end
		local icon, lock = picture(Icons.slot("crop", cropId)), picture("lock")
		lock.Visible = false
		local name = Kit.text("caption", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 2, 1, -2),
			Size = UDim2.new(1, -4, 0, 15),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = button,
		})
		local count = Kit.text("caption", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 2),
			Size = UDim2.fromOffset(slot - 8, 15),
			Text = "",
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
			Parent = button,
		})
		count.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.Heavy)
		button.Activated:Connect(function()
			Remotes.Farm_SelectSeed:FireServer(cropId)
		end)
		slots[cropId] = { button = button, icon = icon, name = name, count = count, lock = lock, ring = ring }
	end

	local buyHolder, buySeedsButton = Kit.button("primary", {
		Name = "BuySeedsButton",
		LayoutOrder = 0,
		Size = UDim2.fromOffset(160, 48),
		Text = t("hud_buy_seeds"),
		Parent = seedBar,
	})
	buyHolder.Visible = false

	local function hasRank(rank: string): boolean
		local mine = GameConfig.rankIndex[player:GetAttribute("Rank") or "gurem"] or 1
		return mine >= (GameConfig.rankIndex[rank] or 1)
	end

	local function refreshSeeds()
		local selected = player:GetAttribute("SelectedSeed")
		local anyVisible = false
		for cropId, slotted in slots do
			local unlocked = hasRank(Crops.list[cropId].rank)
			local owned = player:GetAttribute("Seed_" .. cropId) or 0
			local held = selected == cropId
			slotted.button.Visible = owned > 0 or held
			anyVisible = anyVisible or slotted.button.Visible
			slotted.name.Text = t("crop_" .. cropId)
			slotted.count.Text = t("hud_slot_count", owned)
			slotted.icon.Visible, slotted.lock.Visible = unlocked, not unlocked
			-- the one in the hand is yellow; one with no seeds left fades
			slotted.button.BackgroundColor3 = Kit.boldColor(if held then "take" else "cream")
			slotted.button.BackgroundTransparency = if owned > 0 then 0 else 0.35
			slotted.ring.Thickness = if held then 3 else HUD.stroke
		end
		buyHolder.Visible = not anyVisible
	end

	-- The seed shop lives in the phone panel's Toko tab since the redesign (DECISIONS D20).
	buySeedsButton.Activated:Connect(function()
		require(script.Parent.Phone).openTab("toko")
	end)

	---------------------------------------------------------------- notifications & feel
	local lastCash = player:GetAttribute("Cash") or 0
	local recentSaleAmount: number? = nil
	local recentSaleTime = 0

	local function triggerSell(amount: number)
		local originPos = nil
		local char = player.Character
		if char and char:FindFirstChild("HumanoidRootPart") then
			originPos = char.HumanoidRootPart.Position
		end
		ActionFeel.onSell(amount, originPos)
	end

	Remotes.Notify.OnClientEvent:Connect(function(key: string, params: { any }?)
		if type(key) ~= "string" then
			return
		end
		local color: Color3? = nil
		local tierName = if key == "n_rarity_reveal" and params
			then params[3]
			elseif key == "n_tier_up" and params then params[4]
			else nil
		if type(tierName) == "string" then
			local tier = Tiers.list[tierName]
			if tier then
				color = tier.color
			end
			ActionFeel.onHarvest(nil, tierName)
			-- begin() replaces any open reveal (one end for it); only the newest token may end it.
			revealToken += 1
			local token = revealToken
			revealMoment.begin()
			task.delay(REVEAL_MOMENT_SECONDS, function()
				if token == revealToken then
					revealMoment.finish()
				end
			end)
		elseif key == "n_almanak_page" or key == "n_almanak_new" then
			Audio.play("sting_almanak")
		elseif key == "n_rank_up" then
			Audio.play("sting_rankup")
		elseif key == "n_bought_seeds" then
			Audio.play("ui_buy")
		elseif key == "n_sold" or key == "n_sold_gelap" then
			local amount = if params and type(params[1]) == "number" then params[1] else 0
			if recentSaleTime > 0 and (os.clock() - recentSaleTime) < 1.5 then
				recentSaleTime = 0
				local sellAmt = if amount > 0 then amount else (recentSaleAmount or 0)
				recentSaleAmount = nil
				triggerSell(sellAmt)
			else
				recentSaleAmount = amount
				recentSaleTime = os.clock()
			end
		end
		Kabar.push(Strings.get(activeLang, key, table.unpack(params or {})), {
			level = KabarConfig.level(key),
			icon = KabarConfig.icon(key),
			color = color,
		})
	end)

	player:GetAttributeChangedSignal("Cash"):Connect(function()
		local current = player:GetAttribute("Cash") or 0
		local diff = current - lastCash
		lastCash = current
		if diff > 0 then
			if recentSaleTime > 0 and (os.clock() - recentSaleTime) < 1.5 then
				recentSaleTime = 0
				local amount = if recentSaleAmount and recentSaleAmount > 0 then recentSaleAmount else diff
				recentSaleAmount = nil
				triggerSell(amount)
			else
				recentSaleAmount = diff
				recentSaleTime = os.clock()
			end
		end
	end)

	---------------------------------------------------------------- wiring
	local function refreshAll()
		refreshStats()
		refreshGoal()
		refreshSeeds()
	end

	-- In the lock-up there is nothing to plant, carry or walk to: only the countdown stays.
	local function refreshJail()
		local jailed = player:GetAttribute("InJail") == true
		seedBar.Visible = not jailed
		refreshStats()
		if jailed then
			tutorialCard.Visible = false
		else
			peekGoal()
		end
	end
	player:GetAttributeChangedSignal("InJail"):Connect(refreshJail)

	local function switchLanguage(newLang: string)
		activeLang = newLang
		Hud.currentLang = activeLang
		Language.set(newLang)
		buySeedsButton.Text = t("hud_buy_seeds")
		refreshAll()
		if eventChip.Visible then
			updateEventLabel()
		end
		if Hud.onLanguageChanged then
			Hud.onLanguageChanged(activeLang)
		end
	end

	setLanguageFn = switchLanguage

	player.AttributeChanged:Connect(refreshAll)
	refreshAll()

	openShopFn = function()
		require(script.Parent.Phone).openTab("toko")
	end

	task.spawn(function()
		while true do
			task.wait(1)
			if eventChip.Visible then
				updateEventLabel()
			end
		end
	end)

	Theme.setToastTop(if compact then 4 else 84) -- the right column is free down to the run button

	return gui
end

return Hud
