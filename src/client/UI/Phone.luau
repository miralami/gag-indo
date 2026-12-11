-- Phone ("HP Juragan"): the one menu panel of the game, redesigned per DECISIONS D20
-- (docs/v2/visual/UI_REDESIGN_PLAN.md). A full-height paper panel with a night-blue header and a
-- tab rail: Kebun, Toko, Tugas, Uang, Curang. Every list is built from UI/Kit rows, so sizes and
-- button colours mean the same thing on every tab. All actions are requests; the server re-checks
-- distance, ownership and money.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Cheats = require(Shared.Config.Cheats)
local CosmeticsConfig = require(Shared.Config.Cosmetics)
local Crops = require(Shared.Config.Crops)
local GameConfig = require(Shared.Config.Game)
local LawConfig = require(Shared.Config.Law)
local ToolsConfig = require(Shared.Config.Tools)
local WorkerConfig = require(Shared.Config.Worker)
local PinjolConfig = require(Shared.Config.Pinjol)
local QuestsConfig = require(Shared.Config.Quests)
local Strings = require(Shared.Strings)
local Remotes = require(Shared.Remotes)
local Audio = require(script.Parent.Parent.Audio)
local ClientState = require(script.Parent.Parent.State)
local NavBridge = require(script.Parent.NavBridge)

local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Widgets = require(script.Parent.PhoneWidgets)
local Evidence = require(script.Parent.Evidence)
local LazyPages = require(script.Parent.LazyPages)

local player = Players.LocalPlayer

local Phone = {}
local setPhoneLanguageFn: ((string) -> ())? = nil
local openTabFn: ((string) -> ())? = nil

function Phone.setLanguage(lang: string)
	if setPhoneLanguageFn then
		setPhoneLanguageFn(lang)
	end
end

-- Opens the panel on one tab (the HUD seed button and the seed NPC open "toko").
function Phone.openTab(tabId: string)
	if openTabFn then
		openTabFn(tabId)
	end
end

local TABS = {
	{ id = "kebun", icon = "garden", label = "phone_tab_kebun" },
	{ id = "toko", icon = "shop", label = "kit_tab_toko" },
	{ id = "tugas", icon = "quest", label = "phone_tab_tugas" },
	{ id = "uang", icon = "debt", label = "kit_tab_uang" },
	{ id = "curang", icon = "cheat", label = "phone_tab_cheat" },
}

local TOOL_ICONS = { cangkul = "tools", gembor = "steal", karung = "sack", traktor = "tools" }
local ITEM_ROWS = {
	{ item = "amplopPremium", key = "item_amplopPremium", sub = "kit_item_amplop_sub", icon = "cheat" },
	{ item = "jaminanKilat", key = "item_jaminanKilat", sub = "kit_item_jaminan_sub", icon = "lock" },
}

local clearChildren = Widgets.clearChildren

local function cash(): number
	return player:GetAttribute("Cash") or 0
end

local function hasRank(rank: string): boolean
	local mine = GameConfig.rankIndex[player:GetAttribute("Rank") or "gurem"] or 1
	return mine >= (GameConfig.rankIndex[rank] or 1)
end

local function clock(seconds: number): string
	local left = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", math.floor(left / 60), left % 60)
end

-- Builds the panel on the first open, not at mount. `ctx` carries what Phone.mount made: the
-- ScreenGui, the menu button and the shared language state.
local function buildDevice(ctx: any)
	local activeLang: string = ctx.state.lang
	local Hud = require(script.Parent.Hud)
	local gui: ScreenGui = ctx.gui
	local toggle: TextButton = ctx.toggle

	local t = function(key: string, ...: any): string
		return Strings.get(activeLang, key, ...)
	end
	local function rp(amount: number): string
		return "Rp " .. Strings.formatNumber(math.floor(amount), activeLang)
	end

	-- Full-screen scrim; a tap outside the panel closes it.
	local root = Theme.new("Frame", {
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.45,
		Visible = false,
		Parent = gui,
	})

	local mode = Kit.mode()
	local headerH = Kit.size("header")
	local railW = Kit.size("rail")
	local pad = Kit.size("pad")

	local shadow = Theme.new("Frame", {
		Name = "CardShadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Parent = root,
	}, { Theme.corner(nil, 16) })
	local card = Theme.new("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Theme.paper,
		BorderSizePixel = 0,
		Parent = root,
	}, {
		Theme.corner(nil, 16),
		Theme.new("UIStroke", { Color = Theme.ink, Thickness = 2 }),
	})

	-- The panel keeps its kit size and shrinks only when the screen is smaller.
	local function applyLayout()
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1365, 768)
		local w = math.min(Kit.size("panelW"), viewport.X - 2 * pad - 8)
		local h = math.min(Kit.size("panelH"), viewport.Y - 2 * 8)
		card.Size = UDim2.fromOffset(w, h)
		shadow.Size = card.Size
		shadow.Position = UDim2.new(0.5, 0, 0.5, 4)
	end
	applyLayout()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
	end

	-- Header: tab title, money pill, settings (language) and close.
	local header = Theme.new("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, headerH),
		BackgroundColor3 = Theme.malam,
		BorderSizePixel = 0,
		Parent = card,
	}, { Theme.corner(nil, 16) })
	-- Square off the header's lower corners so it meets the rail and content cleanly.
	Theme.new("Frame", {
		Name = "HeaderFoot",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundColor3 = Theme.malam,
		BorderSizePixel = 0,
		Parent = header,
	})
	local titleLabel = Kit.text("title", {
		Name = "Title",
		Position = UDim2.fromOffset(pad + 4, 0),
		Size = UDim2.new(0.45, 0, 1, 0),
		Text = t("phone_title"),
		TextColor3 = Theme.paper,
		Parent = header,
	})
	local iconSize = math.max(44, headerH - 8)
	local close = Kit.iconButton("X", {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -pad, 0.5, 0),
		Parent = header,
	})
	local settings = Kit.iconButton("", {
		Name = "Settings",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(pad + iconSize + 8), 0.5, 0),
		Parent = header,
	})
	Icons.make("settings", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.7, 0.7),
		Parent = settings,
	})
	local cashPill = Kit.chip({
		Name = "Cash",
		Text = rp(cash()),
		Fill = Theme.kunyit,
		Height = if mode == "compact" then 30 else 36,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(pad + 2 * iconSize + 20), 0.5, 0),
		Parent = header,
	})
	local cashText = cashPill:FindFirstChild("Label") :: TextLabel
	cashText.TextSize = Kit.typeSize("rowTitle")

	-- Rail: one tab per area. Selected = paper fill joined to the content, with a kunyit bar.
	local rail = Theme.new("Frame", {
		Name = "Rail",
		Position = UDim2.fromOffset(0, headerH),
		Size = UDim2.new(0, railW, 1, -headerH),
		BackgroundColor3 = Theme.malam,
		BorderSizePixel = 0,
		Parent = card,
	}, {
		Theme.new("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 2),
		}),
		Theme.new("UIPadding", { PaddingTop = UDim.new(0, 4) }),
	})
	-- Rounded bottom-left corner of the panel.
	Theme.new("Frame", {
		Name = "RailCorner",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(0, railW, 0, 16),
		BackgroundColor3 = Theme.malam,
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = card,
	}, { Theme.corner(nil, 16) })

	local content = Theme.new("Frame", {
		Name = "Content",
		Position = UDim2.fromOffset(railW + pad, headerH + 8),
		Size = UDim2.new(1, -(railW + pad + 4), 1, -(headerH + 12)),
		BackgroundTransparency = 1,
		Parent = card,
	})

	local tabButtons: { [string]: { button: TextButton, label: TextLabel, bar: Frame } } = {}
	local currentTab = "kebun"
	local registry: any
	local showTab: (string) -> ()

	for order, tab in TABS do
		local button = Instance.new("TextButton")
		button.Name = "Tab_" .. tab.id
		button.LayoutOrder = order
		button.Size = UDim2.new(1, 0, 0, Kit.size("railTab"))
		button.BackgroundColor3 = Theme.paper
		button.BackgroundTransparency = 1
		button.BorderSizePixel = 0
		button.AutoButtonColor = false
		button.Text = ""
		button.Parent = rail
		local bar = Theme.new("Frame", {
			Name = "Bar",
			Size = UDim2.new(0, 4, 1, -12),
			Position = UDim2.fromOffset(0, 6),
			BackgroundColor3 = Theme.kunyit,
			BorderSizePixel = 0,
			Visible = false,
			Parent = button,
		})
		local label: TextLabel
		if mode == "compact" then
			Icons.make(tab.icon, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 5),
				Size = UDim2.fromOffset(30, 30),
				Parent = button,
			})
			label = Kit.text("caption", {
				Name = "Label",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 2, 1, -3),
				Size = UDim2.new(1, -4, 0, 16),
				Text = t(tab.label),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextColor3 = Theme.paper,
				Parent = button,
			})
		else
			Icons.make(tab.icon, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 16, 0.5, 0),
				Size = UDim2.fromOffset(32, 32),
				Parent = button,
			})
			label = Kit.text("rowTitle", {
				Name = "Label",
				Position = UDim2.fromOffset(58, 0),
				Size = UDim2.new(1, -62, 1, 0),
				Text = t(tab.label),
				TextColor3 = Theme.paper,
				Parent = button,
			})
		end
		tabButtons[tab.id] = { button = button, label = label, bar = bar }
		button.Activated:Connect(function()
			Audio.play("ui_click")
			showTab(tab.id)
		end)
	end

	local function paintRail()
		for id, refs in tabButtons do
			local selected = id == currentTab
			refs.button.BackgroundTransparency = if selected then 0 else 1
			refs.bar.Visible = selected
			refs.label.TextColor3 = if selected then Theme.ink else Theme.paper
		end
	end

	local function closePhone()
		Audio.play("ui_close")
		root.Visible = false
		registry:closeAll()
		toggle.Visible = true
	end

	---------------------------------------------------------------- kebun
	local function kebunSignature(): string
		local sig = tostring(player:GetAttribute("GudangUsed")) .. "|" .. tostring(player:GetAttribute("GudangCapacity"))
			.. "|" .. tostring(player:GetAttribute("WorkerActive")) .. "|" .. tostring(cash() >= WorkerConfig.hireCost)
		for _, cropId in Crops.order do
			sig ..= "|" .. tostring(ReplicatedStorage:GetAttribute("Market_" .. cropId))
		end
		return sig
	end

	local function renderKebun(page: Instance)
		local order = 1
		local function nextOrder(): number
			order += 1
			return order
		end
		local used = player:GetAttribute("GudangUsed") or 0
		local capacity = player:GetAttribute("GudangCapacity") or GameConfig.gudangBaseCapacity
		Kit.section(page, t("phone_gudang", used, capacity), nextOrder(), "warehouse")
		Kit.row({
			parent = page,
			order = nextOrder(),
			icon = "sack",
			title = t("phone_gudang", used, capacity),
			progress = { value = used, max = capacity },
			action2 = {
				kind = "primary",
				text = t("phone_gudang_deposit"),
				width = Kit.size("buttonW") + 16,
				onClick = function()
					Remotes.Storage_Deposit:FireServer()
				end,
			},
			action = {
				kind = "secondary",
				text = t("phone_gudang_withdraw"),
				width = Kit.size("buttonW") + 16,
				onClick = function()
					Remotes.Storage_Withdraw:FireServer()
				end,
			},
		})

		Kit.section(page, t("phone_buruh"), nextOrder(), "worker")
		local minutes = math.floor(WorkerConfig.hireSeconds / 60)
		if player:GetAttribute("WorkerActive") == true then
			Kit.row({
				parent = page,
				order = nextOrder(),
				icon = "hat",
				title = t("phone_buruh"),
				subtitle = t("phone_buruh_active", os.date("%H:%M", player:GetAttribute("WorkerUntil") or 0)),
				stripe = "owned",
			})
		else
			local short = WorkerConfig.hireCost - cash()
			Kit.row({
				parent = page,
				order = nextOrder(),
				icon = "hat",
				title = t("phone_buruh"),
				subtitle = if short > 0 then t("kit_need_cash", Strings.formatNumber(short, activeLang)) else t("kit_worker_sub", minutes),
				subtitleColor = if short > 0 then Theme.genteng else nil,
				value = rp(WorkerConfig.hireCost),
				action = {
					kind = if short > 0 then "disabled" else "primary",
					text = t("kit_hire"),
					onClick = function()
						Remotes.Worker_Hire:FireServer()
					end,
				},
			})
		end

		Kit.section(page, t("phone_harga"), nextOrder(), "price")
		for _, cropId in Crops.order do
			local multiplier = ReplicatedStorage:GetAttribute("Market_" .. cropId) or 1
			local percent = math.floor(math.abs(multiplier - 1) * 100 + 0.5)
			local trend = if multiplier > 1.02 then "up" elseif multiplier < 0.98 then "down" else "normal"
			Kit.row({
				parent = page,
				order = nextOrder(),
				icon = "crop_" .. cropId,
				title = t("crop_" .. cropId),
				subtitle = t("kit_price_sub_" .. trend),
				value = rp(Crops.list[cropId].sellPrice * multiplier),
				chip = {
					text = if trend == "up"
						then t("kit_trend_up", percent)
						elseif trend == "down" then t("kit_trend_down", percent)
						else t("kit_trend_normal"),
					fill = if trend == "up" then Theme.padi elseif trend == "down" then Theme.genteng else Kit.color("paper2"),
				},
				stripe = if trend == "up" then "owned" else nil,
			})
		end
	end

	---------------------------------------------------------------- toko
	local function stockOf(cropId: string): number?
		local value = player:GetAttribute("ShopStock_" .. cropId)
		return if type(value) == "number" then value else nil
	end

	local function tokoSignature(): string
		local sig = tostring(cash()) .. "|" .. tostring(player:GetAttribute("Rank")) .. "|" .. tostring(player:GetAttribute("EquippedCosmetic"))
		for _, cropId in Crops.order do
			sig ..= "|" .. tostring(stockOf(cropId))
		end
		for _, lineId in ToolsConfig.order do
			sig ..= "|" .. tostring(player:GetAttribute("Tool_" .. lineId))
		end
		for itemId in CosmeticsConfig.list do
			sig ..= "|" .. tostring(player:GetAttribute("Cosmetic_" .. itemId))
		end
		local restockAt = player:GetAttribute("ShopRestockAt")
		if type(restockAt) == "number" then
			sig ..= "|" .. math.floor((restockAt - os.time()) / 10)
		end
		return sig
	end

	local function renderToko(page: Instance)
		local order = 1
		local function nextOrder(): number
			order += 1
			return order
		end
		local money = cash()
		local restockAt = player:GetAttribute("ShopRestockAt")
		local restockIn = if type(restockAt) == "number" then clock(restockAt - os.time()) else "-"

		Kit.section(page, t("hud_shop") .. "  ·  " .. t("shop_restock_in", restockIn), nextOrder(), "seed")
		for _, cropId in Crops.order do
			local crop = Crops.list[cropId]
			local stock = stockOf(cropId)
			local unlocked = hasRank(crop.rank)
			local subtitle = t("kit_seed_sub", Strings.formatNumber(crop.sellPrice, activeLang))
			local subtitleColor: Color3? = nil
			local action, action2
			if not unlocked then
				subtitle = t("kit_need_rank", t("rank_" .. crop.rank))
				action = { kind = "locked", text = t("rank_" .. crop.rank) }
			elseif stock == nil then
				subtitle = t("kit_not_stocked")
				action = { kind = "locked", text = t("shop_sold_out") }
			elseif stock <= 0 then
				subtitle = t("kit_sold_out", restockIn)
				action = { kind = "locked", text = t("shop_sold_out") }
			else
				local short = crop.seedCost - money
				if short > 0 then
					subtitle = t("kit_need_cash", Strings.formatNumber(short, activeLang))
					subtitleColor = Theme.genteng
				end
				action = {
					kind = if short > 0 then "disabled" else "primary",
					text = t("kit_buy"),
					onClick = function()
						Remotes.Shop_BuySeed:FireServer(cropId, 1)
					end,
				}
				if stock > 1 and short <= 0 then
					action2 = {
						kind = "secondary",
						text = t("kit_buy_max") .. " " .. stock,
						onClick = function()
							local now = stockOf(cropId)
							if now and now > 0 then
								Remotes.Shop_BuySeed:FireServer(cropId, now)
							end
						end,
					}
				end
			end
			Kit.row({
				parent = page,
				order = nextOrder(),
				icon = "crop_" .. cropId,
				title = t("crop_" .. cropId),
				subtitle = subtitle,
				subtitleColor = subtitleColor,
				value = rp(crop.seedCost),
				caption = if stock and stock > 0 and unlocked then t("kit_stock", stock) else nil,
				action = action,
				action2 = action2,
			})
		end

		Kit.section(page, t("phone_alat"), nextOrder(), "tools")
		for _, lineId in ToolsConfig.order do
			local line = ToolsConfig.list[lineId]
			local owned = player:GetAttribute("Tool_" .. lineId)
			local nextTier = ToolsConfig.next(lineId, owned)
			local subtitle, value, action
			local subtitleColor: Color3? = nil
			if nextTier then
				local name = t("tool_tier_" .. nextTier.id)
				if nextTier.plantBonus then
					subtitle = t("kit_tool_plant", name, math.floor(nextTier.plantBonus * 100 + 0.5))
				elseif nextTier.grow then
					subtitle = t("kit_tool_grow", name, math.floor((nextTier.grow - 1) * 100 + 0.5))
				elseif nextTier.sack then
					subtitle = t("kit_tool_sack", name, nextTier.sack)
				else
					subtitle = t("kit_tool_row", name)
				end
				value = rp(nextTier.cost)
				if line.rank and not hasRank(line.rank) then
					subtitle = t("kit_need_rank", t("rank_" .. line.rank))
					action = { kind = "locked", text = t("rank_" .. line.rank) }
				else
					local short = nextTier.cost - money
					if short > 0 then
						subtitle = t("kit_need_cash", Strings.formatNumber(short, activeLang))
						subtitleColor = Theme.genteng
					end
					action = {
						kind = if short > 0 then "disabled" else "primary",
						text = t("kit_buy"),
						onClick = function()
							Remotes.Tool_Buy:FireServer(lineId)
						end,
					}
				end
			else
				subtitle = t("phone_tool_max")
			end
			Kit.row({
				parent = page,
				order = nextOrder(),
				icon = TOOL_ICONS[lineId] or "tools",
				title = t(line.label) .. (if owned then " · " .. t("tool_tier_" .. owned) else ""),
				subtitle = subtitle,
				subtitleColor = subtitleColor,
				value = value,
				action = action,
				stripe = if not nextTier then "owned" else nil,
			})
		end

		Kit.section(page, t("phone_tab_dekor"), nextOrder(), "hat")
		local equipped = player:GetAttribute("EquippedCosmetic")
		for _, itemId in CosmeticsConfig.order do
			local item = CosmeticsConfig.list[itemId]
			local owned = player:GetAttribute("Cosmetic_" .. itemId) == true
			local action, subtitle
			if not owned then
				local short = item.price - money
				subtitle = if short > 0 then t("kit_need_cash", Strings.formatNumber(short, activeLang)) else nil
				action = {
					kind = if short > 0 then "disabled" else "primary",
					text = t("kit_buy"),
					onClick = function()
						Remotes.Cosmetic_Buy:FireServer(itemId)
					end,
				}
			elseif equipped == itemId then
				subtitle = t("kit_worn")
				action = {
					kind = "secondary",
					text = t("phone_cosmetic_unequip"),
					onClick = function()
						Remotes.Cosmetic_Equip:FireServer(nil)
					end,
				}
			else
				subtitle = t("phone_owned")
				action = {
					kind = "primary",
					text = t("phone_cosmetic_equip"),
					onClick = function()
						Remotes.Cosmetic_Equip:FireServer(itemId)
					end,
				}
			end
			Kit.row({
				parent = page,
				order = nextOrder(),
				icon = "hat",
				title = t("cosmetic_" .. itemId),
				subtitle = subtitle,
				value = if owned then nil else rp(item.price),
				action = action,
				stripe = if equipped == itemId then "owned" else nil,
			})
		end
	end

	---------------------------------------------------------------- tugas
	local function tugasSignature(): string
		local sig = tostring(player:GetAttribute("LoginStreak")) .. "|" .. tostring(player:GetAttribute("LoginClaimed"))
		local qData = ClientState.get("quests") or {}
		for taskId, task in qData.tasks or {} do
			sig ..= "|" .. taskId .. ":" .. tostring(task.progress) .. ":" .. tostring(task.done)
		end
		return sig
	end

	local function renderTugas(page: Instance)
		local order = 1
		local function nextOrder(): number
			order += 1
			return order
		end
		local streak = player:GetAttribute("LoginStreak") or 1
		local claimed = player:GetAttribute("LoginClaimed") == true
		Kit.section(page, t("phone_tugas_login", streak), nextOrder(), "calendar")
		Kit.row({
			parent = page,
			order = nextOrder(),
			icon = "calendar",
			title = t("phone_tugas_claim_login"),
			subtitle = if claimed then t("kit_login_come_back") else t("kit_login_sub", streak),
			progress = nil,
			action = {
				kind = if claimed then "disabled" else "reward",
				text = if claimed then t("phone_tugas_claimed") else t("phone_tugas_claim"),
				onClick = function()
					Remotes.Quest_ClaimDaily:FireServer()
				end,
			},
			stripe = if claimed then nil else "claimable",
		})

		Kit.section(page, t("phone_tugas_daily"), nextOrder(), "quest")
		local qData = ClientState.get("quests") or {}
		local rows = {}
		for taskId, task in qData.tasks or {} do
			for _, def in QuestsConfig.taskPool do
				if def.id == taskId then
					table.insert(rows, { id = taskId, task = task, def = def })
					break
				end
			end
		end
		-- Claimable first, then in progress, then done.
		local function rank(entry): number
			local task = entry.task
			if task.done then
				return 3
			end
			return if (task.progress or 0) >= (task.target or 1) then 1 else 2
		end
		table.sort(rows, function(a, b)
			if rank(a) ~= rank(b) then
				return rank(a) < rank(b)
			end
			return a.id < b.id
		end)
		for _, entry in rows do
			local task, def = entry.task, entry.def
			local prog = task.progress or 0
			local target = task.target or 1
			local ready = prog >= target and not task.done
			Kit.row({
				parent = page,
				order = nextOrder(),
				icon = "quest",
				title = t(def.labelKey),
				progress = { value = prog, max = target },
				value = "+" .. rp(def.rewardCash),
				caption = t("phone_tugas_progress", math.min(prog, target), target),
				action = {
					kind = if ready then "reward" else "disabled",
					text = if task.done then t("phone_tugas_claimed") else t("phone_tugas_claim"),
					onClick = function()
						Remotes.Quest_ClaimTask:FireServer(entry.id)
					end,
				},
				stripe = if ready then "claimable" elseif task.done then "owned" else nil,
			})
		end

		Kit.section(page, t("lb_title"), nextOrder(), "trophy")
		Kit.row({
			parent = page,
			order = nextOrder(),
			icon = "trophy",
			title = t("lb_title"),
			subtitle = t("kit_board_sub"),
			action = {
				kind = "secondary",
				text = t("kit_open"),
				onClick = function()
					closePhone()
					require(script.Parent.Leaderboard).open()
				end,
			},
		})
	end

	---------------------------------------------------------------- uang
	local function uangSignature(): string
		local remaining = math.floor(((player:GetAttribute("DebtDueAt") or 0) - os.time()) / 5)
		return tostring(player:GetAttribute("Rank")) .. "|" .. tostring(player:GetAttribute("NamaBaik"))
			.. "|" .. tostring(player:GetAttribute("DebtActive")) .. "|" .. tostring(player:GetAttribute("DebtOwed"))
			.. "|" .. remaining
	end

	local function renderUang(page: Instance)
		local order = 1
		local function nextOrder(): number
			order += 1
			return order
		end
		local rankId = player:GetAttribute("Rank") or "gurem"
		local namaBaik = player:GetAttribute("NamaBaik") or 50
		local maxLimit = PinjolConfig.calcLimit(rankId, namaBaik)
		local owed = player:GetAttribute("DebtOwed") or 0
		local active = player:GetAttribute("DebtActive") == true and owed > 0

		Kit.section(page, t("phone_pinjol_title"), nextOrder(), "debt")
		Kit.row({
			parent = page,
			order = nextOrder(),
			icon = "debt",
			title = t("kit_loan_limit", Strings.formatNumber(maxLimit, activeLang)),
			subtitle = if active then t("kit_loan_limit_sub") else t("phone_pinjol_clear"),
		})
		if active then
			local remaining = (player:GetAttribute("DebtDueAt") or 0) - os.time()
			Kit.row({
				parent = page,
				order = nextOrder(),
				icon = "debt",
				title = t("phone_pinjol_owed", Strings.formatNumber(owed, activeLang)),
				subtitle = t("kit_loan_active", Strings.formatNumber(owed, activeLang), clock(remaining)),
				subtitleColor = if remaining <= 0 then Theme.genteng else nil,
				value = rp(owed),
				action = {
					kind = if cash() >= owed then "primary" else "disabled",
					text = t("kit_repay"),
					onClick = function()
						Remotes.Debt_Repay:FireServer()
					end,
				},
				stripe = "risky",
			})
		else
			local minutes = math.floor(PinjolConfig.dueSeconds / 60)
			local rate = math.floor(PinjolConfig.interestRatePerHour * 100 + 0.5)
			for index, amount in { math.floor(maxLimit * 0.5), maxLimit } do
				if amount > 0 then
					local repay = math.floor(amount * (1 + PinjolConfig.adminFeePercent))
					Kit.row({
						parent = page,
						order = nextOrder(),
						icon = "debt",
						title = if index == 1 then t("kit_loan_small") else t("kit_loan_big"),
						subtitle = t("kit_loan_terms", Strings.formatNumber(repay, activeLang), minutes, rate),
						value = rp(amount),
						action = {
							kind = "risky",
							text = t("kit_borrow"),
							onClick = function()
								Remotes.Debt_Borrow:FireServer(amount)
							end,
						},
					})
				end
			end
		end
	end

	---------------------------------------------------------------- curang (cheats, bribe, Lapor)
	local function ownPlot(): number
		return player:GetAttribute("PlotIndex") or 0
	end

	local function growingTiles(): { { tile: number, crop: string } }
		local result = {}
		local mine = ownPlot()
		for _, instance in CollectionService:GetTagged("Tile") do
			if instance:GetAttribute("PlotIndex") == mine and instance:GetAttribute("State") == "growing" then
				local crop = instance:GetAttribute("Crop")
				if type(crop) == "string" then
					table.insert(result, { tile = instance:GetAttribute("TileIndex"), crop = crop })
				end
			end
		end
		table.sort(result, function(a, b)
			return a.tile < b.tile
		end)
		return result
	end

	-- Streaming-safe (docs/testing/STREAMING_AUDIT.md): neighbours come from the PlotIndex player
	-- attribute, which always replicates; the plot models may be streamed out on this client.
	local function neighborPlayers(): { { player: Player, plot: number } }
		local result = {}
		local mine = ownPlot()
		if mine == 0 then
			return result
		end
		local wanted = {}
		for _, index in { ((mine - 2) % GameConfig.plotCount) + 1, (mine % GameConfig.plotCount) + 1 } do
			wanted[index] = true
		end
		for _, other in Players:GetPlayers() do
			local plotIndex = other:GetAttribute("PlotIndex")
			if other ~= player and type(plotIndex) == "number" and wanted[plotIndex] then
				table.insert(result, { player = other, plot = plotIndex })
			end
		end
		table.sort(result, function(a, b)
			return a.plot < b.plot
		end)
		return result
	end

	local function curangSignature(): string
		local sig = tostring(player:GetAttribute("Sus")) .. "|" .. tostring(player:GetAttribute("BribePrice")) .. "|" .. tostring(cash())
		for _, tile in growingTiles() do
			sig ..= "|t" .. tile.tile .. tile.crop
		end
		for _, neighbor in neighborPlayers() do
			sig ..= "|n" .. neighbor.player.UserId
		end
		for _, entry in ITEM_ROWS do
			sig ..= "|" .. tostring(player:GetAttribute("Item_" .. entry.item))
		end
		for _, token in Evidence.getTokens() do
			sig ..= "|e" .. token.tokenId .. math.floor((token.expiresAt - os.time()) / 60)
		end
		return sig
	end

	local function renderCurang(page: Instance)
		local order = 1
		local function nextOrder(): number
			order += 1
			return order
		end
		local sus = player:GetAttribute("Sus") or 0
		Kit.row({
			parent = page,
			order = nextOrder(),
			icon = "sus",
			title = t("kit_sus_title", math.floor(sus)),
			progress = { value = sus, max = 100 },
			chip = { text = t("kit_sus_sub", LawConfig.raidChanceSus), fill = if sus >= LawConfig.raidChanceSus then Theme.genteng else Kit.color("paper2") },
			stripe = if sus >= 60 then "risky" else nil,
		})

		Kit.section(page, t("phone_cheat_title"), nextOrder(), "warning")
		local tiles = growingTiles()
		local oplosan = Cheats.list.oplosan
		if #tiles == 0 then
			Kit.empty(page, nextOrder(), "warning", t("phone_no_growing"), t("kit_no_growing_sub"))
		else
			for _, tile in tiles do
				Kit.row({
					parent = page,
					order = nextOrder(),
					icon = "crop_" .. tile.crop,
					title = t("cheat_oplosan") .. " · " .. t("crop_" .. tile.crop),
					subtitle = t("kit_oplosan_sub"),
					value = rp(oplosan.cost),
					caption = t("kit_risk", oplosan.sus),
					action = {
						kind = if cash() >= oplosan.cost then "risky" else "disabled",
						text = t("kit_cheat"),
						onClick = function()
							Remotes.Cheat_Apply:FireServer("oplosan", tile.tile)
						end,
					},
				})
			end
		end

		Kit.section(page, t("cheat_curi_air"), nextOrder(), "steal")
		local neighbors = neighborPlayers()
		if #neighbors == 0 then
			Kit.empty(page, nextOrder(), "steal", t("phone_no_neighbors"), t("kit_no_neighbors_sub"))
		else
			for _, neighbor in neighbors do
				Kit.row({
					parent = page,
					order = nextOrder(),
					icon = "garden",
					title = neighbor.player.DisplayName,
					subtitle = t("kit_steal_sub", Cheats.list.curi_air.sus),
					action2 = {
						kind = "primary",
						text = t("phone_water_short"),
						onClick = function()
							Remotes.Water_Neighbor:FireServer(neighbor.player.UserId)
						end,
					},
					action = {
						kind = "risky",
						text = t("phone_steal_short"),
						onClick = function()
							Remotes.Cheat_Apply:FireServer("curi_air", nil, neighbor.player.UserId)
						end,
					},
				})
			end
		end

		Kit.section(page, t("phone_bribe_title"), nextOrder(), "reputation")
		local price = player:GetAttribute("BribePrice") or 100
		Kit.row({
			parent = page,
			order = nextOrder(),
			icon = "reputation",
			title = t("phone_bribe_title"),
			subtitle = t("kit_bribe_sub"),
			value = rp(price),
			action = {
				kind = if cash() >= price then "risky" else "disabled",
				text = t("kit_bribe"),
				onClick = function()
					Remotes.Bribe_RT:FireServer()
				end,
			},
		})

		Kit.section(page, t("phone_tab_phone"), nextOrder(), "report")
		for _, entry in ITEM_ROWS do
			local count = player:GetAttribute("Item_" .. entry.item) or 0
			Kit.row({
				parent = page,
				order = nextOrder(),
				icon = entry.icon,
				title = t(entry.key),
				subtitle = if count > 0 then t(entry.sub) else t("kit_none_owned"),
				value = "x" .. count,
				action = {
					kind = if count > 0 then "secondary" else "disabled",
					text = t("phone_use"),
					onClick = function()
						Remotes.Item_Use:FireServer(entry.item)
					end,
				},
			})
		end
		local tokens = Evidence.getTokens()
		if #tokens == 0 then
			Kit.empty(page, nextOrder(), "evidence", t("kit_evidence_empty"), t("kit_evidence_empty_sub"))
		else
			for _, token in tokens do
				local minutes = math.max(0, math.ceil((token.expiresAt - os.time()) / 60))
				Kit.row({
					parent = page,
					order = nextOrder(),
					icon = "evidence",
					title = t("cheat_" .. token.cheatId),
					subtitle = t("kit_evidence_sub", minutes),
					action = {
						kind = "reward",
						text = t("phone_lapor"),
						onClick = function()
							Remotes.Evidence_Report:FireServer(token.tokenId)
						end,
					},
					stripe = "claimable",
				})
			end
		end
		Kit.hint(page, nextOrder(), t("phone_help"))
	end

	---------------------------------------------------------------- pages and wiring
	local signatures: { [string]: string } = {}
	local PAGES = {
		kebun = { signature = kebunSignature, render = renderKebun },
		toko = { signature = tokoSignature, render = renderToko },
		tugas = { signature = tugasSignature, render = renderTugas },
		uang = { signature = uangSignature, render = renderUang },
		curang = { signature = curangSignature, render = renderCurang },
	}

	-- Rebuilds a page only when its state signature changed, so the lists do not flicker.
	local function refreshPage(id: string, force: boolean?)
		local page = registry:get(id)
		local def = PAGES[id]
		if not page or not def then
			return
		end
		local signature = def.signature() .. "|" .. activeLang
		if not force and signatures[id] == signature then
			return
		end
		signatures[id] = signature
		local scroll = page.CanvasPosition
		clearChildren(page)
		def.render(page)
		page.CanvasPosition = scroll
	end

	local defs = {}
	for id in PAGES do
		defs[id] = {
			build = function()
				return Kit.list(content, "Page_" .. id)
			end,
			apply = function()
				refreshPage(id, true)
			end,
			destroy = function(instance: Instance)
				instance:Destroy()
				signatures[id] = nil
			end,
		}
	end
	registry = LazyPages.new(defs)

	showTab = function(id: string)
		currentTab = id
		for _, tab in TABS do
			if tab.id == id then
				titleLabel.Text = t(tab.label)
			end
		end
		paintRail()
		registry:show(id)
	end

	local function setPhoneLanguage(newLang: string)
		activeLang = newLang
		ctx.state.lang = newLang
		for _, tab in TABS do
			tabButtons[tab.id].label.Text = t(tab.label)
		end
		if root.Visible then
			showTab(currentTab)
			refreshPage(currentTab, true)
		end
	end

	settings.Activated:Connect(function()
		Audio.play("ui_click")
		local nextLang = if activeLang == "id" then "en" else "id"
		Hud.setLanguage(nextLang)
		setPhoneLanguage(nextLang)
		Theme.toast(t("kit_settings_lang"))
	end)

	local function open(tabId: string?)
		Audio.play("ui_open")
		root.Visible = true
		toggle.Visible = false
		applyLayout()
		Kit.open(card)
		showTab(tabId or currentTab)
	end

	close.Activated:Connect(closePhone)
	-- WORK_QUEUE item 21: B/Escape closes the phone; selecting it focuses the X button.
	NavBridge.register("phone", {
		root = root,
		default = close,
		onClose = closePhone,
	})
	root.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1) and input.Position then
			local cardPos = card.AbsolutePosition
			local cardSize = card.AbsoluteSize
			local p = input.Position
			local inside = p.X >= cardPos.X and p.X <= cardPos.X + cardSize.X
				and p.Y >= cardPos.Y and p.Y <= cardPos.Y + cardSize.Y
			if not inside then
				closePhone()
			end
		end
	end)

	local function refreshOpen()
		cashText.Text = rp(cash())
		if root.Visible then
			refreshPage(currentTab)
		end
	end
	Evidence.onChanged(refreshOpen)
	player.AttributeChanged:Connect(refreshOpen)
	ReplicatedStorage.AttributeChanged:Connect(refreshOpen)
	-- Once a second: timers (restock, loan due, evidence) and tiles changing state.
	task.spawn(function()
		while true do
			task.wait(1)
			refreshOpen()
		end
	end)

	return open, setPhoneLanguage
end

-- Only the menu button exists at mount; the panel is built by the first tap on it.
function Phone.mount(initialLang: string?)
	local state = { lang = if initialLang == "en" then "en" else "id" }
	local Hud = require(script.Parent.Hud)
	local t = function(key: string, ...: any): string
		return Strings.get(state.lang, key, ...)
	end

	-- Above the HUD (DisplayOrder 10) so the scrim covers the goal card and the stat pills.
	local gui = Theme.screenGui("Phone", 20)
	gui.IgnoreGuiInset = true

	-- The menu button, top right: the phone picture over its name. Hidden while the panel is open.
	local toggle = Theme.new("TextButton", {
		Name = "PhoneButton",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(56, 64),
		BackgroundColor3 = Theme.ink,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Text = "",
		Parent = gui,
	}, {
		Theme.corner(nil, 12),
		Theme.new("UIStroke", { Color = Theme.inkSoft, Thickness = 2 }),
	})
	local lit = Theme.new("Frame", {
		Name = "LitScreen",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -8, 1, -8),
		BackgroundColor3 = Theme.malam,
		BorderSizePixel = 0,
		Parent = toggle,
	}, {
		Theme.corner(nil, 8),
		Theme.new("UIGradient", { Color = ColorSequence.new(Theme.malam, Theme.indigo), Rotation = 90 }),
	})
	Icons.make("phone", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 3),
		Size = UDim2.fromScale(0.8, 0.6),
		Parent = lit,
	})
	local litLabel = Theme.label({
		Name = "Label",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -2),
		Size = UDim2.new(1, 0, 0, 16),
		Text = t("hud_phone"),
		Font = Theme.displayFont,
		TextColor3 = Theme.paper,
		TextScaled = false,
		TextWrapped = false,
		Parent = lit,
	})
	litLabel.TextSize = 14

	local ensureBuilt = LazyPages.once(buildDevice)
	local openDevice: ((string?) -> ())? = nil
	local setBuiltLanguage: ((string) -> ())? = nil

	local function ensure()
		if not openDevice then
			openDevice, setBuiltLanguage = ensureBuilt({ gui = gui, toggle = toggle, state = state })
		end
	end

	local function setLanguage(newLang: string)
		state.lang = newLang
		litLabel.Text = t("hud_phone")
		if setBuiltLanguage then
			setBuiltLanguage(newLang)
		end
	end
	setPhoneLanguageFn = setLanguage
	Hud.onLanguageChanged = function(newLang: string)
		if state.lang ~= newLang then
			setLanguage(newLang)
		end
	end

	openTabFn = function(tabId: string)
		ensure();
		(openDevice :: (string?) -> ())(tabId)
	end
	toggle.Activated:Connect(function()
		ensure();
		(openDevice :: (string?) -> ())(nil)
	end)
end

return Phone
