-- The old minigames, only with `Tani.minigameLama` (Config/Tani); now the plant itself is the game (Minigames/Cabut).
-- Minigame overlay: one card, one big tap area (GDD §10). Picks Mencangkul for planting
-- and Babat for harvesting, and can be skipped with Auto (flat quality 0.9).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Strings = require(Shared.Strings)
local Remotes = require(Shared.Remotes)
local GameConfig = require(Shared.Config.Game)
local Tani = require(Shared.Config.Tani)

local Theme = require(script.Parent.Theme)
local Mencangkul = require(script.Parent.Parent.Minigames.Mencangkul)
local Babat = require(script.Parent.Parent.Minigames.Babat)
local ActionFeel = require(script.Parent.Parent.Feel.ActionFeel)
local NavBridge = require(script.Parent.NavBridge)
local Language = require(script.Parent.Parent.Language)

local Minigame = {}

type Attempt = {
	action: string,
	tile: number,
	cropId: string?,
	cleanup: (() -> ())?,
}

function Minigame.mount(_lang: string)
	if not Tani.minigameLama then
		return
	end
	local t = function(key: string, ...: any): string
		return Strings.get(Language.current(), key, ...)
	end

	local gui = Theme.screenGui("Minigame", 60)

	local scrim = Theme.new("Frame", {
		Name = "Scrim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.5,
		Visible = false,
		Parent = gui,
	})

	local card = Theme.card({
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.82, 0.46),
		Parent = scrim,
	}, {
		Theme.new("UISizeConstraint", { MinSize = Vector2.new(300, 240), MaxSize = Vector2.new(460, 330) }),
	})
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.Parent = card

	local title = Theme.label({
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, -50, 0, 30),
		Text = "",
		Font = Theme.displayFont,
		TextColor3 = Theme.merah,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = card,
	})

	local hint = Theme.label({
		Position = UDim2.new(0, 0, 0, 30),
		Size = UDim2.new(1, 0, 0, 22),
		Text = "",
		TextColor3 = Theme.muted,
		Parent = card,
	})
	hint.TextSize = 14

	local playArea: Frame? = nil

	local auto = Theme.button({
		Name = "Auto",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(0.6, 0, 0, 42),
		Text = t("mg_auto"),
		BackgroundColor3 = Theme.panelLight,
		Parent = card,
	})
	Language.bind(function()
		auto.Text = t("mg_auto")
	end)

	local cancel = Theme.button({
		Name = "Cancel",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 44, 0, 44),
		Text = "X",
		BackgroundColor3 = Theme.red,
		Parent = card,
	})

	local current: Attempt? = nil

	local function close()
		if current and current.cleanup then
			current.cleanup()
		end
		current = nil
		if playArea then
			playArea:Destroy()
			playArea = nil
		end
		scrim.Visible = false
	end

	-- WORK_QUEUE item 21: B/Escape cancels the minigame (same path as the X); selecting the
	-- overlay focuses Cancel. `close` performs the real cleanup before hiding the scrim.
	NavBridge.register("minigame", {
		root = scrim,
		default = cancel,
		onClose = close,
	})

	local function start(action: string, tile: number, cropId: string?)
		close()

		scrim.Visible = true
		local isPlant = action == "plant"
		local cropLabel = if cropId then t("crop_" .. cropId) else ""
		title.Text = if isPlant
			then t("mg_mencangkul_title") .. " - " .. t("mg_plant", cropLabel)
			else t("mg_babat_title") .. " - " .. t("mg_harvest", cropLabel)
		hint.Text = if isPlant then t("mg_mencangkul_hint") else t("mg_babat_hint")

		local area = Theme.new("Frame", {
			Name = "PlayArea",
			Position = UDim2.new(0, 0, 0, 54),
			Size = UDim2.new(1, 0, 1, -110),
			BackgroundColor3 = Theme.paper,
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			Parent = card,
		}, { Theme.corner(nil, 10) })
		playArea = area

		local attempt: Attempt = { action = action, tile = tile, cropId = cropId, cleanup = nil }
		current = attempt
		local startedAt = os.clock()

		local function onFinish(score: number)
			if current ~= attempt then
				return
			end
			local finishedAction = attempt.action
			local tileIndex = attempt.tile
			local tilePart = ActionFeel.getTilePart(tileIndex)
			ActionFeel.setLastTile(tilePart)
			current = nil
			if playArea then
				playArea:Destroy()
				playArea = nil
			end
			scrim.Visible = false
			task.delay(GameConfig.minigameSendDelay(os.clock() - startedAt), function()
				-- A newer minigame replaces the server's pending attempt; never finish it with this score.
				if current == nil then
					Remotes.Farm_Complete:FireServer(score)
				end
			end)
			local quality = 0.8 + 0.5 * math.clamp(score, 0, 1)
			Theme.toast(t("mg_score", string.format("%.2f", quality)), Theme.green)

			if finishedAction == "plant" then
				ActionFeel.onPlant(tilePart)
			elseif finishedAction == "harvest" then
				ActionFeel.onHarvest(tilePart, "biasa")
			end
		end

		attempt.cleanup = if isPlant then Mencangkul.play(area, t, onFinish) else Babat.play(area, t, onFinish)
	end

	auto.Activated:Connect(function()
		local attempt = current
		if not attempt then
			return
		end
		local action = attempt.action
		local tileIndex = attempt.tile
		local tilePart = ActionFeel.getTilePart(tileIndex)
		ActionFeel.setLastTile(tilePart)
		close()
		Remotes.Farm_Auto:FireServer(attempt.tile, attempt.action, attempt.cropId)
		if action == "plant" then
			ActionFeel.onPlant(tilePart)
		elseif action == "harvest" then
			ActionFeel.onHarvest(tilePart, "biasa")
		end
	end)

	cancel.Activated:Connect(close)

	Remotes.Minigame_Start.OnClientEvent:Connect(function(action: string, tile: number, cropId: string?)
		if type(action) ~= "string" or type(tile) ~= "number" then
			return
		end
		start(action, tile, if type(cropId) == "string" then cropId else nil)
	end)
	Remotes.Minigame_Cancel.OnClientEvent:Connect(close)
end

return Minigame
