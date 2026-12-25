-- Phone ("HP Juragan"): the one menu panel of the game, redesigned per DECISIONS D20
-- (docs/v2/visual/UI_REDESIGN_PLAN.md). A full-height paper panel with a night-blue header and a
-- tab rail: Kebun, Toko, Tugas, Uang, Curang. Every list is built from UI/Kit rows, so sizes and
-- button colours mean the same thing on every tab. All actions are requests; the server re-checks
-- distance, ownership and money.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Cheats = require(Shared.Config.Cheats)
local CosmeticsConfig = require(Shared.Config.Cosmetics)
local Crops = require(Shared.Config.Crops)
local GameConfig = require(Shared.Config.Game)
local LawConfig = require(Shared.Config.Law)
local ToolsConfig = require(Shared.Config.Tools)
local MesinConfig = require(Shared.Config.Mesin)
local PetakLayout = require(Shared.PetakLayout)
local WorkerConfig = require(Shared.Config.Worker)
local PinjolConfig = require(Shared.Config.Pinjol)
local QuestsConfig = require(Shared.Config.Quests)
local PesananConfig = require(Shared.Config.Pesanan)
local Strings = require(Shared.Strings)
local Visuals = require(Shared.Config.Visuals)
local Remotes = require(Shared.Remotes)
local Produce = require(Shared.Produce)
local Tiers = require(Shared.Config.Tiers)
local Audio = require(script.Parent.Parent.Audio)
local ClientState = require(script.Parent.Parent.State)
local NavBridge = require(script.Parent.NavBridge)

local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Kelola = require(script.Parent.Kelola)
local Tas = require(script.Parent.Tas)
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
-- Opens the Toko on one of its pages ("bibit", "alat", "mesin", "dekor"): the shops of the Pasar (UI/Lapak).
local tokoPageFn: ((string) -> ())? = nil
function Phone.openToko(page: string)
	Phone.openTab("toko")
	if tokoPageFn then
		tokoPageFn(page)
	end
end

function Phone.openTab(tabId: string)
	if openTabFn then
		openTabFn(tabId)
	end
end

-- Opens the bag (UI/Tas, a window of its own) on one shelf.
local closeFn: (() -> ())? = nil
function Phone.openTas(which: string, box: string?)
	if closeFn then
		closeFn()
	end
	Tas.show(which, box)
end

local kebunPageFn: ((string) -> ())? = nil
-- For the playtest driver, which cannot tap (docs/testing/HARNESS.md): "kebun:upgrade", "kebun:lahan:5", "tas:karung:<key>".
local function openForTest(path: string)
	local parts = string.split(path, ":")
	if parts[1] == "tas" then
		Phone.openTas(parts[2], parts[3])
		return
	end
	Phone.openTab(parts[1])
	if parts[1] == "kebun" and kebunPageFn and parts[2] then
		Kelola.pick(tonumber(parts[3]) or 1)
		kebunPageFn(parts[2])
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
	local pad = Kit.size("pad")

	-- "Pasar Pagi + bold" chrome (designer pick 2026-12-11, mockups/toko_bold_v4.html): a dark top
	-- strip (money, clock, Sus meter, settings), a green field, a rail of chunky tiles, and a
	-- tilted wooden title board with a red close button.
	local BOLD = Visuals.kit.bold
	local stripH = if mode == "compact" then 44 else 52
	local railW = BOLD.railTile + 28
	local signH = if mode == "compact" then 50 else 60

	-- v9.1: a bamboo frame only at the panel edge (behind the card, 8 px wider on each side).
	local bamboo = Theme.new("Frame", {
		Name = "BambooFrame",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Kit.boldColor("bamboo"),
		BorderSizePixel = 0,
		Parent = root,
	}, {
		Theme.corner(nil, Visuals.kit.bold.panelRadius + 6),
		Theme.new("UIStroke", { Color = Theme.ink, Thickness = 3 }),
		Theme.new("UIGradient", {
			Color = ColorSequence.new(Kit.boldColor("bamboo"), Kit.boldColor("bambooDeep")),
			Rotation = 90,
		}),
	})
	local shadow = Theme.new("Frame", {
		Name = "CardShadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.ink,
		BorderSizePixel = 0,
		Parent = root,
	}, { Theme.corner(nil, 22) })
	local card = Theme.new("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Kit.boldColor("paper"),
		BorderSizePixel = 0,
		ClipsDescendants = false,
		Parent = root,
	}, {
		Theme.corner(nil, 22),
		Theme.new("UIStroke", { Color = Theme.ink, Thickness = BOLD.panelStroke }),
	})

	-- The panel keeps its kit size and shrinks only when the screen is smaller.
	local function applyLayout()
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1365, 768)
		local w = math.min(Kit.size("panelW"), viewport.X - 2 * pad - 8)
		local h = math.min(Kit.size("panelH"), viewport.Y - 2 * 8 - BOLD.panelShadow)
		card.Size = UDim2.fromOffset(w, h)
		shadow.Size = card.Size
		shadow.Position = UDim2.new(0.5, 0, 0.5, BOLD.panelShadow)
		bamboo.Size = UDim2.fromOffset(w + 16, h + 16)
	end
	applyLayout()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
	end

	-- Top strip.
	local strip = Theme.new("Frame", {
		Name = "Strip",
		Size = UDim2.new(1, 0, 0, stripH),
		BackgroundColor3 = Theme.ink,
		BorderSizePixel = 0,
		Parent = card,
	}, { Theme.corner(nil, 22) })
	Theme.new("Frame", {
		Name = "StripFoot",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundColor3 = Theme.ink,
		BorderSizePixel = 0,
		Parent = strip,
	})
	-- v9.1 batik ribbon under the strip: a generic geometric band (alternating stripes only; no
	-- Parang, Kawung or other court motifs).
	local batik = Theme.new("Frame", {
		Name = "Batik",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = Kit.boldColor("batik"),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 2,
		Parent = strip,
	}, {
		Theme.new("UIStroke", { Color = Theme.ink, Thickness = 2 }),
	})
	for index = 0, 120 do
		Theme.new("Frame", {
			Position = UDim2.fromOffset(index * 12, 0),
			Size = UDim2.fromOffset(6, 8),
			BackgroundColor3 = Kit.boldColor("batikDeep"),
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = batik,
		})
	end
	-- Money: a cream pill with a gold ring and a big coin.
	-- Left group: money pill, then the clock chip right next to it (audit: the clock floated alone).
	local leftGroup = Theme.new("Frame", {
		Name = "Left",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, pad, 0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, stripH - 14),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = strip,
	}, {
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local cashPill = Theme.new("Frame", {
		Name = "Cash",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, stripH - 14),
		BackgroundColor3 = Kit.boldColor("cream"),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = leftGroup,
	}, {
		Theme.corner(nil, 999),
		Theme.new("UIStroke", { Color = Kit.boldColor("coin"), Thickness = 3 }),
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Theme.new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 12) }),
	})
	Kit.coin(stripH - 22, { LayoutOrder = 1, Parent = cashPill })
	local cashText = Kit.text("rowTitle", {
		Name = "Label",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		Text = rp(cash()),
		TextTruncate = Enum.TextTruncate.None,
		ZIndex = 2,
		Parent = cashPill,
	})
	cashText.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
	local clockLabel = Kit.text("rowTitle", {
		Name = "Clock",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, stripH - 20),
		Text = "",
		TextColor3 = Kit.boldColor("cream"),
		TextTruncate = Enum.TextTruncate.None,
		BackgroundTransparency = 0,
		BackgroundColor3 = Kit.boldColor("susTrack"),
		Parent = leftGroup,
	})
	Theme.corner(clockLabel, Visuals.kit.bold.buttonRadius)
	Theme.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = clockLabel })
	clockLabel.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)

	local iconSize = stripH - 8
	local settings = Instance.new("TextButton")
	settings.Name = "Settings"
	settings.AnchorPoint = Vector2.new(1, 0.5)
	settings.Position = UDim2.new(1, -pad, 0.5, 0)
	settings.Size = UDim2.fromOffset(math.max(44, iconSize), math.max(44, iconSize))
	settings.BackgroundTransparency = 1
	settings.Text = ""
	settings.Parent = strip
	Kit.plainSelection(settings)
	Icons.make("settings", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.7, 0.7),
		Parent = settings,
	})

	-- Sus meter: "Sus 34 dari 100", an orange bar with the raid mark, "razia 80".
	local susBox = Theme.new("Frame", {
		Name = "Sus",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(pad + math.max(44, iconSize) + 8), 0.5, 0),
		Size = UDim2.fromOffset(if mode == "compact" then 300 else 360, stripH - 12),
		BackgroundTransparency = 1,
		Parent = strip,
	}, {
		Theme.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	Icons.make("sus", { LayoutOrder = 1, Size = UDim2.fromOffset(22, 22), Parent = susBox })
	local susText = Kit.text("caption", {
		Name = "Text",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		Text = "",
		TextColor3 = Kit.boldColor("sus"),
		TextTruncate = Enum.TextTruncate.None,
		Parent = susBox,
	})
	susText.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
	local susTrack = Theme.new("Frame", {
		Name = "Track",
		LayoutOrder = 3,
		Size = UDim2.fromOffset(if mode == "compact" then 80 else 110, 14),
		BackgroundColor3 = Kit.boldColor("susTrack"),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = susBox,
	}, {
		Theme.corner(nil, 999),
		Theme.new("UIStroke", { Color = Kit.boldColor("cream"), Thickness = 2 }),
	})
	local susFill = Theme.new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Kit.boldColor("sus"),
		BorderSizePixel = 0,
		Parent = susTrack,
	})
	Theme.new("Frame", {
		Name = "RaidMark",
		Position = UDim2.new(LawConfig.raidChanceSus / 100, -1, 0, 0),
		Size = UDim2.new(0, 3, 1, 0),
		BackgroundColor3 = Kit.boldColor("risky"),
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = susTrack,
	})
	local raidText = Kit.text("caption", {
		Name = "Raid",
		LayoutOrder = 4,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		Text = t("kit_sus_raid", LawConfig.raidChanceSus),
		TextColor3 = Color3.fromHex("ff8a7a"),
		TextTruncate = Enum.TextTruncate.None,
		Parent = susBox,
	})
	raidText.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)

	local function updateStrip()
		cashText.Text = rp(cash())
		local sus = math.floor(player:GetAttribute("Sus") or 0)
		susText.Text = t("kit_sus_title", sus)
		susFill.Size = UDim2.fromScale(math.clamp(sus / 100, 0, 1), 1)
		local hours = game:GetService("Lighting").ClockTime
		clockLabel.Text = t("kit_clock", string.format("%02d.%02d", math.floor(hours), math.floor((hours % 1) * 60)))
	end

	-- Rail: chunky cream tiles; the active one is yellow, larger, with a cream halo.
	local rail = Theme.new("Frame", {
		Name = "Rail",
		Position = UDim2.fromOffset(0, stripH),
		Size = UDim2.new(0, railW, 1, -stripH),
		BackgroundTransparency = 1,
		Parent = card,
	}, {
		Theme.new("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, if mode == "compact" then 4 else 12),
		}),
	})

	-- Content: the title board with the close button, then the page.
	local signRow = Theme.new("Frame", {
		Name = "SignRow",
		Position = UDim2.fromOffset(railW, stripH + 4),
		Size = UDim2.new(1, -(railW + pad), 0, signH),
		BackgroundTransparency = 1,
		Parent = card,
	})
	local sign = Kit.woodSign(t("phone_title"), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = signRow,
	})
	local titleLabel = (sign:FindFirstChild("Board") :: Frame):FindFirstChild("Text") :: TextLabel
	local closeHolder, close = Kit.boldButton("risky", {
		Name = "Close",
		Text = "X",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(48, 48),
		Parent = signRow,
	})
	close.BackgroundColor3 = Kit.boldColor("genteng")
	close.TextColor3 = Kit.boldColor("cream")
	closeHolder.Name = "CloseHolder"

	local content = Theme.new("Frame", {
		Name = "Content",
		Position = UDim2.fromOffset(railW, stripH + signH + 8),
		Size = UDim2.new(1, -(railW + pad), 1, -(stripH + signH + 14)),
		BackgroundTransparency = 1,
		Parent = card,
	})

	local tabButtons: { [string]: { button: TextButton, label: TextLabel, holder: Frame, badge: TextLabel? } } = {}
	local currentTab = "kebun"
	local registry: any
	local showTab: (string) -> ()

	local tileSize = if mode == "compact" then 54 else BOLD.railTile
	for order, tab in TABS do
		local holder = Theme.new("Frame", {
			Name = "TabHolder_" .. tab.id,
			LayoutOrder = order,
			Size = UDim2.fromOffset(tileSize, tileSize + 4),
			BackgroundTransparency = 1,
			Parent = rail,
		})
		Theme.new("Frame", {
			Name = "Shadow",
			Position = UDim2.fromOffset(0, 4),
			Size = UDim2.fromOffset(tileSize, tileSize),
			BackgroundColor3 = Theme.ink,
			BorderSizePixel = 0,
			Parent = holder,
		}, { Theme.corner(nil, 16) })
		local risky = tab.id == "curang"
		local button = Instance.new("TextButton")
		button.Name = "Tab_" .. tab.id
		button.Size = UDim2.fromOffset(tileSize, tileSize)
		button.BackgroundColor3 = if risky then Kit.boldColor("genteng") else Kit.boldColor("cream")
		button.BorderSizePixel = 0
		button.AutoButtonColor = true
		button.Text = ""
		button.ZIndex = 2
		button.Parent = holder
		Kit.plainSelection(button)
		Theme.corner(button, 16)
		Theme.new("UIStroke", { Name = "Ink", Color = Theme.ink, Thickness = 3, Parent = button })
		Icons.make(tab.icon, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 4),
			Size = UDim2.new(1, -28, 1, -28),
			ZIndex = 3,
			Parent = button,
		})
		local label = Kit.text("caption", {
			Name = "Label",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 1, 1, -2),
			Size = UDim2.new(1, -2, 0, 14),
			Text = t(tab.label),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = if risky then Kit.boldColor("cream") else Theme.ink,
			ZIndex = 3,
			Parent = button,
		})
		label.TextSize = Kit.typeSize("caption")
		label.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
		local badge: TextLabel? = nil
		if tab.id == "tugas" then
			local b = Kit.text("caption", {
				Name = "Badge",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -2, 0, 2),
				Size = UDim2.fromOffset(22, 22),
				Text = "",
				TextXAlignment = Enum.TextXAlignment.Center,
				TextColor3 = Kit.boldColor("ring"),
				BackgroundTransparency = 0,
				BackgroundColor3 = Kit.boldColor("risky"),
				Visible = false,
				ZIndex = 6,
				Parent = button,
			})
			b.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
			Theme.corner(b, 11)
			Theme.new("UIStroke", { Color = Theme.ink, Thickness = 2, Parent = b })
			badge = b
		end
		tabButtons[tab.id] = { button = button, label = label, holder = holder, badge = badge }
		button.Activated:Connect(function()
			Audio.play("ui_click")
			showTab(tab.id)
		end)
	end

	-- The rail centres its tabs, so tabs taller than it spill up over the balance: size them to fit.
	local function fitRail()
		local height = rail.AbsoluteSize.Y
		if height <= 0 then
			return
		end
		local gap = if mode == "compact" then 4 else 12
		local size = Visuals.fitTile(height - 8, #TABS, gap, tileSize)
		for _, refs in tabButtons do
			refs.holder.Size = UDim2.fromOffset(size, size + 4)
			refs.button.Size = UDim2.fromOffset(size, size)
			local drop = refs.holder:FindFirstChild("Shadow") :: Frame?
			if drop then
				drop.Size = UDim2.fromOffset(size, size)
			end
		end
	end
	rail:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRail)
	fitRail()

	local function paintRail()
		for id, refs in tabButtons do
			local selected = id == currentTab
			local risky = id == "curang"
			refs.button.BackgroundColor3 = if selected and not risky
				then Kit.boldColor("take")
				elseif risky then Kit.boldColor("genteng")
				else Kit.boldColor("cream")
			refs.button.AutoButtonColor = not selected
			local scale = refs.holder:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
			scale.Scale = if selected then 1.1 else 1
			scale.Parent = refs.holder
			-- The cream halo: a rounded frame just outside the tile, behind it.
			local halo = refs.holder:FindFirstChild("Halo") :: Frame?
			if not halo then
				local h = Instance.new("Frame")
				h.Name = "Halo"
				h.Position = UDim2.fromOffset(-5, -5)
				h.Size = UDim2.new(1, 10, 1, 6)
				h.BackgroundColor3 = Kit.boldColor("cream")
				h.BorderSizePixel = 0
				h.ZIndex = 0
				h.Parent = refs.holder
				Theme.corner(h, 20)
				halo = h
			end
			(halo :: Frame).Visible = selected
		end
	end

	-- Tugas badge: claimable quests plus an unclaimed daily login.
	local function updateBadge()
		local refs = tabButtons.tugas
		if not refs or not refs.badge then
			return
		end
		local count = if player:GetAttribute("LoginClaimed") == true then 0 else 1
		local qData = ClientState.get("quests") or {}
		for _, task in qData.tasks or {} do
			if not task.done and (task.progress or 0) >= (task.target or 1) then
				count += 1
			end
		end
		refs.badge.Text = tostring(count)
		refs.badge.Visible = count > 0
	end

	-- The HUD hides while the panel is open, so its pills do not peek out beside the panel.
	local function setHudShown(shown: boolean)
		local hudGui = gui.Parent and gui.Parent:FindFirstChild("Hud")
		if hudGui and hudGui:IsA("ScreenGui") then
			hudGui.Enabled = shown
		end
	end

	local function closePhone()
		Audio.play("ui_close")
		root.Visible = false
		registry:closeAll()
		toggle.Visible = true
		setHudShown(true)
	end

	---------------------------------------------------------------- kebun
	local kebunSub = "lahan" -- lahan | upgrade | buruh | harga
	local refreshPage: (string, boolean?) -> ()
	kebunPageFn = function(page: string)
		kebunSub = page
		refreshPage("kebun", true)
	end
	local pageCtx = {
		t = t,
		rp = rp,
		compact = mode == "compact",
		refresh = function()
			refreshPage(currentTab, true)
		end,
		upgrades = function()
			kebunSub = "upgrade"
			refreshPage("kebun", true)
		end,
	}

	local function kebunSignature(): string
		if kebunSub == "lahan" or kebunSub == "upgrade" then
			return Kelola.signature(kebunSub)
		end
		local sig = kebunSub
			.. "|"
			.. tostring(player:GetAttribute("WorkerActive"))
			.. "|"
			.. tostring(cash() >= WorkerConfig.hireCost)
			.. "|"
			.. tostring(player:GetAttribute("Rank"))
		for _, job in WorkerConfig.jobOrder do
			local untilAt = player:GetAttribute("WorkerUntil_" .. job) or 0
			sig ..= "|" .. tostring(untilAt > os.time())
		end
		for _, cropId in Crops.order do
			sig ..= "|" .. tostring(ReplicatedStorage:GetAttribute("Market_" .. cropId))
		end
		return sig
	end

	local function renderHarga(page: Instance, nextOrder: () -> number)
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
					fill = if trend == "up"
						then Kit.color("buy")
						elseif trend == "down" then Kit.color("risky")
						else Kit.color("paper2"),
				},
				stripe = if trend == "up" then "owned" else nil,
			})
		end
	end

	local function renderKebun(page: Instance)
		local order = 1
		local function nextOrder(): number
			order += 1
			return order
		end
		Kit.capsules(
			page,
			nextOrder(),
			{
				{ id = "lahan", text = t("kelola_sub_lahan") },
				{ id = "upgrade", text = t("kelola_sub_upgrade") },
				{ id = "buruh", text = t("phone_buruh") },
				{ id = "harga", text = t("kelola_sub_harga") },
			},
			kebunSub,
			function(id: string)
				Audio.play("ui_click")
				kebunSub = id
				refreshPage("kebun", true)
			end
		)
		if kebunSub == "lahan" then
			Kelola.renderLahan(page, pageCtx, nextOrder())
			return
		elseif kebunSub == "upgrade" then
			Kelola.renderUpgrade(page, pageCtx, nextOrder())
			return
		elseif kebunSub == "harga" then
			renderHarga(page, nextOrder)
			return
		end

		Kit.section(page, t("phone_buruh"), nextOrder(), "worker")
		for _, job in WorkerConfig.jobOrder do
			local def = WorkerConfig.jobs[job]
			local untilAt = if job == "panen"
				then (if player:GetAttribute("WorkerActive") then player:GetAttribute("WorkerUntil") or 0 else 0)
				else player:GetAttribute("WorkerUntil_" .. job) or 0
			local working = if job == "panen" then player:GetAttribute("WorkerActive") == true else untilAt > os.time()
			local locked = def.rank ~= nil and not hasRank(def.rank)
			local short = WorkerConfig.hireCost - cash()
			local subtitle = t("kit_worker_" .. job)
			if working then
				subtitle = t("phone_buruh_active", os.date("%H:%M", untilAt))
			elseif not locked and short > 0 then
				subtitle = t("kit_need_cash", Strings.formatNumber(short, activeLang))
			end
			Kit.row({
				parent = page,
				order = nextOrder(),
				icon = "hat",
				title = t("buruh_" .. job),
				subtitle = subtitle,
				subtitleColor = if not working and not locked and short > 0 then Kit.boldColor("alert") else nil,
				value = if working then nil else rp(WorkerConfig.hireCost),
				action = if working
					then nil
					elseif locked then { kind = "locked", text = t("rank_" .. def.rank) }
					else {
						kind = if short > 0 then "disabled" else "primary",
						text = t("kit_hire"),
						onClick = function()
							Remotes.Worker_Hire:FireServer(job)
						end,
					},
				stripe = if working then "owned" else nil,
			})
		end
	end

	---------------------------------------------------------------- toko
	local function stockOf(cropId: string): number?
		local value = player:GetAttribute("ShopStock_" .. cropId)
		return if type(value) == "number" then value else nil
	end

	local function tokoSignature(): string
		local sig = tostring(cash()) .. "|" .. tostring(player:GetAttribute("Rank")) .. "|"
		for _, cropId in Crops.order do
			sig ..= "|" .. tostring(stockOf(cropId))
		end
		for _, lineId in ToolsConfig.order do
			sig ..= "|" .. tostring(player:GetAttribute("Tool_" .. lineId))
		end
		for _, lineId in MesinConfig.order do
			sig ..= "|" .. tostring(player:GetAttribute("Mesin_" .. lineId))
			sig ..= tostring(player:GetAttribute("MesinOff_" .. lineId))
		end
		for itemId in CosmeticsConfig.list do
			sig ..= "|" .. tostring(player:GetAttribute("Cosmetic_" .. itemId))
		end
		for _, slot in CosmeticsConfig.slots do
			sig ..= "|" .. tostring(player:GetAttribute("Pakai_" .. slot))
		end
		local restockAt = player:GetAttribute("ShopRestockAt")
		if type(restockAt) == "number" then
			sig ..= "|" .. math.floor((restockAt - os.time()) / 10)
		end
		return sig
	end

	local tokoSub = "bibit"
	tokoPageFn = function(page: string)
		tokoSub = page
		refreshPage("toko", true)
	end

	-- A paper sheet on the green field for list content (Alat, Dekor and the other tabs).
	local function paperSheet(parent: Instance, order: number): Frame
		local sheet = Theme.new("Frame", {
			Name = "Sheet",
			LayoutOrder = order,
			Size = UDim2.new(1, -6, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Theme.paper,
			BorderSizePixel = 0,
			Parent = parent,
		}, {
			Theme.corner(nil, 16),
			Theme.new("UIStroke", { Color = Theme.ink, Thickness = 3 }),
			Theme.new(
				"UIListLayout",
				{ SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, Kit.size("rowGap")) }
			),
			Theme.new("UIPadding", {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 12),
			}),
		})
		return sheet
	end

	-- One row per line of machines: what stands there now, what comes next, and a switch for what works by itself.
	local function renderMesin(page: Instance, nextOrder: () -> number)
		local sheet = paperSheet(page, nextOrder())
		Kit.section(sheet, t("kit_sub_mesin"), nextOrder(), "tools")
		Kit.hint(sheet, nextOrder(), t("kit_mesin_hint"))
		for _, lineId in MesinConfig.order do
			local line = MesinConfig.list[lineId]
			local ownedId = player:GetAttribute("Mesin_" .. lineId)
			local level = MesinConfig.level(lineId, ownedId)
			local owned, nextTier = line.tiers[level], MesinConfig.next(lineId, ownedId)
			local shown = nextTier or owned
			local subtitle, action = t("mesin_info_" .. shown.id), nil
			local subtitleColor: Color3? = nil
			if nextTier and not hasRank(nextTier.rank) then
				action = { kind = "locked", text = t("rank_" .. nextTier.rank) }
			elseif nextTier and nextTier.vehicle and not player:GetAttribute("Punya_" .. nextTier.vehicle) then
				subtitle = t("kit_mesin_vehicle", "@garasi_" .. nextTier.vehicle)
				action = { kind = "locked", text = "UBENGKEL" }
			elseif nextTier then
				local short = nextTier.cost - cash()
				if short > 0 then
					subtitle ..= ". " .. t("kit_need_cash", Strings.formatNumber(short, activeLang))
					subtitleColor = Kit.boldColor("alert")
				end
				action = {
					kind = if short > 0 then "disabled" else "primary",
					text = t("kit_buy"),
					onClick = function()
						Remotes.Mesin_Buy:FireServer(lineId)
					end,
				}
			end
			local action2 = nil
			if MesinConfig.isAutomatic(owned) then
				action2 = {
					kind = "secondary",
					text = if player:GetAttribute("MesinOff_" .. lineId)
						then t("kit_mesin_start")
						else t("kit_mesin_stop"),
					onClick = function()
						Remotes.Mesin_Toggle:FireServer(lineId)
					end,
				}
			end
			Kit.row({
				parent = sheet,
				order = nextOrder(),
				icon = line.icon,
				title = if nextTier
					then t("mesin_tier_" .. nextTier.id)
					else t("mesin_tier_" .. owned.id) .. " · " .. t("phone_tool_max"),
				subtitle = subtitle,
				subtitleColor = subtitleColor,
				value = if nextTier then rp(nextTier.cost) else nil,
				action = action,
				action2 = action2,
				stripe = if lineId == "semprot" then "risky" elseif not nextTier then "owned" else nil,
			})
		end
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

		local subs = {
			{ id = "bibit", text = t("kit_sub_bibit") },
			{ id = "alat", text = t("phone_alat") },
			{ id = "dekor", text = t("phone_tab_dekor") },
		}
		-- Machines appear with the rank that can buy the first one, so the first session keeps its three buttons.
		if MesinConfig.enabled and hasRank("petani") then
			table.insert(subs, 3, { id = "mesin", text = t("kit_sub_mesin") })
		end
		Kit.capsules(page, nextOrder(), subs, tokoSub, function(id: string)
			Audio.play("ui_click")
			tokoSub = id
			refreshPage("toko", true)
		end)

		if tokoSub == "bibit" then
			-- v9.1 plank cards (mockups/menu_v9_1_toko.html): 3 columns on a landscape phone, 4 on
			-- desktop. Every number comes from Config/Crops, the market multiplier and the shop stock.
			local compact = mode == "compact"
			local columns = if compact then 3 else 4
			local grid = Theme.new("Frame", {
				Name = "Grid",
				LayoutOrder = nextOrder(),
				Size = UDim2.new(1, -6, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Parent = page,
			}, {
				Theme.new("UIGridLayout", {
					CellSize = UDim2.new(1 / columns, -6, 0, if compact then 204 else 214),
					CellPadding = UDim2.fromOffset(6, 8),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
				Theme.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 4) }),
			})

			-- Bu Warung's pick: the affordable, stocked, unlocked seed with the best profit per minute.
			local pick: string? = nil
			local bestRate = -math.huge
			local nearest: string? = nil
			local nearestShort = math.huge
			for _, cropId in Crops.order do
				local crop = Crops.list[cropId]
				local stock = stockOf(cropId)
				if hasRank(crop.rank) and stock and stock > 0 then
					local short = crop.seedCost - money
					if short <= 0 then
						local mult = ReplicatedStorage:GetAttribute("Market_" .. cropId) or 1
						local rate = (crop.sellPrice * mult - crop.seedCost) / math.max(1, crop.growSeconds)
						if rate > bestRate then
							bestRate = rate
							pick = cropId
						end
					elseif short < nearestShort then
						nearestShort = short
						nearest = cropId
					end
				end
			end

			for index, cropId in Crops.order do
				local crop = Crops.list[cropId]
				local stock = stockOf(cropId)
				local unlocked = hasRank(crop.rank)
				local multiplier = ReplicatedStorage:GetAttribute("Market_" .. cropId) or 1
				local percent = math.floor((multiplier - 1) * 100 + 0.5)
				local up = multiplier > 1.02
				local sellNow = Strings.formatNumber(math.floor(crop.sellPrice * multiplier + 0.5), activeLang)
				local short = crop.seedCost - money
				local price = Strings.formatNumber(crop.seedCost, activeLang)
				local seedCard: { [string]: any } = {
					parent = grid,
					order = index,
					tilt = if index % 2 == 0 then 1 else -1,
					name = t("crop_" .. cropId),
					icon = "crop_" .. cropId,
					info = { coin = t("kit_sell_about", sellNow), clock = clock(crop.growSeconds) },
				}
				if not unlocked then
					seedCard.state = "locked"
					seedCard.badge = {
						text = t("kit_rank_badge", t("rank_" .. crop.rank)),
						icon = "lock",
						fill = "plankLocked",
						ink = "cream",
					}
					seedCard.note = t("kit_rank_note")
					seedCard.info = nil
					seedCard.button = { text = t("kit_locked_caps") }
				elseif stock == nil then
					seedCard.state = "closed"
					seedCard.badge = { text = t("kit_not_today"), fill = "closed", ink = "cream" }
					seedCard.button = { text = t("kit_closed_caps") }
				elseif stock <= 0 then
					seedCard.state = "closed"
					seedCard.badge = { text = t("kit_soldout_badge"), fill = "closed", ink = "cream" }
					seedCard.button = { text = t("kit_restock_caps", restockIn) }
				elseif short > 0 then
					seedCard.state = "short"
					seedCard.badge = {
						text = t("kit_short_badge", Strings.formatNumber(short, activeLang)),
						icon = "cash",
						fill = "cardBody",
						ink = "short",
					}
					seedCard.button = { price = price }
				else
					seedCard.state = "buy"
					seedCard.pick = cropId == pick
					if seedCard.pick then
						seedCard.badge = {
							text = if up then t("kit_pick_up", percent) else t("kit_pick_badge"),
							icon = "reputation",
							fill = "pickRing",
						}
					elseif up then
						seedCard.badge = { text = t("kit_trend_up", percent), icon = "price", fill = "up" }
					end
					seedCard.button = {
						price = price,
						onClick = function()
							Remotes.Shop_BuySeed:FireServer(cropId, 1)
						end,
					}
				end
				Kit.plankCard(seedCard :: any)
			end

			local line
			if pick then
				line = t("kit_warung_pick", rp(money), t("crop_" .. pick))
				if nearest then
					line ..= " " .. t(
						"kit_warung_save",
						t("crop_" .. nearest),
						Strings.formatNumber(nearestShort, activeLang)
					)
				end
			elseif nearest then
				line = t("kit_warung_save", t("crop_" .. nearest), Strings.formatNumber(nearestShort, activeLang))
			else
				line = t("kit_warung_idle", restockIn)
			end
			Kit.speech(page, nextOrder(), t("kit_bu_warung"), line, "hat")
		elseif tokoSub == "alat" then
			local sheet = paperSheet(page, nextOrder())
			Kit.section(sheet, t("phone_alat"), nextOrder(), "tools")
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
						subtitle = t(
							if nextTier.siram then "kit_tool_siram" else "kit_tool_grow",
							name,
							math.floor((nextTier.grow - 1) * 100 + 0.5)
						)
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
							subtitleColor = Kit.boldColor("alert")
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
					parent = sheet,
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
		elseif tokoSub == "mesin" then
			renderMesin(page, nextOrder)
		else
			local sheet = paperSheet(page, nextOrder())
			Kit.section(sheet, t("phone_tab_dekor"), nextOrder(), "hat")
			for _, itemId in CosmeticsConfig.order do
				local item = CosmeticsConfig.list[itemId]
				local owned = player:GetAttribute("Cosmetic_" .. itemId) == true
				local worn = player:GetAttribute("Pakai_" .. item.slot) == itemId
				local action, subtitle
				if not owned then
					local short = item.price - money
					subtitle = if short > 0
						then t("kit_need_cash", Strings.formatNumber(short, activeLang))
						else t("cosmetic_note_" .. itemId)
					action = {
						kind = if short > 0 then "disabled" else "primary",
						text = t("kit_buy"),
						onClick = function()
							Remotes.Cosmetic_Buy:FireServer(itemId)
						end,
					}
				elseif worn then
					subtitle = t("kit_worn")
					action = {
						kind = "secondary",
						text = t("phone_cosmetic_unequip"),
						onClick = function()
							Remotes.Cosmetic_Equip:FireServer(itemId)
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
					parent = sheet,
					order = nextOrder(),
					icon = CosmeticsConfig.icon(itemId),
					title = t("cosmetic_" .. itemId),
					subtitle = subtitle,
					value = if owned then nil else rp(item.price),
					action = action,
					stripe = if worn then "owned" else nil,
				})
			end
		end
	end

	---------------------------------------------------------------- tugas
	-- How many items the player could send on one order right now: common, clean, raw or processed as asked.
	local function orderStock(order): number
		local gudang = ClientState.get("gudang")
		local total = 0
		for _, sack in { gudang and gudang.stacks or {}, ClientState.get("produce") or {} } do
			for _, stack in sack do
				if
					stack.crop == order.crop
					and not Produce.isHot(stack)
					and not Tiers.isRare(stack.tier)
					and Produce.hasTrait(stack, "olahan") == order.olahan
				then
					total += stack.count
				end
			end
		end
		return total
	end

	local function renderPesanan(page: Instance, nextOrder: () -> number)
		local orders = ClientState.get("pesanan")
		Kit.section(page, t("pesanan_title"), nextOrder(), "report")
		local list = orders and orders.list or {}
		if #list == 0 then
			Kit.empty(page, nextOrder(), "report", t("pesanan_empty"), t("pesanan_empty_sub"))
			return
		end
		for _, order in list do
			local left = order.count - order.sent
			local have = math.min(orderStock(order), left)
			local what = t("crop_" .. order.crop) .. (if order.olahan then " · " .. t("trait_olahan") else "")
			Kit.row({
				parent = page,
				order = nextOrder(),
				icon = "crop_" .. order.crop,
				title = t("pesanan_row", what, order.count),
				subtitle = t(
					"pesanan_sub",
					t("pesanan_" .. order.from),
					math.max(0, math.ceil((order.endsAt - os.time()) / 60))
				),
				progress = { value = order.sent + have, max = order.count },
				value = rp(order.reward),
				action2 = if order.sent == 0
					then {
						kind = "secondary",
						text = t("pesanan_reject"),
						onClick = function()
							Remotes.Pesanan_Reject:FireServer(order.id)
						end,
					}
					else nil,
				action = {
					kind = if have >= left then "reward" elseif have > 0 then "primary" else "disabled",
					text = t("pesanan_send"),
					onClick = function()
						Remotes.Pesanan_Send:FireServer(order.id)
					end,
				},
				stripe = if have >= left then "claimable" else nil,
			})
		end
	end

	local function tugasSignature(): string
		local sig = tostring(player:GetAttribute("LoginStreak")) .. "|" .. tostring(player:GetAttribute("LoginClaimed"))
		local qData = ClientState.get("quests") or {}
		for taskId, task in qData.tasks or {} do
			sig ..= "|" .. taskId .. ":" .. tostring(task.progress) .. ":" .. tostring(task.done)
		end
		local orders = ClientState.get("pesanan")
		for _, order in orders and orders.list or {} do
			local have = orderStock(order)
			sig ..= `|p{order.id}:{order.sent}:{have}:{math.ceil((order.endsAt - os.time()) / 60)}`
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

		if PesananConfig.enabled and hasRank(PesananConfig.rank) then
			renderPesanan(page, nextOrder)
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
		return tostring(player:GetAttribute("Rank"))
			.. "|"
			.. tostring(player:GetAttribute("NamaBaik"))
			.. "|"
			.. tostring(player:GetAttribute("DebtActive"))
			.. "|"
			.. tostring(player:GetAttribute("DebtOwed"))
			.. "|"
			.. remaining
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
				subtitleColor = if remaining <= 0 then Kit.boldColor("alert") else nil,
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

	local CHEAT_ROWS = 8
	local function growingTiles(): { { tile: number, crop: string } }
		local result = {}
		local mine = ownPlot()
		for _, instance in CollectionService:GetTagged("Tile") do
			if
				instance:GetAttribute("PlotIndex") == mine
				and instance:GetAttribute("State") == "growing"
				and not instance:GetAttribute("Hot")
			then
				local crop = instance:GetAttribute("Crop")
				if type(crop) == "string" then
					table.insert(result, { tile = instance:GetAttribute("TileIndex"), crop = crop })
				end
			end
		end
		table.sort(result, function(a, b)
			return a.tile < b.tile
		end)
		-- with the drum one dose does a bed, so a bed is one row
		if MesinConfig.level("semprot", player:GetAttribute("Mesin_semprot")) > 0 then
			local beds, perBed = {}, {}
			for _, entry in result do
				local bed = PetakLayout.bedOf(entry.tile)
				if not beds[bed] then
					beds[bed] = true
					table.insert(perBed, entry)
				end
			end
			result = perBed
		end
		-- the list on the phone, not the whole field
		for index = #result, CHEAT_ROWS + 1, -1 do
			result[index] = nil
		end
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
		for _, index in GameConfig.plotNeighbors[mine] or {} do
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
		local sig = tostring(player:GetAttribute("Sus"))
			.. "|"
			.. tostring(player:GetAttribute("BribePrice"))
			.. "|"
			.. tostring(cash())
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
			value = t("kit_sus_raid", LawConfig.raidChanceSus),
			stripe = if sus >= 60 then "risky" else nil,
		})

		Kit.hint(page, nextOrder(), t("kit_sus_sub", LawConfig.raidChanceSus))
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
	refreshPage = function(id: string, force: boolean?)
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
				local page = Kit.list(content, "Page_" .. id)
				if id ~= "toko" then
					-- List tabs sit on a paper sheet; the Toko cards sit straight on the green field.
					page.BackgroundTransparency = 0
					page.BackgroundColor3 = Theme.paper
					Theme.corner(page, 16)
					Theme.new("UIStroke", { Color = Theme.ink, Thickness = 3, Parent = page })
					local sheetPadding = page:FindFirstChildOfClass("UIPadding") :: UIPadding
					sheetPadding.PaddingLeft = UDim.new(0, 10)
					sheetPadding.PaddingTop = UDim.new(0, 10)
				end
				return page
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
		setHudShown(false)
		applyLayout()
		Kit.open(card)
		showTab(tabId or currentTab)
	end

	close.Activated:Connect(closePhone)
	closeFn = function()
		if root.Visible then
			closePhone()
		end
	end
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
			local inside = p.X >= cardPos.X
				and p.X <= cardPos.X + cardSize.X
				and p.Y >= cardPos.Y
				and p.Y <= cardPos.Y + cardSize.Y
			if not inside then
				closePhone()
			end
		end
	end)

	local function refreshOpen()
		if root.Visible then
			updateStrip()
			updateBadge()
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

	-- A kunyit dot on the menu button while something is claimable (daily login or a finished task).
	local claimDot = Theme.new("Frame", {
		Name = "ClaimDot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = Kit.boldColor("risky"),
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 4,
		Parent = toggle,
	}, {
		Theme.corner(nil, 8),
		Theme.new("UIStroke", { Color = Theme.ink, Thickness = 2 }),
	})
	task.spawn(function()
		while toggle.Parent do
			local claimable = player:GetAttribute("LoginClaimed") ~= true
			local qData = ClientState.get("quests") or {}
			for _, entry in qData.tasks or {} do
				if not entry.done and (entry.progress or 0) >= (entry.target or 1) then
					claimable = true
				end
			end
			claimDot.Visible = claimable
			task.wait(2)
		end
	end)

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

	-- The bag has its own button beside the menu, always there, with how full the sack is.
	local bag = Theme.new("TextButton", {
		Name = "BagButton",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -74, 0, 10),
		Size = UDim2.fromOffset(56, 64),
		BackgroundColor3 = Kit.boldColor("cream"),
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Text = "",
		Parent = gui,
	}, {
		Theme.corner(nil, 12),
		Theme.new("UIStroke", { Color = Theme.ink, Thickness = 3 }),
	})
	Icons.make("sack", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 3),
		Size = UDim2.fromOffset(34, 34),
		Parent = bag,
	})
	local bagText = Kit.text("caption", {
		Name = "Count",
		Position = UDim2.new(0, 0, 0, 36),
		Size = UDim2.new(1, 0, 0, 16),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = bag,
	})
	bagText.FontFace = Font.new(Font.fromEnum(Theme.font).Family, Enum.FontWeight.ExtraBold)
	local bagTrack = Theme.new("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -5),
		Size = UDim2.new(1, -12, 0, 6),
		BackgroundColor3 = Theme.ink,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = bag,
	}, { Theme.corner(nil, 3) })
	local bagFill = Theme.new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = bagTrack })
	if RunService:IsStudio() then
		player:GetAttributeChangedSignal("UjiHalaman"):Connect(function()
			local path = player:GetAttribute("UjiHalaman")
			if type(path) == "string" and path ~= "" then
				openForTest(path)
			end
		end)
	end
	local function paintBag()
		local count = player:GetAttribute("HarvestCount") or 0
		local most = math.max(1, player:GetAttribute("SackCapacity") or GameConfig.sackBaseCapacity)
		bagText.Text = count .. "/" .. most
		bagFill.Size = UDim2.fromScale(math.clamp(count / most, 0, 1), 1)
		bagFill.BackgroundColor3 = if count >= most then Kit.boldColor("risky") else Kit.boldColor("up")
		bag.Visible = toggle.Visible and not player:GetAttribute("InJail")
	end
	player.AttributeChanged:Connect(paintBag)
	toggle:GetPropertyChangedSignal("Visible"):Connect(paintBag)
	paintBag()
	Tas.onShown(function(shown)
		toggle.Visible = not shown
		local hudGui = gui.Parent and gui.Parent:FindFirstChild("Hud")
		if hudGui and hudGui:IsA("ScreenGui") then
			hudGui.Enabled = not shown
		end
	end)
	bag.Activated:Connect(function()
		Phone.openTas("karung")
	end)
	UserInputService.InputBegan:Connect(function(input, busy)
		if busy or input.KeyCode ~= Enum.KeyCode.B then
			return
		elseif Tas.isOpen() then
			Tas.hide()
		elseif toggle.Visible then
			Phone.openTas("karung")
		end
	end)
end

return Phone
